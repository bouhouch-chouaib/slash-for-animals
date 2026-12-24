--!strict
-- Le joueur tranche un cadeau de sucres d'orge (Config/Gifts.Cut), là où il est et sans quitter sa caméra : il s'élance,
-- la lame passe, le paquet devient blanc un instant, puis ses deux morceaux glissent l'un sur l'autre et le papier vole.
-- Pris au Sniper ou au Lancer, le cadeau tombe d'abord devant lui. Tout est local : les autres joueurs n'en voient rien.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ChestScene = require(ReplicatedStorage.Config.ChestScene)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local CameraShake = require(script.Parent.Parent.CameraShake)
local HoldController = require(script.Parent.Parent.HoldController)
local SoundController = require(script.Parent.Parent.SoundController)
local Fx = require(script.Parent.Parent.ThrowController.Fx)
local Swing = require(script.Parent.Parent.TrainingController.Swing)
local WeaponFx = require(script.Parent.Parent.TrainingController.WeaponFx)

type Piece = { Part: BasePart, Rel: CFrame }

local SHAKE_STEP = "GiftShake"
local FLAT = Vector3.new(1, 0, 1)

local localPlayer = Players.LocalPlayer
local cfg = Gifts.Cut

local Slice = {}

local function rootOf(): BasePart?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- La caméra est au joueur : aucune scène ne l'a prise
local function mine(): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and camera.CameraType ~= Enum.CameraType.Scriptable
end

-- Secoue la caméra du joueur sans la lui prendre
local function shake(amplitude: number, seconds: number)
	CameraShake.shake(amplitude, seconds)
	RunService:UnbindFromRenderStep(SHAKE_STEP)
	local ends = os.clock() + seconds
	RunService:BindToRenderStep(SHAKE_STEP, Enum.RenderPriority.Camera.Value + 1, function()
		local camera = Workspace.CurrentCamera
		if os.clock() > ends or not camera or not mine() then
			RunService:UnbindFromRenderStep(SHAKE_STEP)
			return
		end
		camera.CFrame *= CameraShake.offset()
	end)
end

local function ghost(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- Où tombe un cadeau attrapé dans le couloir : devant le joueur, au sol, jamais dans un mur
local function ahead(root: BasePart): Vector3
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { localPlayer.Character :: Instance }
	params.RespectCanCollide = true
	local look = (root.CFrame.LookVector * FLAT).Unit
	local wall = Workspace:Raycast(root.Position, look * (Gifts.Land.Ahead + 3), params)
	local far = if wall then math.max(wall.Distance - 3, 0) else Gifts.Land.Ahead
	local over = root.Position + look * far
	local ground = Workspace:Raycast(over + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), params)
	return if ground then ground.Position else over - Vector3.new(0, 3, 0)
end

-- Il tombe, puis attend que le joueur approche. Faux : une scène a pris la caméra, on n'attend plus
local function land(model: Model, foot: Vector3): boolean
	local fall = Gifts.Land
	local startedAt = os.clock()
	SoundController:Play("chest_fall", nil, 1.2, fall.Seconds)
	while os.clock() - startedAt < fall.Seconds do
		local u = (os.clock() - startedAt) / fall.Seconds
		model:PivotTo(CFrame.new(foot + Vector3.new(0, (1 - u * u) * fall.From, 0)) * CFrame.Angles(0, u * 5, 0))
		RunService.RenderStepped:Wait()
	end
	Fx.burst(foot + Vector3.new(0, 0.4, 0), Color3.new(1, 1, 1), 12, 0.45)
	SoundController:Play("gift_land")
	shake(fall.Shake.Amplitude, fall.Shake.Seconds)
	local landedAt = os.clock()
	local hop = Gifts.Lobby.Hop
	while os.clock() - landedAt < fall.Wait do
		if not mine() then
			return false
		end
		local since = os.clock() - landedAt
		local root = rootOf()
		if root and since > fall.Beat and ((root.Position - foot) * FLAT).Magnitude <= Gifts.Lobby.Near then
			break
		end
		local u = since % (hop.Every / 2) / hop.Seconds
		local arc = if u < 1 then math.sin(u * math.pi) else 0
		model:PivotTo(CFrame.new(foot + Vector3.new(0, arc * hop.Height, 0)) * CFrame.Angles(0, 5, math.rad(8) * arc))
		RunService.RenderStepped:Wait()
	end
	return true
