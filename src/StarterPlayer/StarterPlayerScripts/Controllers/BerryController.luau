--!strict
-- Baies de chance, ce qu'on en voit (Config/Berries) : pour CHAQUE joueur du serveur, la scène où il mange sa baie
-- et l'éclat qui le fait briller tant qu'elle attend sa capture. Tout part des attributs posés par BerryService
-- (BerryMutation, BerrySize, BerryEaten) : rien n'est envoyé d'un client à l'autre.
-- Les gestes sont faits par code par-dessus l'animation en cours (comme LaunchController/PrepPose).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Berries = require(ReplicatedStorage.Config.Berries)
local BerryModel = require(ReplicatedStorage.Shared.BerryModel)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Strings = require(ReplicatedStorage.Shared.Strings)
local SoundController = require(script.Parent.SoundController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

local JOINTS = {
	LeftShoulder = "LeftUpperArm",
	LeftElbow = "LeftLowerArm",
	RightShoulder = "RightUpperArm",
	RightElbow = "RightLowerArm",
	Waist = "UpperTorso",
	Neck = "Head",
}

type Aura = {
	Character: Model,
	Highlight: Highlight,
	Borrowed: { FillTransparency: number, OutlineTransparency: number, OutlineColor: Color3, DepthMode: any }?,
	Light: PointLight,
	Stars: ParticleEmitter,
	Attachment: Attachment,
	Colors: { Color3 },
}

local BerryController = {}

local auras: { [Player]: Aura } = {}
local eating: { [Player]: boolean } = {} -- scène en cours : l'éclat attend l'avalement
local lastEaten: { [Player]: string } = {}
-- Scène en cours de chaque joueur : une nouvelle la remplace (deux baies coup sur coup), et `Before` garde le sens
-- où il regardait avant la première
type Scene = { Stop: () -> (), Before: CFrame? }
local scenes: { [Player]: Scene } = {}
local predicted: { [string]: number } = {} -- baies du joueur dont la scène a commencé au clic, pas encore confirmées
local loop: RBXScriptConnection? = nil

local function hex(colors: { string }): { Color3 }
	local list = {}
	for index, color in colors do
		list[index] = Color3.fromHex(color)
	end
	return list
end

local function sequence(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	for index, color in colors do
		keys[index] = ColorSequenceKeypoint.new((index - 1) / (#colors - 1), color)
	end
	return ColorSequence.new(keys)
end

-- Couleurs qui défilent : celles des baies actives, à la suite
local function activeColors(player: Player): { Color3 }?
	local list: { string } = {}
	for _, kind in Berries.Kinds do
		local berry = Berries.ById[tostring(player:GetAttribute(`Berry{kind}`) or "")]
		if berry then
			table.move(berry.Flash, 1, #berry.Flash, #list + 1, list)
		end
	end
	return if #list > 0 then hex(list) else nil
end

local function stopLoop()
	if loop and next(auras) == nil then
		loop:Disconnect()
		loop = nil
	end
end

local function startLoop()
	if loop then
		return
	end
	loop = RunService.Heartbeat:Connect(function()
		local step = math.floor(os.clock() / Berries.Aura.Step)
		for _, aura in auras do
			if not aura.Character.Parent then
				continue
			end
			local color = aura.Colors[step % #aura.Colors + 1]
			aura.Highlight.FillColor = color
			aura.Highlight.OutlineColor = color
			aura.Light.Color = color
			aura.Stars.Color = ColorSequence.new(color)
		end
	end)
end

local function removeAura(player: Player)
	local aura = auras[player]
	if not aura then
		return
	end
	auras[player] = nil
	local borrowed = aura.Borrowed
	if borrowed then
		-- Le contour du perso (OutlineController) reprend son allure
		aura.Highlight.FillTransparency = borrowed.FillTransparency
		aura.Highlight.OutlineTransparency = borrowed.OutlineTransparency
		aura.Highlight.OutlineColor = borrowed.OutlineColor
		aura.Highlight.DepthMode = borrowed.DepthMode
	else
		aura.Highlight:Destroy()
	end
	aura.Light:Destroy()
	aura.Attachment:Destroy()
	stopLoop()
end

-- Pose ou retire l'éclat selon les baies actives du joueur
local function refreshAura(player: Player)
	local colors = if eating[player] then nil else activeColors(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local current = auras[player]
	if current and (not colors or current.Character ~= character) then
		removeAura(player)
		current = nil
	end
	if not colors or not character or not root or not root:IsA("BasePart") then
		return
	end
	if current then
		current.Colors = colors
		return
	end
	local cfg = Berries.Aura
	-- Un seul Highlight par perso : celui du contour est emprunté s'il existe
	local outline = character:FindFirstChild("PlayerOutline")
	local highlight: Highlight
	local borrowed = nil
	if outline and outline:IsA("Highlight") then
		highlight = outline
		borrowed = {
			FillTransparency = outline.FillTransparency,
			OutlineTransparency = outline.OutlineTransparency,
			OutlineColor = outline.OutlineColor,
			DepthMode = outline.DepthMode,
		}
	else
		highlight = Instance.new("Highlight")
		highlight.Name = "BerryAura"
		highlight.Adornee = character
		highlight.Parent = character
	end
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillTransparency = cfg.Fill
	highlight.OutlineTransparency = cfg.Outline

	local light = Instance.new("PointLight")
	light.Name = "BerryLight"
	light.Range = cfg.Light.Range
	light.Brightness = cfg.Light.Brightness
	light.Shadows = false
	light.Parent = root

	local attachment = Instance.new("Attachment")
	attachment.Name = "BerryStars"
	attachment.Parent = root
	local stars = Instance.new("ParticleEmitter")
	stars.Name = "Stars"
	stars.Texture = Berries.Textures.Sparkle
	stars.LightEmission = 1
	stars.Rate = cfg.Stars.Rate
	stars.Lifetime = NumberRange.new(cfg.Stars.Lifetime * 0.7, cfg.Stars.Lifetime)
	stars.Speed = NumberRange.new(cfg.Stars.Speed * 0.5, cfg.Stars.Speed)
	stars.SpreadAngle = Vector2.new(180, 180)
	stars.Rotation = NumberRange.new(0, 90)
	stars.RotSpeed = NumberRange.new(-180, 180)
	stars.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.25, cfg.Stars.Size),
		NumberSequenceKeypoint.new(1, 0),
	})
	stars.Shape = Enum.ParticleEmitterShape.Box
	stars.Parent = attachment

	auras[player] = {
		Character = character,
		Highlight = highlight,
		Borrowed = borrowed,
		Light = light,
		Stars = stars,
		Attachment = attachment,
		Colors = colors,
	}
	startLoop()
end

----------------------------------------------------------------------------------------------------
-- La scène

type Pose = { [string]: { number } }

-- Gestes par-dessus l'animation : `To` change de pose en douceur ; `Destroy` rend la main à l'Animator
local function poser(character: Model)
	local joints: { [string]: Rig.Joint } = {}
	for name, limb in JOINTS do
		local joint = Rig.joint(character, limb, name)
		if joint then
			joints[name] = joint
		end
	end
	local from: { [string]: CFrame } = {}
	local current: { [string]: CFrame } = {}
	local goal: Pose = {}
	local startedAt, duration = os.clock(), 0.01
	local connection = RunService.Stepped:Connect(function()
		local u = math.clamp((os.clock() - startedAt) / duration, 0, 1)
		u = 1 - (1 - u) * (1 - u)
		for name, joint in joints do
			local animated = joint.Transform
			local angles = goal[name]
			local target = if angles
				then CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
				else animated
			local value = (from[name] or animated):Lerp(target, u)
			current[name] = value
			joint.Transform = value
		end
	end)
	return {
		To = function(pose: Pose, seconds: number)
			from = table.clone(current)
			goal = pose
			startedAt = os.clock()
			duration = math.max(seconds, 0.01)
		end,
		Destroy = function()
			connection:Disconnect()
		end,
	}
end

local function emitter(
	parent: Instance,
	texture: string,
	colors: { Color3 },
	size: number,
	speed: number
): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = texture
	particles.Color = sequence(colors)
	particles.LightEmission = 1
	particles.Rate = 0
	particles.Lifetime = NumberRange.new(0.5, 0.9)
	particles.Speed = NumberRange.new(speed * 0.5, speed)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Drag = 3
	particles.Rotation = NumberRange.new(0, 90)
	particles.RotSpeed = NumberRange.new(-240, 240)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	particles.Parent = parent
	return particles
end

-- « GOLD BERRY! » qui monte au-dessus de la tête, aux couleurs de la baie
local function label(head: BasePart, berry: Berries.Berry)
	local cfg = Berries.Eat.Label
	local board = Instance.new("BillboardGui")
	board.Name = "BerryLabel"
	board.Size = UDim2.fromOffset(420, cfg.TextSize + 20)
	board.StudsOffset = Vector3.new(0, 2.2, 0)
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.MaxDistance = 120
	board.Adornee = head
	board.Parent = head
	local text = UIKit.chunkyLabel({
		Name = "Text",
		Text = Strings.upper(Strings.get(`Berry.{berry.Id}`)) .. "!",
		TextSize = cfg.TextSize,
		Size = UDim2.fromScale(1, 1),
		Parent = board,
	})
	local front = text:FindFirstChild("Front")
	if front then
		UIKit.gradient(front, berry.Flash, 90)
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = text
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService
		:Create(board, TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Quad), { StudsOffset = Vector3.new(0, cfg.Rise, 0) })
		:Play()
	task.delay(cfg.Seconds * 0.7, function()
		local fade = TweenInfo.new(cfg.Seconds * 0.3)
		for _, layer in text:GetChildren() do
			if layer:IsA("TextLabel") then
				TweenService:Create(layer, fade, { TextTransparency = 1 }):Play()
				local stroke = layer:FindFirstChildOfClass("UIStroke")
				if stroke then
					TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
				end
			end
		end
	end)
	Debris:AddItem(board, cfg.Seconds + 0.1)
end

-- Onde au sol, à la couleur de la baie
local function ring(root: BasePart, color: Color3)
	local cfg = Berries.Eat.Ring
	local disc = Instance.new("Part")
	disc.Name = "BerryRing"
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Transparency = 1
	disc.Size = Vector3.new(1, 0.1, 1)
	disc.CFrame = root.CFrame * CFrame.new(0, -2.8, 0)
	disc.Parent = workspace
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = Berries.Textures.Ring
	decal.Color3 = color
	decal.Parent = disc
	TweenService:Create(disc, TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Quad), {
		Size = Vector3.new(cfg.Size, 0.1, cfg.Size),
	}):Play()
	TweenService:Create(decal, TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
	Debris:AddItem(disc, cfg.Seconds + 0.1)
end

-- Tourne le perso vers la caméra en `seconds` ; rend de quoi le remettre dans son sens d'avant
local function turn(root: BasePart, seconds: number, before: CFrame): () -> ()
	local camera = workspace.CurrentCamera
	if not camera then
		return function() end
	end
	local toward = camera.CFrame.Position - root.Position
	toward = Vector3.new(toward.X, 0, toward.Z)
	if toward.Magnitude < 0.1 then
		return function() end
	end
	local facing = CFrame.lookAt(root.Position, root.Position + toward.Unit)
		* CFrame.Angles(0, math.rad(Berries.Eat.Turn.Aside), 0)
	local function rotate(from: CFrame, goal: CFrame)
		local value = Instance.new("NumberValue")
		value.Changed:Connect(function(u: number)
			if root.Parent then
				root.CFrame = CFrame.new(root.Position) * from.Rotation:Lerp(goal.Rotation, u)
			end
		end)
		local tween = TweenService:Create(value, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Value = 1 })
		tween.Completed:Once(function()
			value:Destroy()
		end)
		tween:Play()
	end
	rotate(before, facing)
	return function()
		rotate(root.CFrame, before)
	end
end

local function play(player: Player, berry: Berries.Berry)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hand = character and character:FindFirstChild("LeftHand")
	local head = character and character:FindFirstChild("Head")
	if not (character and root and root:IsA("BasePart") and hand and hand:IsA("BasePart")) then
		eating[player] = nil
		refreshAura(player)
		return
	end
	local cfg = Berries.Eat
	local colors = hex(berry.Flash)
	local skin = hex(berry.Skin)
	eating[player] = true

	-- La baie dans la main gauche : elle surgit
	local grip = hand:FindFirstChild("LeftGripAttachment")
	local at = if grip and grip:IsA("Attachment") then grip.WorldCFrame else hand.CFrame * CFrame.new(0, -0.4, 0)
	local model = BerryModel.build(berry.Id, at)
	BerryModel.weld(model)
	local heart = model.PrimaryPart :: BasePart
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = heart
	weld.Parent = heart
	model:ScaleTo(0.05)
	model.Parent = character
	local crumbs = emitter(heart, Berries.Textures.Sparkle, skin, 0.35, 6)
	local size = Instance.new("NumberValue")
	size.Value = 0.05
	size.Changed:Connect(function(value: number)
		if model.Parent then
			model:ScaleTo(math.max(value, 0.01))
		end
	end)
	TweenService:Create(size, TweenInfo.new(cfg.Appear, Enum.EasingStyle.Back), { Value = 1 }):Play()
	crumbs:Emit(cfg.Crumbs)
	SoundController:Play(Berries.Sounds.Appear, heart, 1.3)

	-- Une scène encore en cours pour ce joueur s'arrête : ses gestes laissent la place
	local previous = scenes[player]
	if previous then
		previous.Stop()
	end
	local pose = poser(character)
	local scene: Scene = {
		Stop = function()
			pose.Destroy()
			model:Destroy()
		end,
		Before = previous and previous.Before,
	}
	scenes[player] = scene
	local function current(): boolean
		return scenes[player] == scene
	end
	pose.To(Berries.Poses.Lift, cfg.Lift)
	-- Le sien : il se tourne vers la caméra (de dos, sa main serait cachée), puis se remet face au couloir
	local turnBack: (() -> ())? = nil
	if player == Players.LocalPlayer then
		scene.Before = scene.Before or root.CFrame
		turnBack = turn(root, cfg.Turn.Seconds, scene.Before :: CFrame)
	end

	local start = os.clock()
	local function waitUntil(t: number)
		local left = t - (os.clock() - start)
		if left > 0 then
			task.wait(left)
		end
	end

	-- Trois bouchées
	for index, t in cfg.Bites do
		waitUntil(t - 0.08)
		pose.To(Berries.Poses.Bite, 0.08)
		waitUntil(t)
		local left = 1 - index / (#cfg.Bites + 0.5)
		TweenService:Create(size, TweenInfo.new(0.1, Enum.EasingStyle.Back), { Value = left }):Play()
		crumbs:Emit(cfg.Crumbs)
		SoundController:Play(Berries.Sounds.Bite, heart, 1 + index * 0.12)
		pose.To(Berries.Poses.Lift, 0.08)
	end

	-- Avalée : éclair, onde, étoiles, nom au-dessus de la tête, et l'éclat commence
	waitUntil(cfg.Gulp)
	model:Destroy()
	size:Destroy()
	pose.To(Berries.Poses.Power, cfg.Power * 0.5)
	if character.Parent and root.Parent then
		local burst = Instance.new("Attachment")
		burst.Name = "BerryBurst"
		burst.Parent = root
		emitter(burst, Berries.Textures.Sparkle, colors, 1.1, 22):Emit(cfg.Burst)
		emitter(burst, Berries.Textures.Glow, colors, 6, 0):Emit(1)
		Debris:AddItem(burst, 1.2)
		ring(root, colors[1])
		if head and head:IsA("BasePart") then
			label(head, berry)
		end
		SoundController:Play(Berries.Sounds.Gulp, root)
		if player == Players.LocalPlayer then
			local target = Strings.upper(Strings.get(`{berry.Kind}.{berry.Target}`))
			UIKit.Toast(Strings.get("Berry.Ready", { target = target }), "success")
		end
	end
	eating[player] = nil
	refreshAura(player)

	waitUntil(cfg.Done)
	if not current() then
		return -- une autre baie a pris la suite
	end
	pose.To({}, cfg.Turn.Seconds)
	if turnBack then
		turnBack()
	end
	task.wait(cfg.Turn.Seconds)
	if current() then
		scenes[player] = nil
		pose.Destroy()
	end
end

----------------------------------------------------------------------------------------------------

local function watch(player: Player)
	local function onEaten()
		local value = player:GetAttribute("BerryEaten")
		if type(value) ~= "string" or value == lastEaten[player] then
			return
		end
		lastEaten[player] = value
		local id = string.split(value, ":")[1]
		local berry = Berries.ById[id]
		if berry and player == Players.LocalPlayer and (predicted[id] or 0) > 0 then
			predicted[id] -= 1 -- sa scène a déjà commencé au clic
		elseif berry then
			-- L'éclat attend que la baie soit avalée
			eating[player] = true
			refreshAura(player)
			task.spawn(play, player, berry)
		end
	end
	lastEaten[player] = tostring(player:GetAttribute("BerryEaten") or "") -- déjà mangée avant notre arrivée
	player:GetAttributeChangedSignal("BerryEaten"):Connect(onEaten)
	for _, kind in Berries.Kinds do
		player:GetAttributeChangedSignal(`Berry{kind}`):Connect(function()
			refreshAura(player)
		end)
	end
	player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait() -- le contour du perso (OutlineController) se pose d'abord
		refreshAura(player)
	end)
	if player.Character then
		refreshAura(player)
	end
end

-- Le joueur vient de cliquer MANGER : sa scène commence tout de suite, sans attendre l'aller-retour avec le serveur
-- (la réponse arrive ~0,2 s plus tard ; les autres joueurs la voient quand le serveur l'a validée)
function BerryController:Predict(id: string)
	local berry = Berries.ById[id]
	local player = Players.LocalPlayer
	if not berry then
		return
	end
	predicted[id] = (predicted[id] or 0) + 1
	eating[player] = true
	refreshAura(player)
	task.spawn(play, player, berry)
end

-- Le serveur a refusé : la scène lancée au clic s'arrête et le perso se remet face au couloir
function BerryController:Cancel(id: string)
	local player = Players.LocalPlayer
	predicted[id] = math.max((predicted[id] or 0) - 1, 0)
	local scene = scenes[player]
	if scene then
		scenes[player] = nil
		scene.Stop()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if scene.Before and root and root:IsA("BasePart") then
			root.CFrame = CFrame.new(root.Position) * scene.Before.Rotation
		end
	end
	eating[player] = nil
	refreshAura(player)
end

function BerryController:Init() end

function BerryController:Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		removeAura(player)
		eating[player] = nil
		lastEaten[player] = nil
		scenes[player] = nil
	end)
end

return BerryController
