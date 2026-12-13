--!strict
-- Après la capture (doc 07 §D, doc 02 §10) : l'animal capturé suit son joueur jusqu'au plot,
-- toast de capture, annonce des très grosses prises, emplacement libre qui pulse, retour quand le
-- serveur pose les animaux. Le serveur publie la liste des animaux portés dans l'attribut
-- « Carried » de chaque joueur (PlotService) ; chaque client dessine les suiveurs chez lui.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

type Entry = { Uid: string, Id: string, Mutation: string, Size: string }
type Follower = {
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?, -- animal fini : il marche au lieu de sautiller
	Reach: number, -- demi-longueur de l'animal
	Position: Vector3, -- ses pieds
	Facing: Vector3,
	Travel: number, -- studs parcourus (rythme des petits sauts)
	Hop: number,
}
type Herd = { Order: { string }, Followers: { [string]: Follower }, GroundY: number? }

local TOAST_ORDER = 50
local TOAST_WIDTH = 640
local TOAST_TOP = 26
local ICON_WIDTH = 120
local HOP_SETTLE = 12 -- vivacité du retour au sol quand l'animal s'arrête (1/s)
local BURST_COUNT = 8

local CatchController = {}

local carry = PlotConfig.Carry
local folder: Folder
local herds: { [Player]: Herd } = {}
local seen: { [string]: boolean }? = nil -- uid déjà connus du joueur local (nil avant la 1re lecture)
local held: { [string]: number } = {} -- uid cachés pendant leur cinématique → heure limite
local presented: { [string]: boolean } = {}
local toastGui: ScreenGui? = nil
local pulsing: BasePart? = nil
local pulseTween: Tween? = nil
local pulseBase: Color3? = nil

----------------------------------------------------------------------------------------------------
-- Suiveurs

local function parse(text: any): { Entry }
	local list: { Entry } = {}
	if type(text) ~= "string" then
		return list
	end
	for item in string.gmatch(text, "[^;]+") do
		local uid, id, mutation, size = string.match(item, "^([^:]+):([^:]+):([^:]+):([^:]+)$")
		if uid and id and mutation and size and Animals.ById[id] then
			table.insert(list, { Uid = uid, Id = id, Mutation = mutation, Size = size })
		end
	end
	-- Seuls les plus récents sont montrés
	while #list > carry.MaxShown do
		table.remove(list, 1)
	end
	return list
end