end

-- Les deux morceaux. `frame` : pied du paquet, regard vers le joueur ; la coupe descend de sa droite vers sa gauche
local function halves(model: Model, frame: CFrame, colors: { string }): ({ Piece }, { Piece })
	local low: { Piece }, high: { Piece } = {}, {}
	local body = model:FindFirstChild("Body", true) :: BasePart
	local pivot = model:GetPivot()
	local size = body.Size
	local middle = pivot:PointToObjectSpace(body.Position).Y
	-- Coin de Roblox : haut du côté +Z, il descend vers -Z
	local lowTurn = CFrame.fromMatrix(Vector3.new(0, middle, 0), Vector3.zAxis, Vector3.yAxis, -Vector3.xAxis)
	local highTurn = CFrame.fromMatrix(Vector3.new(0, middle, 0), Vector3.zAxis, -Vector3.yAxis, Vector3.xAxis)
	local function wedge(into: { Piece }, turn: CFrame, depth: number, grow: number, hex: string)
		local part = Instance.new("WedgePart")
		part.Size = Vector3.new(depth, size.Y + grow, size.X + grow)
		part.Color = Color3.fromHex(hex)
		part.Material = Enum.Material.SmoothPlastic
		ghost(part)
		table.insert(into, { Part = part, Rel = turn })
	end
	for _, side in { { Into = low, Turn = lowTurn }, { Into = high, Turn = highTurn } } do
		wedge(side.Into, side.Turn, size.Z * 0.96, -0.1, colors[1])
		wedge(side.Into, side.Turn, size.Z * 0.23, 0.06, colors[2])
		-- L'intérieur, clair, sur toute la coupe
		local face = Instance.new("Part")
		face.Size = Vector3.new(size.Z * 0.9, 0.08, math.sqrt(size.X ^ 2 + size.Y ^ 2) * 0.96)
		face.Color = Color3.fromHex(cfg.Inside)
		face.Material = Enum.Material.SmoothPlastic
		ghost(face)
		table.insert(side.Into, {
			Part = face,
			Rel = side.Turn * CFrame.Angles(-math.atan2(size.Y, size.X), 0, 0) * CFrame.new(0, 0.05, 0),
		})
	end
	-- Le vrai couvercle et son nœud partent avec le haut
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 3) == "Lid" then
			local lid = part:Clone()
			lid:ClearAllChildren()
			ghost(lid)
			table.insert(high, { Part = lid, Rel = pivot:ToObjectSpace(part.CFrame) })
		end
	end
	for _, list in { low, high } do
		for _, piece in list do
			piece.Part.CFrame = frame * piece.Rel
			piece.Part.Parent = Workspace
		end
	end
	return low, high
end

-- Le haut s'envole le long de la coupe en tournant, le bas bascule de l'autre côté ; ils retombent et s'effacent
local function scatter(low: { Piece }, high: { Piece }, frame: CFrame)
	local fly = cfg.Halves
	local startedAt = os.clock()
	while true do
		local t = os.clock() - startedAt
		if t >= fly.Seconds then
			break
		end
		local fade = math.clamp((t - fly.Seconds + fly.Fade) / fly.Fade, 0, 1)
		for index, list in { low, high } do
			local share = if index == 1 then fly.Low else 1
			local way = if index == 1 then -1 else 1
			local up = math.max(fly.Up * share * t - fly.Gravity * t * t / 2, 0)
			local tilt = -way * math.rad(fly.Spin) * share * math.min(t, fly.Up * share * 2 / fly.Gravity + 0.1)
			local at = frame * CFrame.new(way * fly.Side * share * t, up, 0) * CFrame.Angles(0, 0, tilt)
			for _, piece in list do
				piece.Part.CFrame = at * piece.Rel
				piece.Part.Transparency = fade
			end
		end
		RunService.RenderStepped:Wait()
	end
	for _, list in { low, high } do
		for _, piece in list do
			piece.Part:Destroy()
		end
	end
