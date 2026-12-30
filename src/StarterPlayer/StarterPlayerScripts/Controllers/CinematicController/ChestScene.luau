--!strict
-- Ouverture d'un coffre (doc 07 §E, Config/ChestScene) : le coffre tombe ou se tient déjà là, trois coups le font
-- sauter, il tremble, silence, puis le couvercle claque en arrière : lumière, rayons, pièces, et les lots en sortent.
-- La pose du coffre est calculée à chaque image d'après l'heure de la scène. S'il cache un œuf, la suite est jouée par
-- Outcome, à partir de `Mouth` (la bouche du coffre) et de `EggSpot` (le sol devant lui).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.ChestScene)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CameraShake = require(script.Parent.Parent.CameraShake)
local SoundController = require(script.Parent.Parent.SoundController)
local Fx = require(script.Parent.Parent.ThrowController.Fx)
local Sequencer = require(script.Parent.Sequencer)
local Stage = require(script.Parent.Stage)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Context = {
	Camera: Camera,
	Gui: ScreenGui,
	Chest: Model, -- Root ancrée, « Body » puis « Lid » tenus par des Motor6D du même nom
	Falls: boolean,
	Bursts: boolean, -- un cadeau de Noël : pas de couvercle, il éclate en morceaux de papier
	Toward: Vector3, -- du coffre vers la caméra, à l'horizontale
	Gift: any,
	Egg: boolean,
	OnOpen: (() -> ())?,
	Lifts: boolean?, -- une fois ouvert, la caméra est à l'appelant (OnOpen)
}
export type Scene = {
	Steps: { Sequencer.Step },
	Seconds: number,
	Mouth: Vector3,
	EggSpot: Vector3,
	Finish: (self: Scene) -> (), -- va tout de suite à la fin : coffre ouvert, lots en place (PASSER)
	Destroy: (self: Scene) -> (),
}
type Lot = { Icon: string, Text: string, Color: string }

