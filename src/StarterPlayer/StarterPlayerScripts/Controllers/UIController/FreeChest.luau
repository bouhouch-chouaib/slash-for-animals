--!strict
-- Coffre gratuit (doc 04 §4.13) : à gauche le coffre et ce qu'il contient, à droite les deux étapes (aimer le jeu,
-- inviter un ami), en bas le grand bouton qui l'ouvre. Roblox ne dit à aucun jeu qui l'a aimé ni si une invitation est
-- partie : le joueur dit lui-même « c'est fait », et le menu ne prétend jamais l'avoir vérifié. Mesures : Theme.FreeChest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local Animals = require(ReplicatedStorage.Config.Animals)
local ChestConfig = require(ReplicatedStorage.Config.FreeChest)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local ChestController = require(script.Parent.Parent.ChestController)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)
local AnimalRow = require(script.Parent.AnimalRow)

local localPlayer = Players.LocalPlayer
local UI = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

local MENU = "FreeChest"
local MARGIN = 0.15 -- au-delà du délai demandé par le serveur (secondes)

local Screen = {}

type Step = { Set: (done: boolean) -> () }

local function center(object: GuiObject, x: number, y: number)
	object.AnchorPoint = Vector2.new(0.5, 0.5)
	object.Position = UDim2.fromScale(x, y)
end

-- L'argent du coffre, au moins : même calcul que le serveur, d'après les animaux du joueur
local function cashInside(): number
	local range = tonumber(DataController:Get("Range")) or 0
	local zone = Zones.List[LaneMath.unlockedIndex(range, Zones.List, Zones.lastPlayableIndex())]
	local income = PlotMath.totalIncome(DataController:Get("Animals") or {}, Animals, Rolls)
	return QuestMath.cash(ChestConfig.Reward, income, zone.BaseIncome)
end

-- Fenêtre d'invitation de Roblox. Vrai si elle s'est ouverte, puis refermée
local function invite(): boolean
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(localPlayer)
	end)
	if not ok or not can then
		return false
	end
	local closed = false
	local connection = SocialService.GameInvitePromptClosed:Connect(function(player: Player)
		closed = closed or player == localPlayer
	end)
	local shown = pcall(function()
		SocialService:PromptGameInvite(localPlayer)
	end)
	while shown and not closed do
		task.wait(0.1)
	end
	connection:Disconnect()
	return shown
end

