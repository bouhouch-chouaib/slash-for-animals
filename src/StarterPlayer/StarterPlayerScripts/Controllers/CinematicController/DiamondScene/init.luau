--!strict
-- La scène de la mutation Diamant (Config/Diamond, doc 07 §C1) : le temps gèle, le ciel s'ouvre, l'Impératrice descend
-- parmi des éclats de diamant, tend la main vers l'animal, le change en diamant, puis referme la main : il éclate. La
-- même pour toutes les lames, dans les deux modes. Même interface que ThrowScene. Le résultat est déjà décidé par le
-- serveur.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Apex = require(ReplicatedStorage.Config.Apex)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Config = require(ReplicatedStorage.Config.Diamond)
local Impacts = require(ReplicatedStorage.Config.Impacts)
local ThrowPoses = require(ReplicatedStorage.Config.ThrowPoses)
local Throws = require(ReplicatedStorage.Config.Throws)
local World = require(ReplicatedStorage.Config.World)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local AmbientController = require(script.Parent.Parent.AmbientController)
local CameraShake = require(script.Parent.Parent.CameraShake)
local LightingController = require(script.Parent.Parent.LightingController)
local SoundController = require(script.Parent.Parent.SoundController)
local DashFx = require(script.Parent.Parent.DashController.DashFx)
local DashPose = require(script.Parent.Parent.DashController.DashPose)
local Bloom = require(script.Parent.ApexScene.Bloom)
local Clearing = require(script.Parent.ApexScene.Clearing)
local SkyPlate = require(script.Parent.ApexScene.SkyPlate)
local Sequencer = require(script.Parent.Sequencer)
local Stage = require(script.Parent.Stage)
local ThrowScene = require(script.Parent.ThrowScene)
local Fire = require(script.Parent.ThrowScene.Fire)
local Impact = require(script.Parent.ThrowScene.Impact)
local Manga = require(script.Parent.ThrowScene.Manga)
local MutationShine = require(script.Parent.Parent.Parent.UI.MutationShine)
local Empress = require(script.Empress)
local Gate = require(script.Gate)
local Gems = require(script.Gems)

local DiamondScene = {}

local UP = Vector3.yAxis
local AWAY = 260 -- le joueur et la lame, hors des plans où ils sont, sont tenus aussi haut
local HEART = 0.6 -- le cœur de l'Impératrice, en part de sa hauteur

local function ease(name: string?, a: number): number
	if name == "Out" then
		return 1 - (1 - a) ^ 3
	elseif name == "In" then
		return a ^ 2.2
	end
	return a * a * (3 - 2 * a)
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

