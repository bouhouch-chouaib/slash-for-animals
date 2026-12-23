--!strict
-- Bas de l'écran pendant qu'on tient un animal (doc 04 §3) : son nom et son revenu, quoi faire, et les boutons.
-- Place libre : POSER (au doigt ou à la manette) et RANGER. Base pleine : ÉQUIPER LES MEILLEURS, MES ANIMAUX, RANGER.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Products = require(ReplicatedStorage.Config.Products)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local OfferMath = require(ReplicatedStorage.Shared.OfferMath)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local PurchaseController = require(script.Parent.Parent.PurchaseController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))

local WIDTH = 900
local BUTTON_HEIGHT = 58
local GAP = 12
local OFFER_WIDTH = 480
local PHONE_FACTOR = 1.15
local TITLE_SIZE = 34 -- nom de l'animal ; moins s'il est long

export type State = {
	Near: boolean, -- assez près de sa base pour poser
	Mouse: boolean,
	Full: boolean,
	Placed: number,
	Slots: number,
	Hidden: boolean, -- un menu est ouvert
}
export type Handlers = {
	OnPlace: () -> (),
	OnStow: () -> (),
	OnBest: () -> (),
	OnManage: () -> (),
}
export type Hud = {
	Show: (self: Hud, entry: any, state: State) -> (),
	Hide: (self: Hud) -> (),
	Shake: (self: Hud) -> (),
}

local PlaceHud = {}

function PlaceHud.new(handlers: Handlers): Hud
	local colors = Theme.Colors
	local gui = UIKit.screen("Placing", 12)
	gui.Enabled = false

	local group = UIKit.frame(gui, "Group", UDim2.fromOffset(WIDTH, 0))
	group.AutomaticSize = Enum.AutomaticSize.Y
	group.AnchorPoint = Vector2.new(0.5, 1)
	group.Position = UDim2.fromScale(0.5, 1 - Theme.Hud.Edge / Theme.Design.Height)
	UIKit.autoScale(group, PHONE_FACTOR)
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = group

	local function line(name: string, size: number, order: number, color: string?): TextLabel
		local label = UIKit.chunkyLabel({
			Name = name,
			Text = "",
			TextSize = size,
			Color = color,
			Size = UDim2.new(1, 0, 0, size + 8),
			Parent = group,
		})
		label.LayoutOrder = order
		return label
	end
	local title = line("Title", TITLE_SIZE, 1)
	local income = line("Income", 26, 2, colors.Cash)
	local hint = line("Hint", 24, 3)

	local rowFrame = UIKit.frame(group, "Buttons", UDim2.new(1, 0, 0, BUTTON_HEIGHT + 14))
	rowFrame.LayoutOrder = 4
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	rowLayout.Padding = UDim.new(0, GAP)
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Parent = rowFrame

	local function button(name: string, variant: string, key: string, width: number, order: number, action: () -> ())
		local made = UIKit.Button(variant, Strings.get(key), width, BUTTON_HEIGHT)
		made.Root.Name = name
		made.Root.LayoutOrder = order
		made.Root.Parent = rowFrame
		made.Face.Activated:Connect(action)
		return made
	end
	local put = button("Put", "buy", "Place.Put", 210, 1, handlers.OnPlace)
	local best = button("Best", "buy", "Animals.EquipBest", 380, 2, handlers.OnBest)
	local manage = button("Manage", "equipped", "Place.Manage", 230, 3, handlers.OnManage)
	local stow = button("Stow", "equip", "Place.Stow", 190, 4, handlers.OnStow)

	-- Devant sa base, une belle prise propose son jumeau, ou la mutation suivante (Config/Products.Moments) : une
	-- offre à la fois, au-dessus du nom. Le jumeau ne se propose qu'une fois par animal.
	local offerRow = UIKit.frame(group, "Offer", UDim2.new(1, 0, 0, BUTTON_HEIGHT + 22))
	offerRow.LayoutOrder = 0
	local offers: { [string]: UIKit.Button } = {}
	local shownUid: string? = nil
	for id, key in { Twin = "Offer.Twin", MutationUp = "Offer.Mutation" } do
		local made = PurchaseController:Button(id, OFFER_WIDTH, BUTTON_HEIGHT, Strings.get(key), function()
			return shownUid
		end)
		made.Root.Name = id
		made.Root.AnchorPoint = Vector2.new(0.5, 0)
		made.Root.Position = UDim2.fromScale(0.5, 0)
		made.Root.Parent = offerRow
		offers[id] = made
	end
	local twinned: { [string]: boolean } = {}
	PurchaseController.Delivered:Connect(function(id: string)
		if id == "Twin" and shownUid then
			twinned[shownUid] = true
		end
	end)

	-- L'offre pour cet animal, s'il y en a une
	local function offerFor(entry: any): string?
		local record = (DataController:Get("Animals") or {})[entry.Uid]
		local oneIn = if record then tonumber(record.OneIn) or 0 else 0
		local moments = Products.Moments
		if oneIn >= moments.Twin.OneIn and not twinned[entry.Uid] and PurchaseController:CanOffer("Twin") then
			return "Twin"
		end
		local better = OfferMath.nextMutation(entry.Mutation, Rolls.Mutations, moments.MutationUp.Last)
		if better and oneIn >= moments.MutationUp.OneIn and PurchaseController:CanOffer("MutationUp") then
			return "MutationUp"
		end
		return nil
	end

	local shownLook = ""
	local hud = {} :: Hud

	function hud:Show(entry: any, state: State)
		gui.Enabled = not state.Hidden
		local look = `{entry.Uid}:{entry.Mutation}`
		if look ~= shownLook then
			shownLook = look
			shownUid = entry.Uid
			title.Text = Strings.upper(Strings.catchName(entry.Id, entry.Mutation, entry.Size))
			title.TextSize = UIKit.fitText(title.Text, TITLE_SIZE, 20, UIKit.room(WIDTH, PHONE_FACTOR))
			local record = (DataController:Get("Animals") or {})[entry.Uid]
				or { Id = entry.Id, Mutation = entry.Mutation, Size = entry.Size } :: any
			income.Text = Format.perSecond(PlotMath.animalIncome(record, Animals, Rolls))
		end
		local key = if not state.Near
			then "Place.Far"
			elseif state.Full then "Place.Full"
			elseif state.Mouse then "Place.Click"
			else "Place.Tap"
		local text = Strings.get(key, { a = state.Placed, b = state.Slots })
		if hint.Text ~= text then
			hint.Text = text
		end
		hint.TextColor3 = UIKit.hex(if state.Near and state.Full then colors.Close else colors.WarmWhite)
		local offer = if state.Near then offerFor(entry) else nil
		offerRow.Visible = offer ~= nil
		for id, made in offers do
			made.Root.Visible = id == offer
		end
		put.Root.Visible = state.Near and not state.Full and not state.Mouse
		best.Root.Visible = state.Near and state.Full
		manage.Root.Visible = state.Near and state.Full
		stow.Root.Visible = not DataController:InTutorial() -- il faut le poser
	end

	function hud:Hide()
		gui.Enabled = false
		shownUid = nil
		shownLook = ""
	end

	function hud:Shake()
		UIKit.shake(hint)
		UIKit.pulse(best.Scale)
	end

	return hud
end

return PlaceHud
