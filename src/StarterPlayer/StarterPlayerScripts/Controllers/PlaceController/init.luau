--!strict
-- Poser l'animal en main (doc 02 §10, doc 04 §3) : un cercle au sol montre où il ira. Il suit la souris dans la base ;
-- au doigt ou à la manette, il est devant le joueur. Un clic (ou POSER, ou un toucher dans la base) l'y pose.
-- Base pleine : le cercle est rouge, et l'écran propose d'équiper les meilleurs ou de ranger un animal.
-- Le client demande un endroit, le serveur le vérifie (PlotService). Réglages : Config/Plot.Place.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local PlotConfig = require(ReplicatedStorage.Config.Plot)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local HoldController = require(script.Parent.HoldController)
local PlotController = require(script.Parent.PlotController)
local SmallAnimals = require(script.Parent.SmallAnimals)
local SoundController = require(script.Parent.SoundController)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)
local Circle = require(script.Circle)
local PlaceHud = require(script.PlaceHud)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local EARLY_SECONDS = 5 -- le repère du serveur remplace celui posé d'avance ; pas venu après ça, on le retire

local PlaceController = {}

local cfg = PlotConfig.Place
local circle: Circle.Circle
local hud: PlaceHud.Hud
local armedAt = 0 -- avant, un clic est encore celui d'avant la prise en main
local busy = false
local spot: Vector3? = nil -- où est le cercle, repère de la base
local near = false

-- Sol de sa base (repère, centre au sol)
local function groundOf(plot: Model?): CFrame?
	local floor = plot and plot.PrimaryPart
	return if floor then floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0) else nil
end

local function places(): (number, number)
	local animals = DataController:Get("Animals") or {}
	return PlotMath.placedCount(animals), tonumber(DataController:Get("PlotSlots")) or PlotConfig.StartSlots
end

local function isFull(): boolean
	local placed, slots = places()
	return placed >= slots
end

-- Endroit du sol de la base visé par ce rayon ; nil s'il tombe hors de la base
local function aimed(ray: Ray, ground: CFrame, yard: PlotMath.Yard): Vector3?
	local origin = ground:PointToObjectSpace(ray.Origin)
	local direction = ground:VectorToObjectSpace(ray.Direction)
	if direction.Y > -0.01 then
		return nil
	end
	local hit = origin - direction * (origin.Y / direction.Y)
	local overX = math.abs(hit.X) - yard.Half
	local overZ = math.max(-hit.Z - yard.Half, hit.Z - yard.Back)
	if math.max(overX, overZ) > cfg.MouseMargin then
		return nil
	end
	local x, z = PlotMath.clampSpot(hit.X, hit.Z, yard, cfg.Margin)
	return Vector3.new(x, 0, z)
end

-- Devant le joueur, ramené dans la base
local function ahead(root: BasePart, ground: CFrame, yard: PlotMath.Yard): Vector3
	local at = ground:PointToObjectSpace(root.Position + root.CFrame.LookVector * cfg.Ahead)
	local x, z = PlotMath.clampSpot(at.X, at.Z, yard, cfg.Margin)
	return Vector3.new(x, 0, z)
end

local function nameOf(entry: HoldController.Entry): string
	return Strings.upper(Strings.catchName(entry.Id, entry.Mutation, entry.Size))
end

local function refuseFull()
	SoundController:Play("error_buzz")
	circle:Refuse()
	hud:Shake()
end

local function place(at: Vector3?)
	local entry = HoldController:Mine()
	-- Un clic à côté d'un menu ouvert ne pose rien
	if not entry or not at or not near or busy or os.clock() < armedAt or UIController:Current() ~= nil then
		return
	end
	if isFull() then
		refuseFull()
		return
	end
	busy = true
	-- Il saute à sa place tout de suite ; si le serveur refuse, il revient dans les mains
	local early = PlotController:PlaceEarly(entry, at)
	HoldController:LetGo(entry.Uid)
	local result = Actions.invoke("PlaceAnimal", entry.Uid, at.X, at.Z)
	busy = false
	if result.ok then
		task.delay(EARLY_SECONDS, function()
			PlotController:CancelEarly(early)
		end)
	else
		PlotController:CancelEarly(early)
		HoldController:TakeBack()
		Actions.refuse(result.reason)
	end