function Screen.build(ui: any): { Panel: UIKit.Panel }
	local phone = UIKit.isPhone()
	local look = if phone then Theme.FreeChest.Phone else Theme.FreeChest.Full
	local panel = UIKit.Panel({
		Name = MENU,
		Title = Strings.get("FreeChest.Title"),
		Icon = "ChestFree",
		Header = Theme.Headers.FreeChest,
		Size = look.Size,
		PhoneSize = look.Size,
	})
	local body = panel.Body
	local width = panel.Size.X - 32
	local height = panel.Size.Y - Theme.Panel.Header - Theme.Outline - 32
	local top = height - (look.Open.Height + Theme.Button.Lip + look.Gap)

	------------------------------------------------------------------------------------------------
	-- Le coffre et ce qu'il contient

	local rewardCfg = look.Reward
	local left = UIKit.Plate(body, "Chest", look.Left, top, Theme.Headers.FreeChest)
	left.ClipsDescendants = true
	local stage = (top - (rewardCfg.Height * 2 + 34)) / 2 / top
	local burst = Instance.new("ImageLabel")
	burst.Name = "Burst"
	burst.BackgroundTransparency = 1
	burst.Image = Theme.Images.CardBurst
	burst.ImageTransparency = 0.3
	burst.Size = UDim2.fromOffset(look.Left * 1.25, look.Left * 1.25)
	center(burst, 0.5, stage)
	burst.Parent = left
	TweenService:Create(burst, TweenInfo.new(16, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {
		Rotation = 360,
	}):Play()
	local chest = Icons.build("ChestFree", look.Chest)
	center(chest, 0.5, stage)
	chest.Rotation = -4
	chest.ZIndex = 3
	chest.Parent = left
	TweenService
		:Create(
			chest,
			TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Rotation = 4 }
		)
		:Play()

	local rewardRoom = look.Left - 28 - rewardCfg.Icon - 34
	local function reward(index: number, icon: string, text: string, color: string): TextLabel
		local card = UIKit.Well(left, `Reward{index}`, look.Left - 28, rewardCfg.Height)
		card.AnchorPoint = Vector2.new(0, 1)
		card.Position = UDim2.new(0, 14, 1, -14 - (2 - index) * (rewardCfg.Height + 10))
		card.ZIndex = 4
		local image = Icons.build(icon, rewardCfg.Icon)
		image.AnchorPoint = Vector2.new(0, 0.5)
		image.Position = UDim2.new(0, 10, 0.5, 0)
		image.ZIndex = 2
		image.Parent = card
		local label = UIKit.chunkyLabel({
			Name = "Text",
			Text = text,
			TextSize = UIKit.fitText(text, rewardCfg.Text, 18, rewardRoom),
			Color = color,
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.new(0, rewardRoom, 1, 0),
			Parent = card,
		})
		label.Position = UDim2.fromOffset(rewardCfg.Icon + 22, 0)
		return label
	end
	reward(1, "Egg", Strings.get("FreeChest.Egg"), Theme.Colors.WarmWhite)
	local cash = reward(2, "Cash", "", Theme.Colors.Cash)

	------------------------------------------------------------------------------------------------
	-- Les deux étapes

	local rightWidth = width - look.Left - look.Gap
	local right = UIKit.frame(body, "Steps", UDim2.fromOffset(rightWidth, top))
	right.Position = UDim2.fromOffset(look.Left + look.Gap, 0)
	local pill = UIKit.SectionPill(Strings.get("FreeChest.Steps"))
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.fromScale(0.5, 0)
	pill.Parent = right
	local head = Theme.Panel.Section + 14
	local steps: { [string]: Step } = {}

	local function stepCard(index: number, step: ChestConfig.Step): Step
		local cfg = look.Step
		local green = step.Color == "Buy"
		local cardHeight = (top - head - look.Gap - 3) / 2
		local root, card = AnimalRow.card(step.Id, cardHeight)
		root.Size = UDim2.new(1, -6, 0, cardHeight)
		root.Position = UDim2.fromOffset(3, head + (index - 1) * (cardHeight + look.Gap))
		root.Parent = right
		local inner = cardHeight - Theme.AnimalRow.Edge * 2
		local plateSize = cfg.Icon + 16
		-- L'icône, à plat, sur une plaque claire : elle se détache quelle que soit sa couleur
		local plate = UIKit.Plate(card, "Plate", plateSize, plateSize, Theme.Headers.Animals, 18)
		plate.AnchorPoint = Vector2.new(0, 0.5)
		plate.Position = UDim2.new(0, 16, 0.5, 0)
		local icon = Icons.build(step.Icon, cfg.Icon)
		center(icon, 0.5, 0.5)
		icon.ZIndex = 3
		icon.Parent = plate

		local x = plateSize + 34
		local room = rightWidth - 6 - Theme.AnimalRow.Edge * 2 - x - cfg.Button - 34
		local titleText = Strings.get(`FreeChest.{step.Id}.Title`)
		local title = UIKit.chunkyLabel({
			Name = "Title",
			Text = titleText,
			TextSize = UIKit.fitText(titleText, cfg.Title, 20, room),
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.fromOffset(room, cfg.Title + 8),
			Parent = card,
		})
		title.Position = UDim2.fromOffset(x, inner / 2 - cfg.Title - 10)
		local detail = UIKit.label({
			Name = "Detail",
			Text = Strings.get(`FreeChest.{step.Id}.Text`),
			TextSize = cfg.Text,
			Font = Theme.Fonts.Button,
			Stroke = 2,
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.fromOffset(room, cfg.Text * 2.4),
			Parent = card,
		})
		detail.TextWrapped = true
		detail.TextYAlignment = Enum.TextYAlignment.Top
		detail.Position = UDim2.fromOffset(x, inner / 2 + 4)

		local label = Strings.get(`FreeChest.{step.Id}.Button`)
		local button = UIKit.Button(if green then "buy" else "equipped", label, cfg.Button, 62)
		button.Root.Name = "Go"
		button.Root.AnchorPoint = Vector2.new(1, 0.5)
		button.Root.Position = UDim2.new(1, -16, 0.5, 0)
		button.Root.Parent = card
		local size = button.Label.TextSize
		button.Label.TextSize = UIKit.fitText(label, size, 18, cfg.Button - 22)
		local check = UIKit.frame(card, "Check", UDim2.fromOffset(74, 74), Theme.Buttons.buy.Fill)
		check.AnchorPoint = Vector2.new(0.5, 0.5)
		check.Position = UDim2.new(1, -16 - cfg.Button / 2, 0.5, 0)
		UIKit.corner(check, 999)
		UIKit.stroke(check, 4, nil, true)
		local mark = Icons.build("Check", 52)
		center(mark, 0.5, 0.5)
		mark.Parent = check
		local checkScale = Instance.new("UIScale")
		checkScale.Parent = check

		local confirming, busy, wasDone = false, false, false
		local startedAt = 0

		local function ask(phase: string): boolean
			local result = Actions.invoke("FreeChestStep", step.Id, phase)
			if not result.ok then
				Actions.refuse(result.reason, button.Root)
			end
			return result.ok
		end
		local function begin(): boolean
			startedAt = os.clock()
			return ask("start")
		end
		-- Le serveur valide l'étape, une fois passé son petit délai
		local function finish()
			local rest = startedAt + step.MinSeconds + MARGIN - os.clock()
			if rest > 0 then
				task.wait(rest)
			end
			ask("done")
		end

		button.Face.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			if step.Id == "Invite" then
				if begin() then
					if not invite() then
						UIKit.Toast(Strings.get("FreeChest.Invite.Unavailable"), "info", { Icon = step.Icon })
					end
					finish()
				end
			elseif confirming then
				finish()
			elseif begin() then
				-- Aimer se fait sur la page du jeu : on dit où, puis le joueur confirme
				confirming = true
				detail.Text = Strings.get(`FreeChest.{step.Id}.How`)
				detail.TextColor3 = UIKit.hex(Theme.Colors.Energy)
				local confirm = Strings.get(`FreeChest.{step.Id}.Done`)
				button:SetText(confirm)
				button.Label.TextSize = UIKit.fitText(confirm, size, 18, cfg.Button - 22)
				button:SetVariant("primary")
			end
			busy = false
		end)

		local shown = {} :: Step
		function shown.Set(done: boolean)
			button.Root.Visible = not done
			check.Visible = done
			if done then
				if not wasDone and panel.IsOpen then
					checkScale.Scale = 0
					UIKit.tween(checkScale, Theme.Motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
					UIKit.playSound("purchase_success")
				end
				detail.Text = Strings.get(`FreeChest.{step.Id}.Text`)
				detail.TextColor3 = UIKit.hex(Theme.Colors.WarmWhite)
			end
			wasDone = done
		end
		return shown
	end
	for index, step in ChestConfig.Steps do
		steps[step.Id] = stepCard(index, step)
	end

	------------------------------------------------------------------------------------------------
	-- Le grand bouton

	local open = UIKit.Button("idle", "", width, look.Open.Height)
	open.Root.Name = "Open"
	open.Root.AnchorPoint = Vector2.new(0, 1)
	open.Root.Position = UDim2.fromScale(0, 1)
	open.Root.Parent = body
	open.Label.TextSize = look.Open.TextSize
	local waiting = 0

	local function refresh()
		local state = DataController:Get("FreeChest")
		if type(state) ~= "table" then
			return
		end
		local before = waiting
		waiting = 0
		for _, step in ChestConfig.Steps do
			local done = state.Steps[step.Id] == true
			steps[step.Id].Set(done)
			if not done then
				waiting += 1
			end
		end
		open:SetText(
			if waiting == 0
				then Strings.get("FreeChest.Open")
				elseif waiting == 1 then Strings.get("FreeChest.Locked.One")
				else Strings.get("FreeChest.Locked", { n = waiting })
		)
		open:SetVariant(if waiting == 0 then "buy" else "idle")
		if waiting == 0 and before > 0 then
			UIKit.pulse(open.Scale, 1.06)
		end
		local inside = Strings.get("FreeChest.Cash", { price = Format.money(cashInside()) })
		cash.Text = inside
		cash.TextSize = UIKit.fitText(inside, rewardCfg.Text, 18, rewardRoom)
	end

	local opening = false
	open.Face.Activated:Connect(function()
		if opening then
			return
		end
		if waiting > 0 then
			Actions.refuse("StepsLeft", open.Root)
			return
		end
		opening = true
		local result = Actions.invoke("OpenFreeChest")
		if result.ok then
			ui:Close(MENU)
			ChestController:Play({ Gift = result.reward })
		else
			Actions.refuse(result.reason, open.Root)
		end
		opening = false
	end)

	panel.OnOpen = refresh
	DataController.Changed:Connect(function(key: string)
		if key == "FreeChest" and panel.IsOpen then
			refresh()
		end
	end)

	return { Panel = panel }
end

return Screen
