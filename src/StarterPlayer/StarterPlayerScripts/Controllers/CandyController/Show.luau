--!strict
-- Scène de la machine du pôle Nord (Config/CandyMachine.Scene) : les sucres d'orge tombent dans la cheminée, l'animal monte
-- sur le tapis et disparaît, la chaudière bondit de plus en plus vite, silence, puis elle éclate de confettis et il
-- jaillit de l'autre côté, rayé, tout près de nous. Les points sont dans le repère de la machine.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local ChestConfig = require(ReplicatedStorage.Config.ChestScene)
local Config = require(ReplicatedStorage.Config.CandyMachine)
local Icons = require(ReplicatedStorage.Config.Icons)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CameraShake = require(script.Parent.Parent.CameraShake)
local CinematicController = require(script.Parent.Parent.CinematicController)
local Sequencer = require(script.Parent.Parent.CinematicController.Sequencer)
local Stage = require(script.Parent.Parent.CinematicController.Stage)
local SoundController = require(script.Parent.Parent.SoundController)
local Fx = require(script.Parent.Parent.ThrowController.Fx)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local MutationShine = require(UI:WaitForChild("MutationShine"))
local UIKit = require(UI:WaitForChild("UIKit"))

type View = { Eye: { number }, At: { number }, Fov: number }
type Actor = { Model: Model, Root: BasePart, Rig: AnimalRig.Rig?, Belt: number, Shown: number }

local PUFF_SECONDS = 0.9

local cfg = Config.Scene
local Show = {}