local function along(list: { number }, a: number): number
	return list[1] + (list[#list] - list[1]) * a
end

local function vec(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function alongVec(list: { { number } }, a: number): Vector3
	return vec(list[1]):Lerp(vec(list[#list]), a)
end

-- nil : il manque le modèle ou le corps (la scène habituelle la remplace). `animalId` : l'espèce touchée
function DiamondScene.new(p: ThrowScene.Params, animalId: string): ThrowScene.Scene?
	local character = p.Character
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hand, head = character:FindFirstChild("RightHand"), character:FindFirstChild("Head")
	local animalRoot = p.Model.PrimaryPart
	if
		not humanoid
		or not animalRoot
		or not (root and root:IsA("BasePart"))
		or not (hand and hand:IsA("BasePart"))
		or not (head and head:IsA("BasePart"))
	then
		return nil
	end
	local size = Config.Empress.Height
	local tall = math.clamp(size.Base + size.PerAnimal * p.Height, size.Min, size.Max)
	local queen = Empress.new(tall)
	if not queen then
		return nil
	end
	local camera, held = p.Camera, p.Held
	local afar = p.From ~= nil
	local line = Config.timeline(afar)
	local at = line.At
	local stage = Throws.Stage
	local palette = Impacts.Blades[Config.Impact.Blade]
	local unit = tall / Config.Empress.Tall

	-- Repères : droite, haut, vers l'animal
	local ahead = p.Ahead.Unit
	local right = ahead:Cross(UP)
	local scale = math.min(Cinematic.scaleFor(p.Height), stage.MaxScale)
	local ground = p.Spot
	local prey = ground + UP * (p.Height / 2)
	local halfLane = World.Lane.Width / 2 - stage.WallMargin
	local frame, box = p.Model:GetBoundingBox()
	local long = math.max(box.X, box.Z, p.Height * 0.8)
	local front = (math.abs(frame.RightVector:Dot(ahead)) * box.X + math.abs(frame.LookVector:Dot(ahead)) * box.Z) / 2
	local frameScale = math.max(scale, long / stage.Frame.Long, p.Height / stage.Frame.Height)
	local foot = ground - ahead * (front + Config.Empress.Gap * tall)
	local both = (foot + ground) / 2 + UP * tall * 0.35
	local radius = math.max(stage.Circle * scale, long * stage.Around)
	local sky = ground - ahead * stage.Sky.Back * scale + UP * stage.Sky.Height * scale
	sky = Vector3.new(math.clamp(sky.X, -halfLane + 4, halfLane - 4), sky.Y, sky.Z)
	local land = ground - ahead * (radius + stage.Land.Back) + right * stage.Land.Side + UP * p.GroundOffset
	local flakeAt = math.max(at.Flake or 0, 0)

	local gate = Gate.new(foot, tall)
	local cloud = Gems.cloud(tall)
	local beds: { Gems.Bed } = {}
	local manga = Manga.new(camera, p.Gui)
	local impact = Impact.new(camera, p.Gui, Config.Impact.Blade)
	local plate = SkyPlate.new()
	local images = Impacts.images(Config.Impact.Blade)
	for _, image in Config.Textures do
		table.insert(images, image)
	end
	-- Ses deux visages, ses mains, les éclats : sans ça, chacun arrive flou au moment où il apparaît
	for _, item in queen.Model:GetDescendants() do
		if item:IsA("MeshPart") and item.TextureID ~= "" and not table.find(images, item.TextureID) then
			table.insert(images, item.TextureID)
		end
	end
	for _, name in { "Shard", "Splinter", "Brilliant" } do
		local source = Gems.piece(name)
		if source and source.TextureID ~= "" and not table.find(images, source.TextureID) then
			table.insert(images, source.TextureID)
		end
	end
	local warm: Instance? = Fire.warm(p.Gui, true, images)

	-- L'animal changé en diamant attend, invisible, à la même place et dans la même pose
	local gem = ProvisionalAnimal.build("DiamondPrey", animalId, Config.Id, nil, CFrame.new(ground))
	gem:ScaleTo(p.Height / math.max(tonumber(gem:GetAttribute("Height")) or p.Height, 0.1))
	gem:PivotTo(p.Model:GetPivot())
	local posed: { [string]: Motor6D } = {}
	for _, item in p.Model:GetDescendants() do
		if item:IsA("Motor6D") then
			posed[item.Name] = item
		end
	end
	local gemParts: { { Part: BasePart, High: number } } = {}
	-- Une image posée sur une pièce ne disparaît pas avec elle : on l'éteint aussi
	local function show(part: BasePart, on: boolean)
		part.LocalTransparencyModifier = if on then 0 else Config.Warm
		for _, item in part:GetChildren() do
			if item:IsA("Decal") then -- et les Texture, qui en héritent
				item.LocalTransparencyModifier = if on then 0 else Config.Warm
			end
		end
	end
	for _, item in gem:GetDescendants() do
		if item:IsA("Motor6D") and posed[item.Name] then
			item.C0 = posed[item.Name].C0
			item.Transform = posed[item.Name].Transform
		elseif item:IsA("BasePart") then
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			show(item, false)
			table.insert(gemParts, { Part = item, High = item.Position.Y - ground.Y })
		end
	end
	if gem.PrimaryPart then
		gem.PrimaryPart.Anchored = true
	end
	gem.Parent = Workspace
	local preyParts: { { Part: BasePart, High: number } } = {}
	for _, item in p.Model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(preyParts, { Part = item, High = item.Position.Y - ground.Y })
		end
	end

	local flake: MeshPart? = nil
	local flakeSource = Gems.piece("Brilliant")
	if flakeSource and not afar then
		local made = flakeSource:Clone()
		made.Size = flakeSource.Size * Config.Flake.Size
		made.Parent = Workspace
		flake = made
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(Config.Empress.Light.Color)
	light.Brightness = Config.Empress.Light.Brightness
	light.Range = math.min(Config.Empress.Light.Range * tall, 60)
	local lamp = Bloom.ghost("DiamondLamp", foot)
	light.Parent = lamp
	lamp.Parent = Workspace

	local pose: DashPose.Handle? = nil
	local extras: { Instance } = {}
	local restore: (() -> ())? = nil
	local daySky: Sky? = nil
	local flying = false
	local walkers = false -- les animaux du couloir étaient visibles
	local turned = 0 -- part de l'animal changée en diamant
	local gone = false
	local alive = true
	local now = 0

	local gateAt, descendAt, touchAt = at.Gate, at.Descend, at.Touch
	local pointAt = at.Choose + (at.Whirl - at.Choose) * Config.PointAt
	local convergeAt = at.Choose + (at.Whirl - at.Choose) * Config.ConvergeAt
	local changeAt = at.Whirl + (at.Still - at.Whirl) * Config.TurnAt
	local fistAt = at.Close + (at.Hit - at.Close) * Config.FistAt
	local leaveAt = at.Blast + (line.Total - at.Blast) * Config.Leave.At

	-- Elle descend, de plus en plus lentement, et se pose au début de « Touch »
	local function footAt(t: number): Vector3
		local u = math.clamp((t - gateAt) / (touchAt - gateAt), 0, 1)
		local high = Config.Empress.From * tall * (1 - u) ^ 2.1
		local float = math.sin(t * 2.1) * Config.Empress.Float * tall * (1 - smooth((u - 0.75) * 4))
		if t >= leaveAt then
			high += (t - leaveAt) ^ 2 * tall * 0.5
		end
		return foot + UP * math.max(high + float * math.min(high, 1), 0)
	end
	local function queenAt(t: number): CFrame
		-- Un léger tour sur elle-même en descendant ; posée, elle lui fait face
		local u = math.clamp((t - gateAt) / (touchAt - gateAt), 0, 1)
		return CFrame.lookAlong(footAt(t), ahead) * CFrame.Angles(0, math.rad(70) * (1 - smooth(u)), 0)
	end

	-- La lame du mode Lancer : elle fonce sur lui et gèle à un souffle
	local from = p.From or sky
	local stopTip = prey - ahead * (front + Config.Stop.Gap)
	local way = (stopTip - from).Unit
	local frozenAt = (at.Freeze or 0) + (at.Frost - (at.Freeze or 0)) * 0.45
	local bladeMiddle = from
	local function bladeAt(t: number): CFrame
		if t >= gateAt then
			return CFrame.new(ground + UP * AWAY)
		end
		local u = math.clamp(t / math.max(frozenAt, 0.01), 0, 1)
		local tip = from:Lerp(stopTip, u ^ 0.8)
		bladeMiddle = tip - way * Config.Stop.Long / 2
		local spin = (1 - u) ^ Config.Stop.Power * Config.Stop.Turns * math.pi * 2
		return CFrame.lookAlong(tip - way * Config.Stop.Long, way, UP)
			* CFrame.Angles(-math.pi / 2, 0, 0)
			* CFrame.Angles(0, spin, 0)
	end

	local function anchorOf(name: string): (Vector3, number)
		if name == "Prey" then
			return prey, frameScale
		elseif name == "Queen" then
			return footAt(now) + UP * HEART * tall, unit
		elseif name == "Face" then
			return queen:Where("Head") + UP * 0.8 * unit, unit
		elseif name == "Hand" then
			return queen:Where("HandRPoint"), unit
		elseif name == "Feet" then
			return foot, unit
		elseif name == "Both" then
			return both, math.max(unit, frameScale)
		elseif name == "Blade" then
			return bladeMiddle, 1
		end
		return (head :: BasePart).Position, 1
	end

	local function film(t: number)
		local timed = line.Shots[1]
		for _, item in line.Shots do
			if t >= item.At then
				timed = item
			end
		end
		local shot = timed.Shot
		local a = math.clamp((t - timed.At) / timed.Seconds, 0, 1)
		local u = ease(shot.Ease, a)
		local anchor, grown = anchorOf(shot.On)
		local function place(v: Vector3): Vector3
			return (right * v.X + UP * v.Y + ahead * v.Z) * grown
		end
		local eye = place(alongVec(shot.Eye, u))
		if shot.Orbit then
			eye = CFrame.Angles(0, -math.rad(along(shot.Orbit, u)), 0) * eye
		end
		local spot = anchor + eye
		spot =
			Stage.offHub(Vector3.new(math.clamp(spot.X, -halfLane, halfLane), math.max(spot.Y, ground.Y + 0.6), spot.Z))
		local roll = if shot.Roll then math.rad(along(shot.Roll, u)) else 0
		camera.FieldOfView = along(shot.Fov, u) * impact.Zoom
		camera.CFrame = CFrame.lookAt(spot, anchor + place(alongVec(shot.Look, u)))
			* CFrame.Angles(0, 0, roll + impact.Roll)
			* (if shot.Id == "Hit" or shot.Id == "Still" then CFrame.identity else CameraShake.offset())
		camera.Focus = CFrame.new(anchor) -- Roblox ne dessine que ce qui est près de ce point
		plate:Paint(camera, shot.Sky[1], shot.Sky[#shot.Sky], math.min(a * 2, 1), shot.Stars or 0)
		LightingController:SetMood(Config.Moods[shot.Mood] :: any, shot.MoodSeconds or 0)
	end

	-- L'animal se change en diamant, du bas vers le haut
	local function change(share: number)
		if share <= turned then
			return
		end
		turned = share
		local reached = share * 1.1 * box.Y
		for _, item in gemParts do
			show(item.Part, item.High <= reached)
		end
		for _, item in preyParts do
			show(item.Part, item.High > reached)
		end
		gate:Glints(ground + UP * math.min(reached, box.Y), long * 0.6, 4)
		if share >= 1 then
			Stage.hide(p.Model)
		end
	end

	local function cast(): { Impact.Actor }
		return { { Model = gem } }
	end

	local function blast(t: number)
		gone = true
		Stage.hide(p.Model)
		gem:Destroy()
		p.OnBlast()
		cloud:Blast(t)
		local crystals, big = Config.Crystals, math.max(p.Height, long * 0.6)
		table.insert(beds, Gems.bed(crystals.Bloom, ground, long * 0.6, big * 0.72, crystals.BloomWide, t))
		local cfg = Config.Blast
		DashFx.waves(cfg.Waves, ground, prey, ahead)
		table.insert(
			extras,
			Bloom.burst(
				prey,
				Impacts.hero(Config.Impact.Blade),
				palette,
				cfg.Burst.Size * frameScale,
				cfg.Burst.Seconds,
				6
			)
		)
		table.insert(
			extras,
			Bloom.pillar(ground, UP, palette, cfg.Pillar.Width * frameScale, cfg.Pillar.Height, cfg.Pillar.Stay)
		)
		gate:Glints(prey, long * 1.6, 60)
	end

	local steps: { Sequencer.Step } = {}
	local function on(t: number?, run: () -> ())
		if t then
			table.insert(steps, { t = t, run = run })
		end
	end

	table.insert(steps, {
		t = 0,
		duration = line.Total,
		run = function()
			if warm then
				warm:Destroy()
				warm = nil
			end
			held:SetSwinging(false)
			held:SetAura(false)
			walkers = AmbientController:IsVisible()
			if walkers then
				AmbientController:SetVisible(false) -- personne d'autre à l'image
			end
			daySky = Lighting:FindFirstChildOfClass("Sky")
			if daySky then
				daySky.Parent = nil
			end
			if afar then
				flying = true
				held:Fly(
					function()
						return bladeAt(now)
					end,
					999,
					function()
						return bladeAt(now) + right * 2
					end
				)
				held:SetScale(Config.Stop.Long / held:Length())
				return
			end
			local offset = (hand :: BasePart).CFrame:ToObjectSpace(held:HandCFrame())
			root.Anchored = true
			pose =
				DashPose.start(character, root, humanoid, { Offset = offset, Dual = held:IsPair() }, ThrowPoses, "Hold")
		end,
		update = function(_a: number, t: number)
			now = t
			if not afar then
				-- Il flotte, figé ; puis il n'est plus à l'image
				local body = if t < at.Frost then sky - UP * 0.4 * t else sky + UP * AWAY
				root.CFrame = CFrame.lookAlong(body, ahead)
			end
			if afar then
				bladeAt(t) -- la caméra suit la lame de cette image, pas de la précédente
			end
			queen:Place(if t >= gateAt then queenAt(t) else CFrame.new(foot + UP * AWAY), t)
			film(t)
			local drop = flake
			if drop then
				if t < at.Frost then
					local u = (t - flakeAt) / (at.Frost - flakeAt)
					local spot = alongVec({ Config.Flake.From, Config.Flake.To }, u)
					local face = (head :: BasePart).Position
					drop.CFrame = CFrame.new(face + right * spot.X + UP * spot.Y + ahead * spot.Z)
						* CFrame.Angles(0.4, t * 3, 0.3)
				else
					drop:Destroy()
					flake = nil
				end
			end
			local heart = footAt(t)
			lamp.Position = heart + UP * tall * 0.7 + ahead * tall * 0.35
			light.Enabled = t >= gateAt and t < leaveAt
			cloud:Step(t, camera.CFrame.Position, { At = heart, Size = tall }, {
				At = ground,
				Radius = math.max(long / 2, 2),
				Height = p.Height,
			})
			if t >= changeAt and not gone then
				change(math.clamp((t - changeAt) / Config.Turn.Seconds, 0, 1))
			end
			if t >= leaveAt then
				queen:Dissolve((t - leaveAt) / Config.Leave.Seconds, function(spot: Vector3)
					gate:Glints(spot, unit * 1.2, Config.Leave.Glints)
				end)
			end
			local halo = Config.Empress.Halo
			gate:Halo(
				heart + UP * halo.Up * tall - camera.CFrame.LookVector * -halo.Back * tall,
				halo.Size * tall,
				if t >= descendAt and t < leaveAt then smooth((t - descendAt) / 0.8) else 0,
				t
			)
			gate:Step(t, camera)
			for _, bed in beds do
				bed:Step(t)
			end
			manga:Step()
			impact:Step()
		end,
	})

	-- Le temps gèle
	on(at.Flake, function()
		manga:Band(true)
		SoundController:Play("diamond_flake")
	end)
	on(if at.Flake then at.Frost - 0.12 else nil, function()
		manga:Band(false)
	end)
	on(if afar then frozenAt else nil, function()
		manga:Flash(Color3.fromHex(palette.Paper), 0.3)
		CameraShake.shake(0.5, 0.25)
		gate:Glints(stopTip, 5, 24)
		SoundController:Play("diamond_freeze")
	end)
	on(at.Frost, function()
		gate:Frost(at.Frost, ground, Config.Frost.Prey * frameScale)
		SoundController:Play("diamond_frost")
		local clear = Apex.Clearing
		restore = Clearing.make(
			ground,
			ahead,
			clear.Back * frameScale,
			front + clear.Front * frameScale,
			clear.Arches,
			World.Lane.Width / 2
		)
	end)

	-- Le ciel s'ouvre, elle descend
	on(gateAt, function()
		if flying then
			held:SetSwinging(false)
		end
		gate:Open(gateAt)
		cloud:Appear(gateAt + 0.5)
		SoundController:Play("diamond_gate", nil, nil, changeAt - gateAt) -- le sommet du chœur : le changement
	end)
	on(descendAt, function()
		SoundController:Play("diamond_descend")
	end)
	on(at.Eyes + (touchAt - at.Eyes) * Config.EyesOpenAt, function()
		queen:Eyes(true)
		gate:Glints(queen:Where("Head") + UP * 2.3 * unit, 1.2 * unit, 5) -- sur la couronne, jamais devant ses yeux
		SoundController:Play("diamond_eyes")
	end)
	on(touchAt, function()
		queen:To("Stand", 0.8)
		gate:Frost(touchAt, foot, Config.Frost.Queen * unit)
		table.insert(
			beds,
			Gems.bed(
				Config.Crystals.Touch,
				foot,
				unit,
				unit,
				Config.Crystals.Wide,
				touchAt + 0.08,
				(right * 7 + ahead * 4).Unit
			)
		)
		CameraShake.shake(0.35, 0.4)
		SoundController:Play("diamond_touch")
	end)

	-- Elle le choisit
	on(pointAt, function()
		queen:To("Choose", 0.55)
		SoundController:Play("diamond_choose")
	end)
	on(pointAt + 0.25, function()
		queen:Hand("HandRPoint")
	end)
	on(convergeAt, function()
		cloud:Converge(convergeAt, changeAt)
		SoundController:Play("diamond_whirl", nil, nil, changeAt - convergeAt)
	end)
	on(changeAt, function()
		manga:Flash(Color3.fromHex(palette.Paper), 0.35)
		gate:Glints(prey, long, Config.Turn.Glints)
		CameraShake.shake(0.7, 0.4)
		cloud:Still(changeAt)
		MutationShine.attach(gem, Config.Id, tonumber(gem:GetAttribute("Height")) or p.Height)
		SoundController:Play("diamond_turn")
	end)

	-- Le silence, puis la main se referme
	on(at.Still, function()
		CameraShake.clear()
		SoundController:Play("diamond_still")
	end)
	on(at.Close, function()
		queen:To("Close", 0.4)
	end)
	on(fistAt, function()
		queen:Hand("HandRFist")
		gate:Glints(queen:Where("HandRPoint"), 1.4 * unit, 12)
		CameraShake.shake(0.4, 0.2)
		SoundController:Play("diamond_close")
	end)
	on(at.Hit - Impacts.ReadyBefore, function()
		impact:Ready(Config.Impact.Moment, cast(), prey)
	end)
	on(at.Hit, function()
		CameraShake.clear()
		impact:Play(Config.Impact.Moment, cast(), prey)
		SoundController:Play("diamond_hit")
	end)
	on(at.Blast, function()
		impact:Cut()
		gate:Dim(0.35)
		blast(at.Blast)
		queen:Hand("HandROpen")
		queen:To("Leave", 0.9)
		CameraShake.shake(1.5, 0.8)
		SoundController:Play("diamond_blast")
	end)
	on(leaveAt, function()
		SoundController:Play("diamond_leave")
	end)

	local scene = { Steps = steps, Seconds = line.Total } :: ThrowScene.Scene
	function scene:Destroy()
		if not alive then
			return
		end
		alive = false
		if walkers then
			AmbientController:SetVisible(true)
		end
		if daySky then
			daySky.Parent = Lighting
			daySky = nil
		end
		if warm then
			warm:Destroy()
		end
		if pose then
			pose:Destroy()
			pose = nil
			root.CFrame = CFrame.lookAlong(land, ahead)
		end
		if restore then
			restore()
		end
		if flying then
			flying = false
			held:SetScale(1)
			held:Catch()
		end
		held:SetAura(true)
		Stage.hide(p.Model)
		for _, item in extras do
			item:Destroy()
		end
		for _, bed in beds do
			bed:Destroy()
		end
		if flake then
			flake:Destroy()
		end
		lamp:Destroy()
		gem:Destroy()
		queen:Destroy()
		cloud:Destroy()
		gate:Destroy()
		plate:Destroy()
		manga:Destroy()
		impact:Destroy()
	end
	return scene
end

return DiamondScene