end

-- L'élan : il se tourne vers le cadeau et s'en approche pendant que la lame monte
local function lunge(root: BasePart, foot: Vector3)
	local away = (root.Position - foot) * FLAT
	local out = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector * FLAT
	local from, far = root.Position, away.Magnitude
	local startedAt = os.clock()
	while true do
		local u = math.clamp((os.clock() - startedAt) / cfg.Windup, 0, 1)
		local distance = far + (math.min(far, cfg.Reach) - far) * u * u
		local at = foot * FLAT + out * distance + Vector3.new(0, from.Y, 0)
		root.CFrame = CFrame.lookAt(at, at - out)
		root.AssemblyLinearVelocity = Vector3.zero
		if u >= 1 then
			return
		end
		RunService.Heartbeat:Wait()
	end
end

-- Tranche un cadeau. `spot` : son pied, s'il est déjà posé. Rend l'endroit d'où jaillissent les sucres d'orge ; nil : le
-- joueur est parti ailleurs
function Slice.play(kindId: string, spot: Vector3?): Vector3?
	local kind = Gifts.ById[kindId]
	local root = rootOf()
	local model = if kind then SeasonModels.build(Sleigh.Folder, kind.Id, kind.Size) else nil
	if not root or not model or not mine() then
		return nil
	end
	local foot = spot or ahead(root)
	model:PivotTo(CFrame.new(foot))
	model.Parent = Workspace
	if not spot and not land(model, foot) then
		model:Destroy()
		return nil
	end

	local character = localPlayer.Character
	root = rootOf()
	local swing: Swing.Handle? = nil
	if character and root and ((root.Position - foot) * FLAT).Magnitude <= cfg.Lunge then
		if not HoldController:Mine() then
			swing = Swing.attach(character, cfg.Windup, cfg.Swing)
		end
		if swing then
			swing:Strike(1)
			task.delay(cfg.Swing, swing.Destroy, swing)
			lunge(root, foot)
		end
	end

	-- L'impact
	local camera = Workspace.CurrentCamera :: Camera
	local from = if root then root.Position else camera.CFrame.Position
	local toward = (from - foot) * FLAT
	local frame = CFrame.lookAt(foot, foot + (if toward.Magnitude > 0.1 then toward else Vector3.zAxis))
	local center = foot + Vector3.new(0, kind.Size * 0.35, 0)
	local paper = {}
	for index, hex in ChestScene.Paper[kindId] do
		paper[index] = Color3.fromHex(hex)
	end
	local flash = Instance.new("Highlight")
	flash.FillColor = Color3.new(1, 1, 1)
	flash.FillTransparency = 0
	flash.OutlineTransparency = 1
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	flash.Parent = model
	WeaponFx.strike({
		At = center,
		Way = frame.RightVector - Vector3.yAxis * 0.75,
		Heavy = true,
		Scale = cfg.Scale,
		Chunks = 1,
		Matter = paper,
		Floor = foot.Y,
		Look = WeaponFx.look(CurrentBlade.get(localPlayer).Id, 1),
	})
	SoundController:Play("gift_slash")
	shake(cfg.Shake.Amplitude, cfg.Shake.Seconds)
	task.wait(cfg.Hold)

	local ok, low, high = pcall(halves, model, frame, ChestScene.Paper[kindId])
	model:Destroy()
	if ok then
		task.spawn(scatter, low, high, frame)
	end
	for _, color in paper do
		Fx.burst(center, color, cfg.Burst.Count, cfg.Burst.Size)
	end
	return center
end

return Slice