end

-- Dans le sac à dos : il ne rapporte rien, mais on peut le ressortir ou le vendre
local function stow()
	local entry = HoldController:Mine()
	if not entry or busy or DataController:InTutorial() then
		return
	end
	busy = true
	local result = Actions.invoke("HoldAnimal", nil)
	busy = false
	if result.ok then
		SoundController:Play("ui_close")
		UIKit.Toast(Strings.get("Place.Stowed", { name = nameOf(entry) }), "info", { Icon = "Animals" })
	else
		Actions.refuse(result.reason)
	end
end

-- Les plus rentables dans la base ; si celui en main n'en fait pas partie, il va dans le sac
local function equipBest()
	local entry = HoldController:Mine()
	if not entry or busy then
		return
	end
	busy = true
	local result = Actions.invoke("EquipBest")
	if result.ok and not result.heldPlaced then
		Actions.invoke("HoldAnimal", nil)
		UIKit.Toast(Strings.get("Place.Weakest", { name = nameOf(entry) }), "info", { Icon = "Animals" })
	elseif not result.ok then
		Actions.refuse(result.reason)
	end
	busy = false
end

local function step(dt: number)
	local entry = HoldController:Mine()
	local camera = Workspace.CurrentCamera
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local ground = groundOf(PlotController:GetOwnPlot())
	if
		not entry
		or not camera
		or camera.CameraType == Enum.CameraType.Scriptable
		or not (root and root:IsA("BasePart"))
		or not ground
	then
		near = false
		spot = nil
		circle:Hide()
		hud:Hide()
		return
	end

	local mouse = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local from = ground:PointToObjectSpace(root.Position)
	local yard = PlotController:YardOf(PlotController:GetOwnPlot())
	near = PlotMath.fromYard(from.X, from.Z, yard) <= cfg.Reach
	local placed, slots = places()
	local full = placed >= slots
	hud:Show(entry, {
		Near = near,
		Mouse = mouse,
		Full = full,
		Placed = placed,
		Slots = slots,
		Hidden = UIController:Current() ~= nil,
	})
	if not near then
		spot = nil
		circle:Hide()
		return
	end

	local target: Vector3? = nil
	if mouse then
		local at = UserInputService:GetMouseLocation()
		target = aimed(camera:ViewportPointToRay(at.X, at.Y), ground, yard)
	end
	local goal = target or ahead(root, ground, yard)
	local current = spot
	local now = if current then current:Lerp(goal, math.min(dt * cfg.Circle.Follow, 1)) else goal
	spot = now
	local height = ProvisionalAnimal.height(entry.Id, entry.Size, "Caught")
	local long = height * SmallAnimals.scale(height) * Animals.ById[entry.Id].Long
	circle:Show(ground * CFrame.new(now), long, full)
end

function PlaceController:Init()
	circle = Circle.new()
	hud = PlaceHud.new({
		OnPlace = function()
			place(spot)
		end,
		OnStow = stow,
		OnBest = equipBest,
		OnManage = function()
			UIController:Open("Animals")
		end,
	})
end

function PlaceController:Start()
	local shown: string? = nil
	HoldController.Changed:Connect(function()
		local entry = HoldController:Mine()
		local uid = entry and entry.Uid
		if uid ~= shown then
			shown = uid
			armedAt = os.clock() + cfg.ArmSeconds
		end
	end)

	RunService.RenderStepped:Connect(step)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonX then
			place(spot)
		end
	end)
	UserInputService.TouchTapInWorld:Connect(function(position: Vector2, processed: boolean)
		local camera = Workspace.CurrentCamera
		local ground = groundOf(PlotController:GetOwnPlot())
		if not processed and camera and ground then
			place(
				aimed(
					camera:ScreenPointToRay(position.X, position.Y),
					ground,
					PlotController:YardOf(PlotController:GetOwnPlot())
				)
			)
		end
	end)
end

return PlaceController
