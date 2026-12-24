--!strict
-- Panneau de rappel du lobby (doc 13 §4, Config/Reminder) : temps avant le prochain rendez-vous de la saison, et la
-- touche qui ouvre la fenêtre de rappel de Roblox. Posé chez le joueur, seulement si un event à venir est publié sur la
-- page du jeu : la place n'est pas modifiée. Dans Studio, sans event publié, un faux event sert aux essais.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.Reminder)
local Season = require(ReplicatedStorage.Config.Season)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local SeasonMath = require(ReplicatedStorage.Shared.SeasonMath)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Strings = require(ReplicatedStorage.Shared.Strings)
local ChestController = require(script.Parent.ChestController)
local DataController = require(script.Parent.DataController)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)
local RewardValue = require(script.Parent.UIController.RewardValue)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

type Sign = {
	Folder: Folder,
	Prompt: ProximityPrompt,
	Update: (coming: SeasonMath.Coming, left: number, claimed: boolean) -> (),
}

local DEMO = "demo" -- faux event de Studio
local SIDES = { "Top", "Bottom", "Front", "Back", "Left", "Right" }

local ReminderController = {}

local sign: Sign? = nil
local eventId: string? = nil -- le prochain event Roblox pas encore commencé
local busy = false

local function box(parent: Instance, size: Vector3, at: CFrame, color: string): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = at
	part.Color = UIKit.hex(color)
	part.Material = Enum.Material.Plastic
	for _, side in SIDES do
		(part :: any)[`{side}Surface`] = Enum.SurfaceType.Studs
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = parent
	return part
end