local ChestScene = {}

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Dépasse un peu, puis revient
local function back(a: number): number
	local x = math.clamp(a, 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

-- L'œuf du serveur, sous la forme que montre Outcome : les crans de taille, sans cote
function ChestScene.result(egg: any): any
	local steps = {}
	for index, size in Rolls.Sizes do
		if index > 1 then
			table.insert(steps, { kind = "Size", id = size.Id, oneIn = 1 / size.P })
		end
		if size.Id == egg.size then
			break
		end
	end
	if egg.size == Rolls.Sizes[1].Id then
		steps = {}
	end
	return { mutation = egg.mutation, size = egg.size, income = egg.income, oneInSteps = steps }
end

-- Ce que le coffre a donné, en plaques
local function lots(gift: any): { Lot }
	local list: { Lot } = {}
	local cash, range = tonumber(gift.cash) or 0, tonumber(gift.range) or 0
	local lucky = tonumber(gift.luckySlash) or 0
	local candy = tonumber(gift.candy) or 0
	if candy > 0 then
		table.insert(list, {
			Icon = "Candy",
			Text = Strings.get("Chest.Candy", { n = candy }),
			Color = Theme.Colors.Candy,
		})
	end
	if cash > 0 then
		table.insert(list, {
			Icon = "Cash",
			Text = Strings.get("Chest.Cash", { price = Format.money(cash) }),
			Color = Theme.Buttons.buy.Fill,
		})
	end
	if range > 0 then
		table.insert(list, {
			Icon = "Range",
			Text = Strings.get("Chest.Range", { n = Format.number(range) }),
			Color = Theme.Colors.Range,
		})
	end
	if lucky > 0 then
		table.insert(list, {
			Icon = "Clover",
			Text = Strings.get("Chest.LuckySlash", { n = lucky }),
			Color = Theme.Headers.Animals,
		})
	end
	return list
end

function ChestScene.new(ctx: Context): Scene
	local camCfg, fallCfg, knockCfg = Config.Camera, Config.Fall, Config.Knock
	local openCfg, cardCfg = Config.Open, Config.Cards
	local camera, chest = ctx.Camera, ctx.Chest
	local toward = ctx.Toward.Unit
	local right = -toward:Cross(Vector3.yAxis) -- droite de l'écran
	local root = chest.PrimaryPart :: BasePart
	local rest = root.CFrame
	local base = rest.Position
	local lid = chest:FindFirstChild("Lid", true)
	local joint: Motor6D? = nil
	for _, item in chest:GetDescendants() do
		if item:IsA("Motor6D") and item.Name == "Lid" then
			joint = item
		end
	end
	local lidRest = if joint then joint.C0 else CFrame.identity
	local color = Color3.fromHex(Config.Colors[chest.Name] or Config.Colors.Free)
	local rewards = lots(ctx.Gift)
	local times = Config.times(ctx.Falls, #rewards)

	local scene = {
		Steps = {},
		Seconds = times.Seconds,
		Mouth = base + Vector3.new(0, Config.Egg.Mouth, 0),
		EggSpot = base + toward * Config.Egg.Ahead,
	} :: Scene

	------------------------------------------------------------------------------------------------
	-- Pose du coffre et caméra, à l'heure `t` de la scène

	local gone = false -- le cadeau a éclaté
	local function pose(t: number)
		local up, pitch, roll, open = 0, 0, 0, 0
		local landAt = times.LandAt
		if landAt and t < landAt then
			local u = math.clamp((t - fallCfg.At) / fallCfg.Seconds, 0, 1)
			up = (1 - u * u) * fallCfg.Height
			roll = math.rad(fallCfg.Turn) * (1 - u)
		elseif landAt then
			local u = math.clamp((t - landAt) / fallCfg.Bounce.Seconds, 0, 1)
			up = 4 * u * (1 - u) * fallCfg.Bounce.Height
			roll = -math.rad(fallCfg.Turn) * 0.15 * math.sin(u * math.pi)
		end
		for index, at in times.KnockAt do
			local u = (t - at) / knockCfg.Seconds
			if u >= 0 and u < 1 then
				local arc = math.sin(u * math.pi)
				up += arc * knockCfg.Hop[index]
				roll += math.rad(knockCfg.Roll[index]) * arc * (if index % 2 == 0 then -1 else 1)
				open = math.rad(knockCfg.Lid[index]) * arc
			end
		end
		local tremble = Config.Tremble
		if t >= times.TrembleAt and t < times.HushAt then
			local u = (t - times.TrembleAt) / tremble.Seconds
			local wave = math.sin((t - times.TrembleAt) * tremble.Frequency * 2 * math.pi)
			roll += math.rad(tremble.Angle) * u * wave
			open = math.rad(knockCfg.Lid[1]) * u * math.abs(wave)
		end
		if t >= times.OpenAt then
			local u = (t - times.OpenAt) / openCfg.Seconds
			open = math.rad(openCfg.Degrees) * back(u)
			up += math.sin(math.clamp(u, 0, 1) * math.pi) * openCfg.Hop
			pitch = math.rad(6) * math.sin(math.clamp(u, 0, 1) * math.pi)
		end
		if gone then
			return
		end
		local at = rest * CFrame.new(0, up, 0) * CFrame.Angles(pitch, 0, roll)
		if ctx.Bursts then
			chest:PivotTo(at) -- ses pièces sont ancrées, sans articulation
		else
			root.CFrame = at
		end
		if joint then
			joint.C0 = lidRest * CFrame.Angles(open, 0, 0)
		end
	end

	local camFrom, fovFrom = camera.CFrame, camera.FieldOfView
	local function film(t: number)
		if ctx.Lifts and t >= times.OpenAt then
			return
		end
		local near = camCfg.Back - camCfg.Push * smooth((t - times.KnockAt[1]) / (times.OpenAt - times.KnockAt[1]))
		if t >= times.OpenAt then
			near += camCfg.Push * smooth((t - times.OpenAt) / 0.35)
		end
		local eye = base + right * camCfg.Side + toward * near + Vector3.yAxis * camCfg.Up
		local goal = CFrame.lookAt(eye, base + Vector3.new(0, camCfg.Look, 0))
		local blend = smooth(t / camCfg.Seconds)
		local burst = if t >= times.OpenAt then (openCfg.Fov - 1) * math.max(1 - (t - times.OpenAt) / 0.5, 0) else 0
		camera.CFrame = camFrom:Lerp(goal, blend) * CameraShake.offset()
		camera.FieldOfView = fovFrom + (camCfg.Fov * (1 + burst) - fovFrom) * blend
		camera.Focus = CFrame.new(base)
	end

	------------------------------------------------------------------------------------------------
	-- Lumière et lots

	local made: { Instance } = {}
	local lit = false
	local function light()
		lit = true
		local holder: Instance? = chest:FindFirstChild("Body")
		if ctx.Bursts then
			-- Le papier vole : il ne reste que la lumière
			gone = true
			chest.Parent = nil
			local spot = Instance.new("Part")
			spot.Size = Vector3.one
			spot.Position = base + Vector3.new(0, Config.Egg.Mouth, 0)
			spot.Transparency = 1
			spot.Anchored = true
			spot.CanCollide = false
			spot.CanQuery = false
			spot.CanTouch = false
			spot.Parent = Workspace
			table.insert(made, spot)
			holder = spot
		end
		if not holder or not holder:IsA("BasePart") then
			return
		end
		local lamp = Instance.new("PointLight")
		lamp.Name = "OpenLight"
		lamp.Color = color
		lamp.Brightness = openCfg.Light.Brightness
		lamp.Range = openCfg.Light.Range
		lamp.Parent = holder
		table.insert(made, lamp)
		table.insert(made, Stage.rays(holder, 1.5, openCfg.Rays.Size, color, openCfg.Rays))
	end

	local layer = UIKit.frame(ctx.Gui, "ChestRewards", UDim2.fromScale(1, 1))
	layer.ZIndex = 2
	table.insert(made, layer)

	local function flash()
		local cover = UIKit.cover(layer, "Flash", Theme.Colors.WarmWhite)
		cover.BackgroundTransparency = openCfg.Flash.Transparency
		UIKit.tween(cover, openCfg.Flash.Seconds, { BackgroundTransparency = 1 }).Completed:Once(function()
			cover:Destroy()
		end)
	end

	local cards: { { Root: Frame, Scale: UIScale } } = {}
	-- `instant` : déjà à sa place (PASSER)
	local function card(index: number, instant: boolean)
		if cards[index] then
			return
		end
		local lot = rewards[index]
		local screen = UIKit.screenScale()
		local holder = UIKit.frame(layer, "Lot", UDim2.fromOffset(cardCfg.Width, cardCfg.Height))
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		local scale = Instance.new("UIScale")
		scale.Parent = holder
		local halo = Instance.new("ImageLabel")
		halo.Name = "Burst"
		halo.BackgroundTransparency = 1
		halo.Image = Theme.Images.CardBurst
		halo.ImageTransparency = 0.35
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.fromScale(0.5, 0.4)
		halo.Size = UDim2.fromOffset(cardCfg.Width * 1.7, cardCfg.Width * 1.7)
		halo.Parent = holder
		TweenService:Create(halo, TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {
			Rotation = 360,
		}):Play()
		local plate = UIKit.Plate(holder, "Plate", cardCfg.Width, cardCfg.Height - 70, lot.Color)
		plate.Position = UDim2.fromOffset(0, 70)
		local icon = Icons.build(lot.Icon, cardCfg.Icon)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.fromScale(0.5, 0)
		icon.ZIndex = 3
		icon.Parent = holder
		local text = UIKit.chunkyLabel({
			Name = "Amount",
			Text = lot.Text,
			TextSize = UIKit.fitText(lot.Text, cardCfg.Text, 24, cardCfg.Width - 24),
			Size = UDim2.new(1, 0, 0, 56),
			Parent = holder,
		})
		text.AnchorPoint = Vector2.new(0, 1)
		text.Position = UDim2.new(0, 0, 1, -8)
		text.ZIndex = 4

		local slot = (index - (#rewards + 1) / 2) * (cardCfg.Width + cardCfg.Gap) * screen
		local goal = UDim2.new(0.5, slot, cardCfg.Y, 0)
		cards[index] = { Root = holder, Scale = scale }
		if instant then
			holder.Position = goal
			scale.Scale = screen
			return
		end
		-- Elle jaillit de la bouche du coffre
		local at = camera:WorldToViewportPoint(scene.Mouth)
		holder.Position = UDim2.fromOffset(at.X, at.Y)
		holder.Rotation = if index % 2 == 0 then 25 else -25
		scale.Scale = screen * 0.15
		UIKit.tween(holder, cardCfg.FlySeconds, { Position = goal, Rotation = 0 }, Enum.EasingStyle.Back)
		UIKit.tween(scale, cardCfg.FlySeconds, { Scale = screen }, Enum.EasingStyle.Back)
	end
	local function clearCards()
		for _, entry in cards do
			UIKit.tween(
				entry.Scale,
				cardCfg.LeaveSeconds,
				{ Scale = 0 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
		end
	end

	------------------------------------------------------------------------------------------------
	-- Étapes

	local steps = scene.Steps
	table.insert(steps, {
		t = 0,
		run = function()
			camFrom, fovFrom = camera.CFrame, camera.FieldOfView
		end,
		duration = times.Seconds,
		update = function(_alpha: number, t: number)
			pose(t)
			film(t)
		end,
	})
	local landAt = times.LandAt
	if landAt then
		pose(0)
		table.insert(steps, {
			t = fallCfg.At,
			run = function()
				SoundController:Play("chest_fall", nil, nil, fallCfg.Seconds)
			end,
		})
		table.insert(steps, {
			t = landAt,
			run = function()
				local dust = fallCfg.Dust
				Fx.burst(base + Vector3.new(0, 0.3, 0), Color3.fromHex(dust.Color), dust.Count, dust.Size)
				CameraShake.shake(fallCfg.Shake.Amplitude, fallCfg.Shake.Seconds)
				SoundController:Play("chest_land")
			end,
		})
	end
	for index, at in times.KnockAt do
		table.insert(steps, {
			t = at,
			run = function()
				CameraShake.shake(knockCfg.Shake * index, 0.2)
				Fx.burst(scene.Mouth, color, 3 + index * 2, 0.22)
				SoundController:Play("chest_knock", nil, knockCfg.Pitch[index])
			end,
		})
	end
	table.insert(steps, {
		t = times.TrembleAt,
		run = function()
			SoundController:Play("egg_tense", nil, 1.15, Config.Tremble.Seconds)
		end,
	})
	table.insert(steps, {
		t = times.HushAt,
		run = function()
			SoundController:Hush(0.08)
		end,
	})
	table.insert(steps, {
		t = times.OpenAt,
		run = function()
			light()
			flash()
			CameraShake.shake(openCfg.Shake.Amplitude, openCfg.Shake.Seconds)
			SoundController:Play(if ctx.Bursts then "gift_open" else "chest_open")
			if ctx.OnOpen then
				ctx.OnOpen()
			end
		end,
	})
	local coins = openCfg.Coins
	for burst = 1, coins.Times do
		table.insert(steps, {
			t = times.OpenAt + (burst - 1) * coins.Every,
			run = function()
				local colors = if ctx.Bursts then Config.Paper[chest.Name] or coins.Colors else coins.Colors
				local hex = colors[(burst - 1) % #colors + 1]
				Fx.burst(scene.Mouth, Color3.fromHex(hex), coins.Count, coins.Size)
			end,
		})
	end
	for index, at in times.CardAt do
		table.insert(steps, {
			t = at,
			run = function()
				card(index, false)
				SoundController:Play("chest_reward", nil, 1 + (index - 1) * 0.12)
			end,
		})
	end
	if ctx.Egg then
		table.insert(steps, {
			t = times.Seconds - cardCfg.LeaveSeconds,
			run = function()
				clearCards()
				SoundController:Play("chest_egg")
			end,
		})
	end

	function scene:Finish()
		pose(times.Seconds)
		film(times.Seconds)
		if not lit then
			light()
		end
		if ctx.Egg then
			layer:ClearAllChildren()
		else
			for index in rewards do
				card(index, true)
			end
		end
	end

	function scene:Destroy()
		for _, item in made do
			item:Destroy()
		end
		table.clear(made)
		if lid then
			pose(times.Seconds)
		end
	end

	return scene
end

return ChestScene
