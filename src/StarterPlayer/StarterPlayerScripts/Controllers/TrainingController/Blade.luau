--!strict
-- Arme en main pendant l'entraînement, avec sa traînée (Config/BladeAuras.Trail). Sa forme suit
-- la catégorie : le couteau (Config/Provisional.Blade) ou l'arme de la catégorie
-- (Config/TrainingWeapons, générée avec les animations : l'animation pose les mains sur ce gabarit).
-- Si la lame équipée a son modèle fini (Shared/BladeAssets, même repère que le gabarit : prise à
-- l'origine, lame vers +Y), c'est lui qu'on voit à la place des blocs. Locale au joueur.
-- Une pièce par main (doubles lames : une dans chaque main), tenue par un Motor6D que la chorégraphie
-- pilote (Config/Choreo.Blade) : prise normale ou inversée, tours entre les doigts, lancers et vols qui
-- reviennent, changement de main, rangée puis dégainée ; fourreau éventuel au côté (katana).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Choreo = require(ReplicatedStorage.Config.Choreo)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local TrainingWeapons = require(ReplicatedStorage.Config.TrainingWeapons)
local BladeAura = require(ReplicatedStorage.Shared.BladeAura)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local BladeTrail = require(ReplicatedStorage.Shared.BladeTrail)
local Blocks = require(ReplicatedStorage.Shared.Blocks)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)

export type Grip = "Normal" | "Reverse"
-- Position de l'arme le long d'un vol (u de 0 à 1), relue à chaque image (le corps bouge)
export type Path = (u: number) -> CFrame

export type Handle = {
	SetSwinging: (self: Handle, on: boolean) -> (),
	SetBoost: (self: Handle, on: boolean) -> (),
	SetLength: (self: Handle, scale: number) -> (), -- longueur de la traînée
	SetGrip: (self: Handle, grip: Grip) -> (),
	SetSpinning: (self: Handle, on: boolean) -> (),
	-- Part vers `target` et s'y plante au bout de `seconds`
	Throw: (self: Handle, target: Vector3, seconds: number) -> (),
	-- Monte au-dessus de la main et y retombe au bout de `seconds` (toutes les pièces)
	Toss: (self: Handle, seconds: number) -> (),
	-- Suit `path` pendant `seconds` (lame de la main droite), puis attend d'être rattrapée ; `twin` : trajet de
	-- celle de la main gauche (doubles lames)
	Fly: (self: Handle, path: Path, seconds: number, twin: Path?) -> (),
	-- Revient dans la main (après Throw, Toss ou Fly)
	Catch: (self: Handle) -> (),
	-- Les deux lames changent de main (doubles lames)
	SwapHands: (self: Handle) -> (),
	SetAura: (self: Handle, on: boolean) -> (),
	SetScale: (self: Handle, scale: number) -> (), -- lame géante (en vol seulement)
	IsPair: (self: Handle) -> boolean, -- une lame dans chaque main
	-- Où est la lame de la main droite : point de prise, pointe du tranchant ; où la main la tient (`other` :
	-- l'autre main, doubles lames)
	GripCFrame: (self: Handle) -> CFrame,
	HandCFrame: (self: Handle, other: boolean?) -> CFrame,
	TipPosition: (self: Handle) -> Vector3,
	-- La pointe la plus proche de `near` (doubles lames : l'une ou l'autre) et sa vitesse (studs/s)
	TipMotion: (self: Handle, near: Vector3) -> (Vector3, Vector3),
	Length: (self: Handle) -> number, -- de la prise à la pointe, à sa taille normale
	Sheathe: (self: Handle) -> (),
	Draw: (self: Handle) -> (),
	Destroy: (self: Handle) -> (),
}

type Flight = {
	From: CFrame,
	Target: Vector3?, -- vers le mannequin (Throw)
	Path: Path?, -- trajet donné (Fly)
	StartedAt: number,
	Seconds: number,
}

type Piece = {
	Model: Model,
	Root: BasePart,
	Parts: { BasePart },
	Motor: Motor6D,
	Trail: BladeTrail.BladeTrail,
	Hand: BasePart,
	Flight: Flight?,
	Stuck: CFrame?,
	Aura: BladeAura.Handle?, -- aura de la lame finie (Config/BladeAuras)
	Tip: Vector3?, -- pointe à la dernière image
	TipVelocity: Vector3,
}

type Look = {
	Blocks: { Blocks.Block },
	TrailBase: number,
	TrailTip: number,
	Tip: Vector3, -- pointe du tranchant dans le repère du modèle
	Pair: boolean,
	Scabbard: { Blocks.Block }?,
	ScabbardAt: CFrame?,
	Finished: string?, -- Id de la lame dont le modèle fini remplace les blocs
	FinishedTip: number?, -- hauteur de sa pointe
}

local Blade = {}

local function lookFor(category: string?): Look
	local weapon = if category then TrainingWeapons[category] else nil
	if weapon then
		local at = weapon.ScabbardAt
		return {
			Blocks = weapon.Blocks,
			TrailBase = weapon.Trail[1],
			TrailTip = weapon.Trail[2],
			Tip = Vector3.new(0, weapon.Spot[2], weapon.Spot[3]),
			Pair = weapon.Pair == true,
			Scabbard = weapon.Scabbard,
			ScabbardAt = if at
				then CFrame.new(at.Position[1], at.Position[2], at.Position[3]) * CFrame.Angles(
					math.rad(at.Pitch),
					0,
					0
				)
				else nil,
		}
	end
	-- Couteau (et toute catégorie sans arme propre)
	local knife = Provisional.Blade
	return {
		Blocks = knife.Blocks,
		TrailBase = knife.TrailBase,
		TrailTip = knife.TrailTip,
		Tip = Vector3.new(0, knife.TrailTip, 0),
		Pair = false,
	}
end

-- La lame (axe +Y du modèle) sort du poing vers l'avant de la main (-Z) en prise normale, vers
-- l'arrière (+Z, côté petit doigt) en prise inversée ; même repère pour les deux mains
local function gripsOf(hand: BasePart): { [Grip]: CFrame }
	local attachment =
		hand:FindFirstChild(if hand.Name == "LeftHand" then "LeftGripAttachment" else "RightGripAttachment")
	local offset = if attachment and attachment:IsA("Attachment")
		then CFrame.new(attachment.Position)
		else CFrame.identity
	return {
		Normal = offset * CFrame.Angles(-math.pi / 2, 0, 0),
		Reverse = offset * CFrame.Angles(math.pi / 2, 0, 0),
	}
end

local function makePiece(character: Model, hand: BasePart, look: Look, grip: Grip): Piece
	local model = Blocks.build(
		if hand.Name == "LeftHand" then "TrainingBladeL" else "TrainingBlade",
		look.Blocks,
		hand.CFrame * gripsOf(hand)[grip],
		{ Anchored = false, CanCollide = false }
	)
	local finishedId = look.Finished
	if finishedId and hand.Name == "LeftHand" then
		finishedId = BladeAssets.leftId(finishedId)
	end
	local finished = if finishedId then BladeAssets.clone(finishedId, false) else nil
	if finished then
		local root = model.PrimaryPart :: BasePart
		for _, child in model:GetChildren() do
			if child:IsA("BasePart") and child ~= root then
				child:Destroy()
			end
		end
		finished:PivotTo(root.CFrame)
		for _, part in finished:GetDescendants() do
			if part:IsA("BasePart") then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = part
				weld.Parent = part
				part.Parent = model
			end
		end
		finished:Destroy()
	end
	local parts: { BasePart } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			table.insert(parts, part)
		end
	end
	local root = model.PrimaryPart :: BasePart
	local motor = Instance.new("Motor6D")
	motor.Name = "BladeGrip"
	motor.Part0 = hand
	motor.Part1 = root
	motor.C0 = gripsOf(hand)[grip]
	motor.Parent = root

	-- La traînée balaie l'espace entre deux points de la lame : elle suit exactement son mouvement
	local edge = if finishedId then BladeAuras.Edges[finishedId] else nil
	local trail = if edge
		then BladeTrail.new(
			root,
			Vector3.new(0, edge.From[1], edge.From[2]),
			Vector3.new(0, edge.To[1], edge.To[2]),
			edge.Colors
		)
		else BladeTrail.new(
			root,
			Vector3.new(0, look.TrailBase, 0),
			Vector3.new(0, look.TrailTip, 0),
			{ Provisional.Blade.TrailColor }
		)

	model.Parent = character
	local high = look.FinishedTip
	local aura = if finishedId and high then BladeAura.attach(root, finishedId, high, true) else nil
	return {
		Model = model,
		Root = root,
		Parts = parts,
		Motor = motor,
		Trail = trail,
		Hand = hand,
		Flight = nil,
		Stuck = nil,
		Aura = aura,
		Tip = nil,
		TipVelocity = Vector3.zero,
	}
end

-- Fourreau soudé au bas du torse (katana)
local function makeScabbard(character: Model, look: Look): Model?
	local lower = character:FindFirstChild("LowerTorso")
	local blocks = look.Scabbard
	local at = look.ScabbardAt
	if not blocks or not at or not lower or not lower:IsA("BasePart") then
		return nil
	end
	local model = Blocks.build("TrainingScabbard", blocks, lower.CFrame * at, { Anchored = false, CanCollide = false })
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
		end
	end
	local weld = Instance.new("Weld")
	weld.Part0 = lower
	weld.Part1 = model.PrimaryPart
	weld.C0 = at
	weld.Parent = model.PrimaryPart
	model.Parent = character
	return model
end

-- `bladeId` : lame équipée ; son modèle fini, s'il existe, remplace le gabarit de la catégorie
function Blade.equip(character: Model, category: string?, grip: Grip?, bladeId: string?): Handle?
	local right = character:FindFirstChild("RightHand")
	local left = character:FindFirstChild("LeftHand")
	if not right or not right:IsA("BasePart") then
		return nil
	end
	local look = lookFor(category)
	local tipY: number? = nil
	if bladeId then
		local _, high = BladeAssets.span(bladeId)
		tipY = high
	end
	if bladeId and tipY then
		look.Finished = bladeId
		look.FinishedTip = tipY
	end
	local cfg = Choreo.Blade
	local currentGrip: Grip = grip or "Normal"

	local main = makePiece(character, right, look, currentGrip)
	local pieces: { Piece } = { main }
	if look.Pair and left and left:IsA("BasePart") then
		table.insert(pieces, makePiece(character, left, look, "Normal"))
	end
	local scabbard = makeScabbard(character, look)

	local spinning = false
	local spinAngle = 0
	-- Transparence de l'arme (rangée : 1), et vers quoi elle va
	local fade = { From = 0, To = 0, At = 0 }

	local function gripOf(piece: Piece): CFrame
		return gripsOf(piece.Hand)[if piece == main then currentGrip else "Normal"]
	end

	local function release(piece: Piece)
		piece.Motor.Enabled = false
		piece.Root.Anchored = true
	end

	local function catch(piece: Piece)
		piece.Flight = nil
		piece.Stuck = nil
		piece.Root.Anchored = false
		piece.Motor.Part0 = piece.Hand
		piece.Motor.C0 = gripOf(piece)
		piece.Motor.Enabled = true
	end

	local connection = RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		if spinning then
			-- Tour entre les doigts : autour de l'axe du pouce (X de la main)
			spinAngle = (spinAngle + dt * cfg.SpinTurnsPerSecond * math.pi * 2) % (math.pi * 2)
			main.Motor.C0 = gripOf(main) * CFrame.Angles(spinAngle, 0, 0)
		end
		for _, piece in pieces do
			local f = piece.Flight
			if f then
				local elapsed = now - f.StartedAt
				local u = math.clamp(elapsed / f.Seconds, 0, 1)
				local turn = CFrame.Angles(elapsed * cfg.FlightTurnsPerSecond * math.pi * 2, 0, 0)
				local target = f.Target
				local path = f.Path
				if path then
					piece.Root.CFrame = path(u)
				elseif target then
					-- Vol tendu vers le mannequin, pointe devant ; plantée à l'arrivée
					local position = f.From.Position:Lerp(target, u)
					local aim = CFrame.lookAt(position, target) * CFrame.Angles(-math.pi / 2, 0, 0)
					if u >= 1 then
						piece.Flight = nil
						piece.Stuck = aim
						piece.Root.CFrame = aim
					else
						piece.Root.CFrame = aim * turn
					end
				else
					-- Lancer en l'air : cloche au-dessus de la main, elle y retombe
					local handTo = (piece.Hand.CFrame * gripOf(piece)).Position
					local position = f.From.Position:Lerp(handTo, u)
						+ Vector3.new(0, 4 * cfg.TossHeight * u * (1 - u), 0)
					piece.Root.CFrame = CFrame.new(position) * f.From.Rotation * turn
				end
			elseif piece.Stuck then
				piece.Root.CFrame = piece.Stuck
			end
			piece.Trail:Step(dt)
			local tip = piece.Root.CFrame * look.Tip
			local last = piece.Tip
			if last and dt > 0 then
				-- Lissée sur deux images : un impact tombe souvent juste après un arrêt sur image
				piece.TipVelocity = piece.TipVelocity:Lerp((tip - last) / dt, 0.6)
			end
			piece.Tip = tip
		end
		if fade.From ~= fade.To then
			local u = math.clamp((now - fade.At) / cfg.SheatheSeconds, 0, 1)
			local value = fade.From + (fade.To - fade.From) * u
			for _, piece in pieces do
				for _, part in piece.Parts do
					if part ~= piece.Root then
						part.LocalTransparencyModifier = value
					end
				end
			end
			if u >= 1 then
				fade.From = fade.To
			end
		end
	end)

	local function fadeTo(value: number)
		local now = os.clock()
		local current = fade.From
		if fade.From ~= fade.To then
			current = fade.From + (fade.To - fade.From) * math.clamp((now - fade.At) / cfg.SheatheSeconds, 0, 1)
		end
		fade.From = current
		fade.To = value
		fade.At = now
	end

	local handle = {} :: Handle
	function handle:SetSwinging(on: boolean)
		for _, piece in pieces do
			piece.Trail:SetEnabled(on)
		end
	end
	function handle:SetBoost(on: boolean)
		for _, piece in pieces do
			piece.Trail:SetBoost(on)
		end
	end
	function handle:SetLength(scale: number)
		for _, piece in pieces do
			piece.Trail:SetLength(scale)
		end
	end
	function handle:SetGrip(newGrip: Grip)
		currentGrip = newGrip
		if not spinning and not main.Flight and not main.Stuck then
			main.Motor.C0 = gripOf(main)
		end
	end
	function handle:SetSpinning(on: boolean)
		spinning = on
		spinAngle = 0
		if not main.Flight and not main.Stuck then
			main.Motor.C0 = gripOf(main)
		end
	end
	function handle:Throw(target: Vector3, seconds: number)
		spinning = false
		main.Stuck = nil
		local from = main.Root.CFrame
		release(main)
		main.Flight = { From = from, Target = target, StartedAt = os.clock(), Seconds = math.max(seconds, 0.05) }
	end
	function handle:Toss(seconds: number)
		spinning = false
		for _, piece in pieces do
			piece.Stuck = nil
			local from = piece.Root.CFrame
			release(piece)
			piece.Flight = { From = from, StartedAt = os.clock(), Seconds = math.max(seconds, 0.05) }
		end
	end
	function handle:Fly(path: Path, seconds: number, twin: Path?)
		spinning = false
		for _, piece in pieces do
			local way = if piece == main then path else twin
			if way then
				piece.Stuck = nil
				local from = piece.Root.CFrame
				release(piece)
				piece.Flight = { From = from, Path = way, StartedAt = os.clock(), Seconds = math.max(seconds, 0.05) }
			end
		end
	end
	function handle:Catch()
		for _, piece in pieces do
			catch(piece)
		end
	end
	function handle:SwapHands()
		if #pieces < 2 then
			return
		end
		local a, b = pieces[1], pieces[2]
		a.Hand, b.Hand = b.Hand, a.Hand
		-- La pièce tenue à droite reste « main » (lancers, pointe)
		pieces[1], pieces[2] = b, a
		main = b
		for _, piece in pieces do
			if not piece.Flight and not piece.Stuck then
				catch(piece)
			end
		end
	end
	function handle:SetAura(on: boolean)
		for _, piece in pieces do
			if piece.Aura then
				piece.Aura:SetVisible(on)
			end
		end
	end
	function handle:SetScale(scale: number)
		for _, piece in pieces do
			if piece == main or piece.Flight then
				piece.Model:ScaleTo(scale)
			end
		end
	end
	function handle:IsPair(): boolean
		return #pieces > 1
	end
	function handle:GripCFrame(): CFrame
		return main.Root.CFrame
	end
	function handle:HandCFrame(other: boolean?): CFrame
		for _, piece in pieces do
			if other and piece ~= main then
				return piece.Hand.CFrame * gripOf(piece)
			end
		end
		return main.Hand.CFrame * gripOf(main)
	end
	function handle:TipPosition(): Vector3
		return main.Root.CFrame * (look.Tip * main.Model:GetScale())
	end
	function handle:TipMotion(near: Vector3): (Vector3, Vector3)
		local best, bestVelocity = handle:TipPosition(), Vector3.zero
		local distance = math.huge
		for _, piece in pieces do
			local tip = piece.Root.CFrame * look.Tip
			local away = (tip - near).Magnitude
			if away < distance then
				best, bestVelocity, distance = tip, piece.TipVelocity, away
			end
		end
		return best, bestVelocity
	end
	function handle:Length(): number
		return look.Tip.Magnitude
	end
	function handle:Sheathe()
		for _, piece in pieces do
			piece.Trail:SetEnabled(false)
			if piece.Aura then
				piece.Aura:SetVisible(false)
			end
		end
		fadeTo(1)
	end
	function handle:Draw()
		for _, piece in pieces do
			if piece.Aura then
				piece.Aura:SetVisible(true)
			end
		end
		fadeTo(0)
	end
	function handle:Destroy()
		connection:Disconnect()
		for _, piece in pieces do
			if piece.Aura then
				piece.Aura:Destroy()
			end
			piece.Trail:Destroy()
			piece.Model:Destroy()
		end
		if scabbard then
			scabbard:Destroy()
		end
	end
	return handle
end

-- La lame équipée par le joueur local (lancer, attaque du mode Sniper)
function Blade.equipCurrent(character: Model): Handle?
	local blade = CurrentBlade.get(Players.LocalPlayer)
	return Blade.equip(character, blade.Category, nil, blade.Id)
end

return Blade