-- Pieds du joueur, et sa direction de regard à l'horizontale
local function standing(player: Player): (Vector3?, Vector3, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		return nil, Vector3.zAxis, nil
	end
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	return feet, if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis, humanoid
end

local function addFollower(player: Player, herd: Herd, entry: Entry, celebrate: boolean)
	if herd.Followers[entry.Uid] then
		return
	end
	local feet, look = standing(player)
	local at = (feet or Vector3.zero) + look:Cross(Vector3.yAxis) * carry.Gap
	local model =
		ProvisionalAnimal.build("Follower", entry.Id, entry.Mutation, entry.Size, CFrame.lookAt(at, at + look), "Base")
	local root = model.PrimaryPart
	if not root then
		model:Destroy()
		return
	end
	local reach = model:GetExtentsSize().Z / 2
	model.Parent = folder
	herd.Followers[entry.Uid] = {
		Model = model,
		Root = root,
		Rig = AnimalRig.animate(model, entry.Id, math.random()),
		Reach = reach,
		Position = at,
		Facing = look,
		Travel = 0,
		Hop = 0,
	}
	Fx.pop(model, carry.AppearSeconds, true)
	if celebrate then
		local animal = Animals.ById[entry.Id]
		local height = ProvisionalAnimal.height(entry.Id, entry.Size, "Base")
		Fx.burst(at + Vector3.new(0, height / 2, 0), Color3.fromHex(Theme.Rarity[animal.Rarity]), BURST_COUNT, 0.3)
	end
end

local function refresh(player: Player)
	local herd = herds[player]
	if not herd then
		herd = { Order = {}, Followers = {} }
		herds[player] = herd
	end
	local entries = parse(player:GetAttribute("Carried"))
	local wanted: { [string]: Entry } = {}
	herd.Order = {}
	for _, entry in entries do
		wanted[entry.Uid] = entry
		table.insert(herd.Order, entry.Uid)
	end
	for uid, follower in herd.Followers do
		if not wanted[uid] then
			follower.Model:Destroy()
			herd.Followers[uid] = nil
		end
	end

	local mine = player == localPlayer
	local known = seen
	for _, entry in entries do
		if mine and known and not known[entry.Uid] and not presented[entry.Uid] then
			-- Tout juste capturé : il apparaîtra à la fin de sa cinématique (Present)
			held[entry.Uid] = os.clock() + carry.HoldSeconds
		elseif not held[entry.Uid] then
			addFollower(player, herd, entry, false)
		end
	end
	if mine then
		local now: { [string]: boolean } = {}
		for uid in wanted do
			now[uid] = true
		end
		for uid in held do
			if not wanted[uid] then
				held[uid] = nil
			end
		end
		seen = now
	end
end

local function forget(player: Player)
	local herd = herds[player]
	if herd then
		for _, follower in herd.Followers do
			follower.Model:Destroy()
		end
		herds[player] = nil
	end
end

-- Chaque animal suit celui d'avant comme au bout d'une corde, en trottant
local function follow(dt: number)
	local camera = Workspace.CurrentCamera
	for player, herd in herds do
		if next(herd.Followers) == nil then
			continue
		end
		local feet, _, humanoid = standing(player)
		-- Pendant la cinématique du joueur local, ses suiveurs ne traînent pas dans le champ
		local hidden = feet == nil
			or (player == localPlayer and camera ~= nil and camera.CameraType == Enum.CameraType.Scriptable)
		if feet and humanoid and (humanoid.FloorMaterial ~= Enum.Material.Air or not herd.GroundY) then
			herd.GroundY = feet.Y
		end
		local lead = if feet then Vector3.new(feet.X, herd.GroundY or feet.Y, feet.Z) else Vector3.zero
		local leadReach = 0
		for _, uid in herd.Order do
			local follower = herd.Followers[uid]
			if not follower then
				continue
			end
			follower.Model.Parent = if hidden then nil else folder
			if hidden then
				continue
			end
			local gap = carry.Gap + leadReach + follower.Reach
			local away = Vector3.new(follower.Position.X - lead.X, 0, follower.Position.Z - lead.Z)
			local moved = 0
			if away.Magnitude > gap then
				local target = lead + away.Unit * gap
				moved = Vector3.new(target.X - follower.Position.X, 0, target.Z - follower.Position.Z).Magnitude
				follower.Position = target
				follower.Facing = -away.Unit
			else
				follower.Position = Vector3.new(follower.Position.X, lead.Y, follower.Position.Z)
			end
			follower.Travel += moved
			local rig = follower.Rig
			if rig then
				rig:Step(dt, moved)
			end
			local wantedHop = if moved > 0.001 and not rig
				then math.abs(math.sin(follower.Travel * carry.HopsPerStud * math.pi)) * carry.HopHeight
				else 0
			follower.Hop += (wantedHop - follower.Hop) * math.min(dt * HOP_SETTLE, 1)
			local at = follower.Position + Vector3.new(0, follower.Hop, 0)
			follower.Root.CFrame = CFrame.lookAt(at, at + follower.Facing)
			lead, leadReach = follower.Position, follower.Reach
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Emplacement libre qui pulse (celui où le serveur posera l'animal : le plus proche)

local function stopPulse()
	if pulseTween then
		pulseTween:Cancel()
		pulseTween = nil
	end
	if pulsing and pulseBase then
		pulsing.Color = pulseBase
	end
	pulsing, pulseBase = nil, nil
end

local function nearestFreeSlot(): BasePart?
	local herd = herds[localPlayer]
	if not herd or #herd.Order == 0 then
		return nil
	end
	local feet = standing(localPlayer)
	local animals = DataController:Get("Animals")
	local count = tonumber(DataController:Get("PlotSlots"))
	if not (feet and type(animals) == "table" and count) then
		return nil
	end
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		if plot:GetAttribute("OwnerUserId") == localPlayer.UserId then
			local slots = plot:FindFirstChild("Slots")
			if not slots then
				return nil
			end
			local parts: { [number]: BasePart } = {}
			local distances: { [number]: number } = {}
			for _, slot in slots:GetChildren() do
				local index = tonumber(slot:GetAttribute("SlotIndex"))
				if index and slot:IsA("BasePart") then
					parts[index] = slot
					distances[index] = (slot.Position - feet).Magnitude
				end
			end
			local best = PlotMath.nearestFreeSlot(animals, count, distances)
			return if best then parts[best] else nil
		end
	end
	return nil
end

local function updatePulse()
	local slot = nearestFreeSlot()
	if slot == pulsing then
		return
	end
	stopPulse()
	if slot then
		pulsing, pulseBase = slot, slot.Color
		local tween = TweenService:Create(
			slot,
			TweenInfo.new(carry.PulseSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Color = Color3.fromHex(carry.PulseColor) }
		)
		pulseTween = tween
		tween:Play()
	end
end

----------------------------------------------------------------------------------------------------
-- Toast de capture : trèfle, « TU AS CAPTURÉ », nom aux couleurs de la mutation, cote

local function tint(label: TextLabel, hexes: { string })
	if #hexes >= 2 then
		local keys = {}
		for i, hex in hexes do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#hexes - 1), UIKit.hex(hex)))
		end
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(keys)
		gradient.Rotation = if #hexes > 2 then 0 else 90
		gradient.Parent = label
		label.TextColor3 = Color3.new(1, 1, 1)
	elseif hexes[1] then
		label.TextColor3 = UIKit.hex(hexes[1])
	end
end

local function catchToast(result: any)
	local animal = Animals.ById[tostring(result.id)]
	if not animal then
		return
	end
	local mutation, size = tostring(result.mutation), tostring(result.size)
	local oneIn = tonumber(result.oneIn) or 1
	local lucky = oneIn >= Launch.Catch.LuckyOneIn
	local colors, motion = Theme.Colors, Theme.Motion

	local gui = toastGui or UIKit.screen("CatchToast", TOAST_ORDER)
	toastGui = gui
	gui:ClearAllChildren()

	local lines: { { Text: string, Size: number, Hex: string?, Title: boolean?, Tint: { string }? } } = {}
	if lucky then
		table.insert(lines, { Text = Strings.get("Capture.Lucky"), Size = 30, Hex = colors.Energy, Title = true })
	end
	table.insert(lines, { Text = Strings.get("Capture.Caught"), Size = 24 })
	table.insert(lines, {
		Text = Strings.upper(Strings.catchName(animal.Id, mutation, size)),
		Size = 42,
		Title = true,
		Tint = Theme.Mutation[mutation] or Theme.Mutation.None,
	})
	table.insert(lines, {
		Text = Strings.get("Format.OneIn", { n = NumberFormat.odds(oneIn, Strings.get("Format.DecimalSep")) }),
		Size = 28,
		Hex = colors.Energy,
	})
	if result.newSpecies == true then
		table.insert(lines, { Text = Strings.get("Capture.NewSpecies"), Size = 22, Hex = colors.Cash })
	end
	local height = 20
	for _, line in lines do
		height += line.Size + 8
	end

	local panel = UIKit.frame(gui, "Panel", UDim2.fromOffset(TOAST_WIDTH, height), colors.PanelBody)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, TOAST_TOP)
	UIKit.corner(panel, Theme.Corner.Panel)
	UIKit.stroke(panel, 3, if lucky then colors.Energy else colors.Ink, true)
	local scale = Instance.new("UIScale")
	local screen = UIKit.screenScale()
	scale.Scale = screen * 0.6
	scale.Parent = panel

	local icon = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Clover",
		Text = "🍀",
		TextSize = 64,
		Size = UDim2.new(0, ICON_WIDTH, 1, 0),
		Stroke = 0,
		Parent = panel,
	})
	icon.Position = UDim2.fromOffset(0, 0)

	local y = 10
	for index, line in lines do
		local label = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = `Line{index}`,
			Text = line.Text,
			Title = line.Title,
			Color = line.Hex,
			Size = UDim2.new(1, -ICON_WIDTH - 16, 0, line.Size + 8),
			Stroke = if line.Size >= 40 then 4 else nil,
			XAlign = Enum.TextXAlignment.Left,
			Parent = panel,
		})
		label.Position = UDim2.fromOffset(ICON_WIDTH, y)
		-- Un nom très long rétrécit plutôt que de sortir du panneau
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = line.Size
		limit.Parent = label
		if line.Tint then
			tint(label, line.Tint)
		end
		y += line.Size + 8
	end

	UIKit.tween(scale, motion.ToastIn, { Scale = screen }, Enum.EasingStyle.Back)
	SoundController:Play(if lucky then "catch_lucky" else "catch_toast")
	task.delay(motion.ToastStay, function()
		if panel.Parent then
			UIKit.tween(scale, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(motion.Close)
			panel:Destroy()
		end
	end)
end

----------------------------------------------------------------------------------------------------

-- La cinématique de cette prise est finie et la caméra est revenue au joueur : l'animal
-- apparaît à côté de lui et le toast de capture s'affiche
function CatchController:Present(result: any)
	if type(result) ~= "table" or type(result.uid) ~= "string" then
		return
	end
	local uid = result.uid
	presented[uid] = true
	held[uid] = nil
	local herd = herds[localPlayer]
	if herd then
		for _, entry in parse(localPlayer:GetAttribute("Carried")) do
			if entry.Uid == uid then
				addFollower(localPlayer, herd, entry, true)
			end
		end
	end
	catchToast(result)
end

function CatchController:Init()
	folder = Instance.new("Folder")
	folder.Name = "Followers"
	folder.Parent = Workspace
end

function CatchController:Start()
	local function watch(player: Player)
		player:GetAttributeChangedSignal("Carried"):Connect(function()
			refresh(player)
		end)
		refresh(player)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(forget)

	RunService.RenderStepped:Connect(follow)

	-- Emplacement qui pulse, et animaux dont la cinématique n'a jamais fini
	task.spawn(function()
		while true do
			task.wait(carry.CheckSeconds)
			updatePulse()
			local late = false
			for _, limit in held do
				if os.clock() > limit then
					late = true
				end
			end
			if late then
				for uid, limit in held do
					if os.clock() > limit then
						held[uid] = nil
						presented[uid] = true
					end
				end
				refresh(localPlayer)
			end
		end
	end)

	-- Le serveur a posé les animaux portés (ou les a laissés dans le sac : plot plein)
	Net.event("AnimalsDelivered").OnClientEvent:Connect(function(message: any)
		if type(message) ~= "table" then
			return
		end
		if (tonumber(message.placed) or 0) > 0 then
			SoundController:Play("place_animal")
		end
		if (tonumber(message.bagged) or 0) > 0 then
			UIKit.Toast(Strings.get("Capture.PlotFull"), "error", { Icon = "Animals" })
		end
	end)

	-- Très grosse prise d'un autre joueur
	Net.event("CatchAnnounce").OnClientEvent:Connect(function(message: any)
		if type(message) ~= "table" or not Animals.ById[tostring(message.id)] then
			return
		end
		UIKit.Toast(
			Strings.get("Capture.Announce", {
				player = tostring(message.player),
				name = Strings.upper(
					Strings.catchName(tostring(message.id), tostring(message.mutation), tostring(message.size))
				),
				n = NumberFormat.odds(tonumber(message.oneIn) or 1, Strings.get("Format.DecimalSep")),
			}),
			"announce"
		)
	end)
end

return CatchController
