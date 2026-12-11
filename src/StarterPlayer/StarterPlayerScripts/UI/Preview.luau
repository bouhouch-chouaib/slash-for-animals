--!strict
-- Aperçus 3D dans l'UI (ViewportFrame) : une lame ou un animal, vu de trois quarts, qui peut
-- tourner lentement. Lames : leur modèle fini (Shared/BladeAssets) s'il existe, sinon leurs blocs
-- PROVISOIRES (Config/Provisional) ; animaux : blocs provisoires jusqu'à l'étape 9 ; mannequins : leurs
-- modèles finis (Shared/DummyAssets).
-- C'est la caméra qui tourne autour du modèle : un seul CFrame à changer par image.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Blades = require(ReplicatedStorage.Config.Blades)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local Blocks = require(ReplicatedStorage.Shared.Blocks)
local DummyAssets = require(ReplicatedStorage.Shared.DummyAssets)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local AuraSprites = require(script.Parent.AuraSprites)

local FOV = 30
local PITCH = math.rad(14) -- la caméra regarde un peu d'en haut
local SPIN_SPEED = math.rad(40) -- tour lent (rad/s)
local FILL = 0.92 -- part du cadre occupée par le modèle
local BLADE_TILT = math.rad(-35) -- la lame penche, pointe en haut à droite
-- Un modèle fini a son tranchant vers −Z (repère de la main) : un quart de tour montre son plat à
-- la caméra, tranchant vers la droite (les blocs provisoires sont déjà posés à plat)
local FINISHED_TURN = CFrame.Angles(0, -math.pi / 2, 0)
local PAIR_SPREAD = 0.6 -- doubles lames : demi-écart entre les deux prises (studs)
local ANIMAL_YAW = math.rad(145) -- animal vu de trois quarts face
local SWING = { Count = 3, Seconds = 0.28, Angle = math.rad(110) } -- aperçu d'une attaque : 3 coups

export type View = {
	Frame: ViewportFrame,
	SetSpinning: (self: View, on: boolean) -> (),
	Swing: (self: View) -> number,
	Destroy: (self: View) -> (),
}

type Live = { Camera: Camera, Center: Vector3, Distance: number, Yaw: number, Frame: ViewportFrame }

local Preview = {}

local spinning: { [Live]: boolean } = {}
local loop: RBXScriptConnection? = nil

local function aim(live: Live)
	live.Camera.CFrame = CFrame.new(live.Center)
		* CFrame.Angles(0, live.Yaw, 0)
		* CFrame.Angles(-PITCH, 0, 0)
		* CFrame.new(0, 0, live.Distance)
end

local function runLoop()
	if loop then
		return
	end
	loop = RunService.RenderStepped:Connect(function(dt)
		local any = false
		for live in spinning do
			if live.Frame:IsDescendantOf(game) then
				any = true
				live.Yaw += SPIN_SPEED * dt
				aim(live)
			else
				spinning[live] = nil
			end
		end
		if not any and loop then
			loop:Disconnect()
			loop = nil
		end
	end)
end

-- Monte le cadre, pose le modèle dedans et cadre la caméra dessus. `minRadius` : rayon minimal
-- du cadrage, pour qu'un petit objet reste petit à côté d'un grand.
local function mount(parent: Instance, model: Model, yaw: number, minRadius: number?): (View, Live)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Preview"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(190, 190, 190)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-1, -1.6, -1)
	model.Parent = viewport

	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local boxCFrame, boxSize = model:GetBoundingBox()
	local radius = math.max(boxSize.Magnitude / 2, minRadius or 0)
	local live: Live = {
		Camera = camera,
		Center = boxCFrame.Position,
		Distance = radius / math.sin(math.rad(FOV / 2)) / FILL,
		Yaw = yaw,
		Frame = viewport,
	}
	aim(live)
	viewport.Parent = parent

	local view = { Frame = viewport } :: View
	function view:SetSpinning(on: boolean)
		spinning[live] = if on then true else nil
		if on then
			runLoop()
		end
	end
	function view:Swing(): number
		return 0
	end
	function view:Destroy()
		spinning[live] = nil
		viewport:Destroy()
	end
	return view, live
end

-- Couleurs de la lame (aperçu de sa technique, traits de coupe)
function Preview.bladeColors(bladeId: string): { string }
	local look = Provisional.Blades[bladeId]
	return if look then look.Colors else Provisional.Blade.Colors
end