local function vec(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

local function share(t: number, from: number, seconds: number): number
	return math.clamp((t - from) / seconds, 0, 1)
end

-- Nuage de cubes qui montent, gonflent et s'effacent
function Show.puff(at: Vector3, color: Color3, count: number, size: number)
	for _ = 1, count do
		local cube = Instance.new("Part")
		cube.Name = "Steam"
		cube.Material = Enum.Material.SmoothPlastic
		cube.Color = color
		cube.Size = Vector3.one * size * 0.5
		cube.CFrame = CFrame.new(at + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * size)
			* CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		cube.Transparency = 0.15
		cube.Anchored = true
		cube.CanCollide = false
		cube.CanQuery = false
		cube.CanTouch = false
		cube.CastShadow = false
		cube.Parent = Workspace
		local drift = Vector3.new((math.random() - 0.5) * 3, 3 + math.random() * 3, (math.random() - 0.5) * 3)
			* size
			* 0.6
		TweenService:Create(cube, TweenInfo.new(PUFF_SECONDS, Enum.EasingStyle.Quad), {
			Size = Vector3.one * size * (1.1 + math.random() * 0.7),
			CFrame = cube.CFrame * CFrame.Angles(1, 1, 0) + drift,
			Transparency = 1,
		}):Play()
		Debris:AddItem(cube, PUFF_SECONDS)
	end
end

-- L'animal, prêt pour la scène : à la taille du tapis puis à celle de la fin
local function actor(record: any, candy: boolean): Actor?
	local model =
		ProvisionalAnimal.build("Dipped", record.Id, record.Mutation, "Normal", CFrame.identity, "Caught", candy)
	local root = model.PrimaryPart
	if not root then
		model:Destroy()
		return nil
	end
	local height = ProvisionalAnimal.height(record.Id, "Normal", "Caught")
	local long = height * Animals.ById[record.Id].Long
	MutationShine.attach(model, record.Mutation, height, candy)
	return {
		Model = model,
		Root = root,
		Rig = AnimalRig.animate(model, record.Id, 0),
		Belt = math.min(cfg.Animal.Belt / height, cfg.Animal.Long / long),
		Shown = math.min(cfg.Animal.Shown / height, cfg.Animal.Shown * 1.4 / long),
	}
end

-- Texte de la fin : ce qu'il est devenu, et son revenu qui grimpe
local function reveal(gui: ScreenGui, record: any): () -> ()
	local screen = UIKit.screenScale()
	local holder = UIKit.frame(gui, "Reveal", UDim2.fromOffset(900, 260))
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.fromScale(cfg.TextSpot[1], cfg.TextSpot[2])
	local scale = Instance.new("UIScale")
	scale.Scale = screen * 0.3
	scale.Parent = holder
	local text = Strings.get("Candy.Reveal")
	local title = UIKit.chunkyLabel({
		Name = "Title",
		Text = text,
		TextSize = UIKit.fitText(text, 104, 40, 880),
		Size = UDim2.new(1, 0, 0, 120),
		Parent = holder,
	})
	title.TextColor3 = Color3.new(1, 1, 1)
	UIKit.gradient(title:FindFirstChild("Front") :: Instance, { "#FFFFFF", "#FFFFFF", "#FF5A6A", "#E3263A" }, 90)
	local name = UIKit.chunkyLabel({
		Name = "Animal",
		Text = Strings.get(`Animal.{record.Id}`),
		TextSize = 38,
		Size = UDim2.new(1, 0, 0, 44),
		Parent = holder,
	})
	name.Position = UDim2.fromOffset(0, 118)
	local gain = UIKit.chunkyLabel({
		Name = "Gain",
		TextSize = 60,
		Color = Theme.Colors.Cash,
		Size = UDim2.new(1, 0, 0, 70),
		Parent = holder,
	})
	gain.Position = UDim2.fromOffset(0, 168)
	UIKit.tween(scale, 0.35, { Scale = screen }, Enum.EasingStyle.Back)

	local before = PlotMath.animalIncome(record, Animals, Rolls)
	local startedAt = os.clock()
	return function()
		local u = smooth((os.clock() - startedAt - 0.25) / 0.8)
		gain.Text = `×{Rolls.CandyMult}   {Format.perSecond(before * (1 + (Rolls.CandyMult - 1) * u))}`
	end
end

-- Joue la scène ; rend ce qui range derrière elle
function Show.play(machine: Model, base: CFrame, record: any): () -> ()
	local camera = Workspace.CurrentCamera :: Camera
	local gui = UIKit.screen("CandyShow", 32) -- au-dessus des bandes
	CinematicController:Hud():Bars(true) -- elles cachent aussi le HUD
	local before, after = actor(record, false), actor(record, true)
	local made: { Instance } = { gui }
	local restScale = machine:GetScale()
	local skip = false
	local clicks = UserInputService.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if
			kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.ButtonA
		then
			skip = true
		end
	end)
	local function cleanup()
		clicks:Disconnect()
		CinematicController:Hud():Bars(false)
		CameraShake.clear()
		machine:ScaleTo(restScale)
		machine:PivotTo(base)
		for _, one in { before, after } do
			if one then
				one.Model:Destroy()
			end
		end
		for _, item in made do
			item:Destroy()
		end
	end
	if not before or not after then
		return cleanup
	end

	local function spot(list: { number }): Vector3
		return (base * CFrame.new(vec(list))).Position
	end
	local function view(look: View): CFrame
		return CFrame.lookAt(spot(look.Eye), spot(look.At))
	end
	local stack = spot(cfg.Stack)
	local steam = Color3.fromHex(Config.Thaw.Steam)
	local colors = { Color3.fromHex(cfg.Colors[1]), Color3.fromHex(cfg.Colors[2]) }

	-- Feu de la chaudière : il clignote rouge et blanc quand elle s'emballe
	local fire = machine:FindFirstChild("BodyGlowA", true)
	local fireColor = if fire and fire:IsA("BasePart") then fire.Color else nil
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromHex("#FF9A3C")
	lamp.Range = 16
	lamp.Brightness = 0.6
	local lampSpot = Instance.new("Part")
	lampSpot.Size = Vector3.one
	lampSpot.Position = spot({ 0, 5, -8 })
	lampSpot.Transparency = 1
	lampSpot.Anchored = true
	lampSpot.CanCollide = false
	lampSpot.CanQuery = false
	lampSpot.CanTouch = false
	lampSpot.Parent = Workspace
	lamp.Parent = lampSpot
	table.insert(made, lampSpot)

	local wait, belt, inside = spot(cfg.Wait), spot(cfg.Belt), spot(cfg.Inside)
	local exit, land = spot(cfg.Exit), spot(cfg.Land)
	local out = base.RightVector -- sens du tapis
	local eye = spot(cfg.Reveal.Eye)
	-- À la fin, il nous regarde de trois quarts
	local facing = (eye - land) * Vector3.new(1, 0, 1)
	local turned = CFrame.Angles(0, math.rad(-28), 0) * facing.Unit

	local lastStep = os.clock()
	local function put(one: Actor, at: Vector3, look: Vector3, scale: number, moved: number, dt: number)
		if math.abs(one.Model:GetScale() - scale) > 0.001 then
			one.Model:ScaleTo(scale)
		end
		one.Root.CFrame = CFrame.lookAt(at, at + look)
		if one.Rig then
			one.Rig:Step(dt, moved)
		end
	end

	-- Où en est l'animal
	local last = wait
	local function act(t: number, dt: number)
		if t < cfg.BurstAt then
			local at, look = wait, (belt - wait) * Vector3.new(1, 0, 1)
			local jump = share(t, cfg.JumpAt, cfg.JumpSeconds)
			if jump > 0 then
				at = wait:Lerp(belt, jump) + Vector3.new(0, 4 * jump * (1 - jump) * cfg.JumpHeight, 0)
				look = look.Unit:Lerp(out, smooth(jump))
			end
			local ride = share(t, cfg.RideAt, cfg.RideSeconds)
			if ride > 0 then
				at, look = belt:Lerp(inside, ride), out
			end
			-- Le rayé attend dans la chaudière : ses images sont déjà dessinées quand il en sort
			local hidden = ride >= 1
			before.Model.Parent = if hidden then nil else Workspace
			after.Model.Parent = if hidden then Workspace else nil
			if hidden then
				put(after, base.Position + Vector3.new(0, 3, 0), out, after.Belt * 0.8, 0, dt)
			else
				put(before, at, look, before.Belt, if jump > 0 and jump < 1 then 0 else (at - last).Magnitude, dt)
			end
			last = at
			return
		end
		local fly = share(t, cfg.BurstAt, cfg.FlySeconds)
		local at = exit:Lerp(land, fly) + Vector3.new(0, 4 * fly * (1 - fly) * cfg.FlyHeight, 0)
		local since = t - cfg.BurstAt - cfg.FlySeconds
		-- Il s'écrase un peu en se posant, puis reprend sa taille
		local squash = if since > 0 then math.exp(-7 * since) * math.sin(since * 22) * 0.12 else 0
		local scale = after.Belt + (after.Shown - after.Belt) * smooth(fly)
		local look = (CFrame.Angles(0, (1 - fly) * math.pi * 2, 0) * turned)
		put(after, at, look, scale * (1 - squash), 0, dt)
	end

	-- La chaudière : un bond à chaque coup, ramassée pendant le silence, puis elle se détend
	local function throb(t: number)
		local up, roll, swell = 0, 0, 0
		local beat = cfg.Beat
		for index, at in cfg.Beats do
			local u = (t - at) / beat.Seconds
			if u >= 0 and u < 1 then
				local arc = math.sin(u * math.pi)
				local force = 0.5 + 0.5 * index / #cfg.Beats
				up += arc * beat.Height * force
				roll += arc * beat.Tilt * force * (if index % 2 == 0 then -1 else 1)
				swell += arc * beat.Swell * force
			end
		end
		if t >= cfg.HushAt and t < cfg.BurstAt then
			swell = -0.07 * smooth(share(t, cfg.HushAt, 0.2))
		elseif t >= cfg.BurstAt then
			local since = t - cfg.BurstAt
			swell = math.exp(-5 * since) * math.cos(since * 20) * 0.13
		end
		machine:ScaleTo(restScale * (1 + swell))
		machine:PivotTo(base * CFrame.new(0, up, 0) * CFrame.Angles(0, 0, math.rad(roll)))
	end

	-- Près du tapis tant qu'il entre, puis devant la chaudière, dont on s'approche
	local from, front, push, final = view(cfg.From), view(cfg.Front), view(cfg.Push), view(cfg.Reveal)
	local function film(t: number)
		local pass = smooth(share(t, cfg.PassAt, cfg.PassSeconds))
		local close = smooth(share(t, cfg.PassAt, cfg.HushAt - cfg.PassAt))
		local at = from:Lerp(front:Lerp(push, close), pass)
		local frontFov = cfg.Front.Fov + (cfg.Push.Fov - cfg.Front.Fov) * close
		local fov = cfg.From.Fov + (frontFov - cfg.From.Fov) * pass
		if t >= cfg.BurstAt then
			local swing = smooth(share(t, cfg.BurstAt, cfg.SwingSeconds))
			at = at:Lerp(final, swing)
			fov += (cfg.Reveal.Fov - fov) * swing + 9 * math.exp(-6 * (t - cfg.BurstAt))
			-- Elle continue d'avancer tout doucement
			at *= CFrame.new(0, 0, -1.6 * smooth(share(t, cfg.BurstAt, cfg.Seconds - cfg.BurstAt)))
		end
		camera.CFrame = at * CameraShake.offset()
		camera.FieldOfView = fov
		camera.Focus = CFrame.new(base.Position)
	end

	-- Un sucre d'orge vole de nous à la cheminée
	local function cane(index: number)
		local pour = cfg.Pour
		local part = Instance.new("Part")
		part.Size = Vector3.one * 0.2
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = Workspace
		local sign = Instance.new("BillboardGui")
		sign.Adornee = part
		sign.Size = UDim2.fromScale(pour.Size, pour.Size)
		sign.LightInfluence = 0
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = Icons.Images.Candy
		image.Parent = sign
		sign.Parent = part
		table.insert(made, part)
		local start = (camera.CFrame * CFrame.new((index % 5 - 2) * 1.6, -5, -13)).Position
		return function(u: number)
			local eased = u * u
			part.Position = start:Lerp(stack, eased) + Vector3.new(0, 4 * u * (1 - u) * pour.Rise * 0.5, 0)
			image.Rotation = u * 400 + index * 40
			sign.Enabled = u < 1
			if u >= 1 then
				Fx.burst(stack, colors[index % 2 + 1], 2, 0.4)
			end
		end
	end

	local count: (() -> ())? = nil
	local steps: { Sequencer.Step } = {
		{
			t = 0,
			duration = cfg.Seconds,
			update = function(_, t: number)
				local now = os.clock()
				local dt = math.min(now - lastStep, 0.1)
				lastStep = now
				throb(t)
				act(t, dt)
				film(t)
				if count then
					count()
				end
			end,
		},
		{
			t = cfg.JumpAt,
			run = function()
				SoundController:Play("machine_hop")
			end,
		},
		{
			t = cfg.RideAt + cfg.RideSeconds,
			run = function()
				SoundController:Play("machine_start")
				Show.puff(inside, steam, 5, 2)
			end,
		},
		{
			t = cfg.HushAt,
			run = function()
				SoundController:Play("machine_hush")
				if fire and fire:IsA("BasePart") then
					fire.Color = colors[2]
				end
				lamp.Color = colors[2]
			end,
		},
		{
			t = cfg.BurstAt,
			run = function()
				SoundController:Play("machine_burst")
				CameraShake.shake(0.5, 0.5)
				lamp.Brightness = 2.5
				TweenService:Create(lamp, TweenInfo.new(0.7), { Brightness = 0.6 }):Play()
				for index = 1, 2 do
					Fx.burst(stack, colors[index], 40, 1.2)
					Fx.burst(exit, colors[index], 12, 0.8)
				end
				Show.puff(stack, steam, 10, 3.4)
				Show.puff(exit, steam, 6, 2.6)
				if fire and fire:IsA("BasePart") and fireColor then
					fire.Color = fireColor
				end
				local cover = UIKit.cover(gui, "Flash", Theme.Colors.WarmWhite)
				cover.BackgroundTransparency = 0.45
				UIKit.tween(cover, 0.35, { BackgroundTransparency = 1 })
			end,
		},
		{
			t = cfg.BurstAt + cfg.FlySeconds,
			run = function()
				SoundController:Play("machine_land")
				CameraShake.shake(0.28, 0.3)
				Show.puff(land + Vector3.new(0, 0.6, 0), steam, 9, 2)
				Fx.burst(land + Vector3.new(0, 1, 0), colors[1], 10, 0.6)
				Fx.burst(land + Vector3.new(0, 1, 0), colors[2], 10, 0.6)
				Stage.rays(after.Root, cfg.Animal.Shown / 2, 30, Color3.fromHex("#FFD9DD"), ChestConfig.Open.Rays)
			end,
		},
		{
			t = cfg.TextAt,
			run = function()
				count = reveal(gui, record)
				skip = false -- un clic d'avant ne compte pas
			end,
		},
	}
	for index = 1, cfg.Pour.Canes do
		local fly: ((u: number) -> ())? = nil
		table.insert(
			steps,
			{
				t = cfg.Pour.At + (index - 1) * cfg.Pour.Every,
				duration = cfg.Pour.Seconds,
				run = function()
					fly = cane(index)
					if index % 2 == 1 then
						SoundController:Play("machine_cane", nil, 1 + index * 0.03)
					end
				end,
				update = function(u: number)
					if fly then
						fly(u)
					end
				end,
			} :: Sequencer.Step
		)
	end
	for index, at in cfg.Beats do
		table.insert(
			steps,
			{
				t = at,
				run = function()
					SoundController:Play("machine_beat", nil, 0.9 + index * 0.05)
					CameraShake.shake(cfg.Beat.Shake * (0.5 + index / #cfg.Beats), cfg.Beat.Seconds)
					Show.puff(stack, if index % 2 == 0 then steam else colors[1], 3, 1.6 + index * 0.25)
					if fire and fire:IsA("BasePart") then
						fire.Color = colors[index % 2 + 1]
					end
					lamp.Color = colors[index % 2 + 1]
					lamp.Brightness = 0.6 + index * 0.12
				end,
			} :: Sequencer.Step
		)
	end

	local startedAt = os.clock()
	local ok, problem = pcall(Sequencer.play, steps, function(): boolean
		return skip and os.clock() - startedAt >= cfg.SkipAt
	end)
	if fire and fire:IsA("BasePart") and fireColor then
		fire.Color = fireColor
	end
	if not ok then
		cleanup()
		error(problem)
	end
	return cleanup
end

return Show