-- « 5:04:09 », ou « 1 j 05 h » au-delà d'un jour
local function clockText(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	local hours = left // 3600
	if hours >= 24 then
		return Strings.get("Reminder.Days", { d = hours // 24, h = string.format("%02d", hours % 24) })
	end
	return string.format("%d:%02d:%02d", hours, left // 60 % 60, left % 60)
end

local function poster(panel: BasePart): (coming: SeasonMath.Coming, left: number, claimed: boolean) -> ()
	local look = Theme.Reminder
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Poster"
	gui.Face = Enum.NormalId.Front
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = look.PixelsPerStud
	gui.LightInfluence = 0
	gui.MaxDistance = look.MaxDistance
	gui.Parent = panel
	local width, height = panel.Size.X * look.PixelsPerStud, panel.Size.Y * look.PixelsPerStud
	local room = width - look.Pad * 2
	local back = UIKit.Plate(gui, "Content", width, height, look.Back)

	local title = UIKit.chunkyLabel({
		Name = "Title",
		Text = "",
		TextSize = look.Title,
		Size = UDim2.fromOffset(room, look.Title * 1.2),
		Parent = back,
	})
	title.Position = UDim2.fromOffset(look.Pad, look.Pad * 0.6)
	title.ZIndex = 3

	local clock = UIKit.Well(back, "Clock", room, look.Clock.Height, true)
	clock.Position = UDim2.fromOffset(look.Pad, look.Clock.Y)
	clock.BackgroundTransparency = 0
	clock.ZIndex = 3
	local icon = Icons.build("WeatherSleigh", look.Clock.Icon)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(0, look.Clock.Icon * 0.5, 0.5, 0)
	icon.ZIndex = 4
	icon.Parent = clock
	local textX = look.Clock.Icon
	local when = UIKit.chunkyLabel({
		Name = "When",
		Text = Strings.get("Weather.In"),
		TextSize = look.Clock.When,
		Size = UDim2.new(1, -textX - look.Pad, 0, look.Clock.When * 1.2),
		Parent = clock,
	})
	when.Position = UDim2.fromOffset(textX, 10)
	when.ZIndex = 4
	local digits = UIKit.chunkyLabel({
		Name = "Time",
		Text = "",
		TextSize = look.Clock.Time,
		Color = Theme.Colors.Cash,
		Size = UDim2.new(1, -textX - look.Pad, 0, look.Clock.Time * 1.1),
		Parent = clock,
	})
	digits.Position = UDim2.fromOffset(textX, 14 + look.Clock.When * 1.1)
	digits.ZIndex = 4

	-- En bas : ce que le rappel rapporte, puis « rappel activé »
	local function strip(name: string, color: string, image: string): (Frame, TextLabel)
		local plate = UIKit.Plate(back, name, room, look.Strip.Height, color)
		plate.AnchorPoint = Vector2.new(0, 1)
		plate.Position = UDim2.new(0, look.Pad, 1, -look.Pad)
		plate.ZIndex = 3
		local mark = Icons.build(image, look.Strip.Icon)
		mark.AnchorPoint = Vector2.new(0, 0.5)
		mark.Position = UDim2.new(0, 14, 0.5, 0)
		mark.ZIndex = 4
		mark.Parent = plate
		local label = UIKit.chunkyLabel({
			Name = "Text",
			Text = "",
			TextSize = look.Strip.Text,
			Size = UDim2.new(1, -look.Strip.Icon - 40, 1, 0),
			Parent = plate,
		})
		label.Position = UDim2.fromOffset(look.Strip.Icon + 24, 0)
		label.ZIndex = 4
		return plate, label
	end
	local textRoom = room - look.Strip.Icon - 44
	local reward, rewardText = strip("Reward", Theme.Buttons.primary.Fill, "Cash")
	local done, doneText = strip("Done", Theme.Buttons.buy.Fill, "Check")
	local doneLine = Strings.get("Reminder.On")
	doneText.Text = doneLine
	doneText.TextSize = UIKit.fitText(doneLine, look.Strip.Text, 18, textRoom)

	local shownKey, shownLine = "", ""
	return function(coming: SeasonMath.Coming, left: number, claimed: boolean)
		if coming.Key ~= shownKey then
			shownKey = coming.Key
			local text = Strings.get(`Reminder.Title.{coming.Key}`)
			title.Text = text
			title.TextSize = UIKit.fitText(text, look.Title, 24, room)
		end
		digits.Text = clockText(left)
		reward.Visible = not claimed
		done.Visible = claimed
		local line = Strings.get("Reminder.Reward", { price = Format.money(RewardValue.cash(Config.Reward)) })
		if line ~= shownLine then
			shownLine = line
			rewardText.Text = line
			rewardText.TextSize = UIKit.fitText(line, look.Strip.Text, 18, textRoom)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Les events de Roblox

-- Début d'un event de Roblox, en secondes
local function startOf(event: any): number
	local at = event.StartTime
	return DateTime.fromUniversalTime(at.Year, at.Month, at.Day, at.Hour, at.Minute, at.Second).UnixTimestamp
end

-- Le prochain event publié et pas encore commencé : le plus proche, car Roblox ne les donne pas dans l'ordre. Lecture
-- ratée : on garde celui déjà connu
local function findEvent(): string?
	local ok, list = pcall(function()
		return (SocialService :: any):GetUpcomingExperienceEventsAsync()
	end)
	if ok and type(list) == "table" then
		local found: string?, soonest = nil, math.huge
		for _, event in list do
			local at = startOf(event)
			if not event.HasStarted and not event.HasEnded and at < soonest then
				found, soonest = event.Id, at
			end
		end
		if found then
			return found
		end
	end
	if RunService:IsStudio() then
		return DEMO
	end
	return if ok then nil else eventId
end

-- Ouvre la fenêtre de Roblox si le rappel n'est pas déjà activé. Vrai s'il l'est au bout du compte
local function remind(id: string): boolean
	if id == DEMO then
		return true
	end
	local going = (Enum :: any).RsvpStatus.Going
	local ok, status = pcall(function()
		return (SocialService :: any):GetEventRsvpStatusAsync(id)
	end)
	if ok and status == going then
		return true
	end
	ok, status = pcall(function()
		return (SocialService :: any):PromptRsvpToEventAsync(id)
	end)
	if not ok then
		Actions.refuse("Failed")
	end
	return ok and status == going
end

local function press()
	local id = eventId
	if busy or not id then
		return
	end
	busy = true
	if remind(id) then
		local result = Actions.invoke("ClaimReminder")
		if result.ok then
			UIKit.playSound("purchase_success")
			UIKit.Toast(Strings.get("Reminder.Thanks"), "success", {
				Icon = "Cash",
				Detail = `+{Format.money(result.cash or 0)}`,
			})
		else
			Actions.refuse(result.reason)
		end
	end
	busy = false
end

----------------------------------------------------------------------------------------------------
-- Le panneau

local function build(): Sign
	local cfg = Config.Board
	local colors = cfg.Colors
	local folder = Instance.new("Folder")
	folder.Name = "Reminder"
	local at = Vector3.new(Config.X, World.Hub.FloorY, Config.Z)
	local base = CFrame.lookAt(at, at + Vector3.zAxis) * CFrame.Angles(0, math.rad(Config.Yaw), 0)
	local middle = cfg.Bottom + cfg.Height / 2
	local top = cfg.Bottom + cfg.Height + cfg.Frame

	local wall = box(
		folder,
		Vector3.new(cfg.Width + cfg.Frame * 2, cfg.Height + cfg.Frame * 2, 0.6),
		base * CFrame.new(0, middle, 0.2),
		colors.Frame
	)
	wall.CanCollide = true
	wall.CanQuery = true -- la caméra du joueur passe devant au lieu de rester derrière
	local panel = box(folder, Vector3.new(cfg.Width, cfg.Height, 0.3), base * CFrame.new(0, middle, -0.2), colors.Frame)
	for side = -1, 1, 2 do
		local x = side * (cfg.Width / 2 + cfg.Frame + cfg.Post.Width / 2)
		local step = (top + 0.6) / cfg.Post.Blocks
		for index = 1, cfg.Post.Blocks do
			box(
				folder,
				Vector3.new(cfg.Post.Width, step, cfg.Post.Width),
				base * CFrame.new(x, (index - 0.5) * step, 0.1),
				if index % 2 == 1 then colors.Red else colors.White
			)
		end
		box(folder, Vector3.new(1.8, 0.5, 1.8), base * CFrame.new(x, top + 0.85, 0.1), colors.Gold)
		box(folder, Vector3.new(1.5, 0.6, 1.5), base * CFrame.new(x, top + 1.4, 0.1), colors.Snow)
		box(folder, Vector3.new(2.6, 0.6, 2.6), base * CFrame.new(x, 0.3, 0.1), colors.Snow)
	end
	for _, heap in cfg.Snow do
		box(
			folder,
			Vector3.new(heap[2], heap[3], 1.4),
			base * CFrame.new(heap[1], top + heap[3] / 2, 0.1 + 0.02 * heap[3]),
			colors.Snow
		)
	end
	for _, gift in cfg.Gifts do
		local model = SeasonModels.build(Sleigh.Folder, gift.Name, gift.Size)
		if model then
			model:PivotTo(base * CFrame.new(gift.X, 0, gift.Z))
			model.Parent = folder
		end
	end
	local solid = box(folder, Vector3.new(cfg.Width + 3.8, top, 1.4), base * CFrame.new(0, top / 2, 0.1), colors.Frame)
	solid.Transparency = 1
	solid.CastShadow = false
	solid.CanCollide = true

	local spot = box(folder, Vector3.one, base * CFrame.new(0, 3, -2.5), colors.Frame)
	spot.Transparency = 1
	spot.CastShadow = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ReminderPrompt"
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	prompt.ActionText = Strings.get("Prompt.Remind")
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Triggered:Connect(press)
	prompt.Parent = spot

	local update = poster(panel)
	return { Folder = folder, Prompt = prompt, Update = update }
end

-- Caché tant qu'une scène tient la caméra : celle de la jauge et du lancer se place juste derrière la bande
local function place()
	local camera = Workspace.CurrentCamera
	if sign and camera then
		local scene = camera.CameraType == Enum.CameraType.Scriptable
		sign.Folder.Parent = if scene then nil else Workspace
	end
end

local function refresh(coming: SeasonMath.Coming?, now: number)
	local claims = DataController:Get("Reminders")
	if not coming or not eventId or type(claims) ~= "table" then
		if sign then
			sign.Folder:Destroy()
			sign = nil
		end
		return
	end
	local item = sign or build()
	sign = item
	local claimed = claims[coming.Key] == true
	place()
	item.Update(coming, coming.At - now, claimed)
	item.Prompt.Enabled = not claimed
		and not busy
		and not DataController:InTutorial()
		and not ChestController:IsPlaying()
		and not UIController:IsBusy()
end

function ReminderController:Start()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("CameraType"):Connect(place)
	end
	local lastKey, lastPoll = "", -math.huge
	while true do
		local now = Workspace:GetServerTimeNow()
		local coming = SeasonMath.next(now, Season.List)
		if not coming then
			refresh(nil, now)
			return -- plus aucun rendez-vous : le panneau ne revient pas
		end
		-- Un rendez-vous vient de commencer : l'event suivant n'est plus le même
		if coming.Key ~= lastKey then
			lastKey, lastPoll, eventId = coming.Key, -math.huge, nil
		end
		-- Relu régulièrement : l'event Roblox peut commencer, changer d'heure ou être retiré avant le nôtre
		if os.clock() - lastPoll >= Config.Poll then
			lastPoll = os.clock()
			eventId = findEvent()
		end
		refresh(coming, now)
		task.wait(0.5)
	end
end

return ReminderController