-- Rayon du plus grand modèle de lame parmi `bladeIds` (pour cadrer toute une boutique pareil)
function Preview.bladeRadius(bladeIds: { string }): number
	local radius = 0
	for _, id in bladeIds do
		local look = Provisional.Blades[id]
		local spanLow, spanHigh = BladeAssets.span(id)
		if spanLow and spanHigh then
			radius = math.max(radius, (spanHigh - spanLow) / 2)
		elseif look then
			local low, high = math.huge, -math.huge
			for _, block in look.Blocks do
				low = math.min(low, block.Offset[2] - block.Size[2] / 2)
				high = math.max(high, block.Offset[2] + block.Size[2] / 2)
			end
			radius = math.max(radius, (high - low) / 2)
		end
	end
	return radius
end

function Preview.blade(parent: Instance, bladeId: string, minRadius: number?): View
	local look = Provisional.Blades[bladeId]
	local blocks = if look then look.Blocks else Provisional.Blade.Blocks
	local finished = BladeAssets.clone(bladeId, true)
	local leftId = BladeAssets.leftId(bladeId)
	local entry = Blades.ById[bladeId]
	local isPair = entry ~= nil and entry.Category == "Dual"
	local partner = if finished and isPair then BladeAssets.clone(leftId, true) else nil
	local base = CFrame.Angles(0, 0, BLADE_TILT) * (if finished then FINISHED_TURN else CFrame.identity)
	local model: Model
	if finished and partner then
		-- Doubles lames : croisées en X, prises écartées
		model = Instance.new("Model")
		model.Name = bladeId
		finished:PivotTo(CFrame.new(-PAIR_SPREAD, 0, 0) * base)
		partner:PivotTo(CFrame.new(PAIR_SPREAD, 0, 0) * CFrame.Angles(0, 0, -BLADE_TILT) * FINISHED_TURN)
		finished.Parent = model
		partner.Parent = model
		model.WorldPivot = base
	elseif finished then
		finished:PivotTo(base)
		model = finished
	else
		model = Blocks.build(bladeId, blocks, base, { CanCollide = false })
	end
	local view, live = mount(parent, model, 0, minRadius)

	-- Aura (Config/BladeAuras), tant que l'aperçu tourne (menu ouvert)
	local auras: { AuraSprites.Sprites } = {}
	for _, item in { { finished, bladeId }, { partner, leftId } } :: { { any } } do
		local shown: Model? = item[1]
		if shown then
			local sprites = AuraSprites.attach(view.Frame, item[2], function()
				return shown:GetPivot()
			end)
			if sprites then
				table.insert(auras, sprites)
			end
		end
	end
	local spin = view.SetSpinning
	function view:SetSpinning(on: boolean)
		spin(view, on)
		for _, sprites in auras do
			sprites:SetRunning(on)
		end
	end

	-- Aperçu de l'attaque : la lame donne 3 coups rapides autour de son manche, face à la caméra.
	-- Rend la durée totale. PROVISOIRE : le vrai palier 3 sera joué ici à l'étape 9 bis.
	local swinging = false
	function view:Swing(): number
		local total = SWING.Count * SWING.Seconds
		if swinging then
			return total
		end
		swinging = true
		local wasSpinning = spinning[live] == true
		spinning[live] = nil
		live.Yaw = 0
		aim(live)
		task.spawn(function()
			local started = os.clock()
			while view.Frame.Parent do
				local elapsed = os.clock() - started
				if elapsed >= total then
					break
				end
				local index = math.floor(elapsed / SWING.Seconds)
				local alpha = (elapsed % SWING.Seconds) / SWING.Seconds
				local eased = 1 - (1 - alpha) ^ 3
				local side = if index % 2 == 0 then 1 else -1
				local angle = side * (eased - 0.5) * SWING.Angle
				model:PivotTo(CFrame.Angles(0, 0, angle) * base)
				RunService.RenderStepped:Wait()
			end
			if view.Frame.Parent then
				model:PivotTo(base)
				if wasSpinning then
					view:SetSpinning(true)
				end
			end
			swinging = false
		end)
		return total
	end
	return view
end

-- Animal provisoire ; `silhouette` : tout en noir (espèce pas encore capturée)
function Preview.animal(parent: Instance, animalId: string, mutation: string?, silhouette: boolean?): View
	local model = ProvisionalAnimal.build(animalId, animalId, mutation, "Normal", CFrame.new())
	local view = mount(parent, model, ANIMAL_YAW)
	if silhouette then
		view.Frame.ImageColor3 = Color3.new(0, 0, 0)
	end
	return view
end

-- Mannequin (popup de déblocage) : son modèle fini (Shared/DummyAssets)
function Preview.dummy(parent: Instance, dummyId: string): View?
	local asset = DummyAssets.find(dummyId)
	if not asset then
		return nil
	end
	local model = asset:Clone()
	model:PivotTo(CFrame.new()) -- regard vers -Z, comme les animaux
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
		end
	end
	return (mount(parent, model, ANIMAL_YAW))
end

return Preview
