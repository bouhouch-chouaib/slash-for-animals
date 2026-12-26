--!strict
-- Événements météo chez le joueur (doc 02 §14) : lit l'état publié par WeatherService (attributs du Workspace) et le
-- montre. Ciel et lumière (LightingController), lobby (Scenery), flocons et météores (Falls), compte à rebours,
-- titre et affiche (Hud), passage de l'animal d'événement dans le couloir (AmbientController) et son annonce.
-- Rien ne s'affiche pendant une scène : les annonces attendent, et se perdent si leur moment est passé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Loading = require(ReplicatedStorage.Config.Loading)
local Season = require(ReplicatedStorage.Config.Season)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Theme = require(ReplicatedStorage.Config.Theme)
local Weather = require(ReplicatedStorage.Config.Weather)
local WeatherDecor = require(ReplicatedStorage.Config.WeatherDecor)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local Strings = require(ReplicatedStorage.Shared.Strings)
local AmbientController = require(script.Parent.AmbientController)
local DataController = require(script.Parent.DataController)
local LightingController = require(script.Parent.LightingController)
local SleighController = require(script.Parent.SleighController)
local SoundController = require(script.Parent.SoundController)
local UIController = require(script.Parent.UIController)
local Falls = require(script.Falls)
local Hud = require(script.Hud)
local Scenery = require(script.Scenery)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Preview = require(UI:WaitForChild("Preview"))

local LATE = 10 -- arrivé plus tard que ça dans l'événement, le joueur n'a ni éclair ni titre (secondes)
local ANNOUNCE_WAIT = 25 -- une annonce retenue par une scène est oubliée après ce temps (secondes)

local WeatherController = {}

local current: string? = nil
local backdrop: string? = nil -- décor de fond d'un event de saison (Config/Season), sous les événements
local guest: string? = nil
local stopWind: ((seconds: number?) -> ())? = nil
local waiting: { { Until: number, Show: () -> () } } = {}

local function attribute(name: string): any
	return Workspace:GetAttribute(name)
end

local function read(): Hud.State
	local id = attribute("Weather")
	local next = attribute("WeatherNext")
	return {
		Event = if type(id) == "string" and Weather.ById[id] then id else nil,
		EndsAt = tonumber(attribute("WeatherEnds")) or 0,
		Next = if type(next) == "string" and Weather.ById[next] then next else Weather.List[1].Id,
		NextAt = tonumber(attribute("WeatherNextAt")) or 0,
		Cycle = tonumber(attribute("WeatherCycle")) or Weather.Cycle,
		Active = tonumber(attribute("WeatherActive")) or Weather.Active,
	}
end

local function readBackdrop(): string?
	local season = Season.ById[attribute("Season") or ""]
	return if season then season.Look else nil
end

local function quiet(): boolean
	return UIController:IsBusy() or LightingController:HasMood()
end

-- Affiche tout de suite, ou dès que la scène en cours est finie
local function whenFree(show: () -> ())
	if DataController:InTutorial() then
		return -- une annonce de plus le perdrait
	elseif quiet() then
		table.insert(waiting, { Until = os.clock() + ANNOUNCE_WAIT, Show = show })
	else
		show()
	end
end

local function applySky(id: string?, seconds: number)
	local look = if id then WeatherDecor.ById[id] else nil
	LightingController:SetWeather(
		if look then { Skybox = look.Skybox, Light = look.Light :: any, Spin = WeatherDecor.Spin } else nil,
		seconds
	)
	Falls.set(look)
	if stopWind then
		stopWind(2)
		stopWind = nil
	end
	if look and look.Loop then
		stopWind = SoundController:Loop(look.Loop)
	end
end

-- Le ciel et le lobby de maintenant : ceux de l'événement, sinon ceux de la saison. `flash` : cachés par un éclair
local function dress(flash: string?)
	local id = current or backdrop
	if not flash then
		applySky(id, WeatherDecor.LightSeconds)
		Scenery.set(id)
		return
	end
	Hud.flash(flash, function()
		-- Un autre changement a pu passer pendant l'éclair
		if (current or backdrop) == id then
			applySky(id, 0)
			Scenery.set(id)
		end
	end)
end

local function change(state: Hud.State, first: boolean)
	local id = state.Event
	if id == current and not first then
		return
	end
	local before = current
	current = id
	table.clear(waiting)
	Hud.hideAnnounce()
	if first and not id then
		if backdrop then
			dress()
		end
		return
	end
	local since = if id then state.Active - (state.EndsAt - Workspace:GetServerTimeNow()) else 0
	local look = WeatherDecor.ById[id or before :: any]
	local calm = DataController:InTutorial() -- ni éclair, ni coup de tonnerre, ni titre
	-- Le traîneau arrive en cinématique pour qui est libre ; elle pose elle-même la tempête, sous son éclair
	if
		id == Sleigh.Event
		and since <= Sleigh.Late
		and not DataController:IsBeginner()
		and SleighController:CanPlay()
	then
		task.spawn(function()
			local played = SleighController:Play({
				Flash = function(atWhite)
					Hud.flash("#FFFFFF", atWhite)
				end,
				Storm = function()
					applySky(current or backdrop, 0)
					Scenery.set(current or backdrop)
				end,
			})
			if not played then
				dress(look.Flash)
			elseif current == id then
				Hud.announce(id)
			end
		end)
		return
	end
	if calm or quiet() or (id ~= nil and since > LATE) then
		dress()
	else
		dress(if id then look.Flash else "#FFFFFF")
	end
	if id then
		if since <= LATE and not calm then
			if look.Start then
				SoundController:Play(look.Start)
			end
			whenFree(function()
				Hud.announce(id)
			end)
		end
	else
		UIKit.Toast(Strings.get("Weather.Over", { name = Strings.get(`Weather.{before}`) }), "info", {
			Icon = `Weather{before}`,
		})
	end
end

-- Une saison commence ou finit : pendant un événement, son décor attend dessous
local function changeSeason()
	local wanted = readBackdrop()
	if wanted == backdrop then
		return
	end
	backdrop = wanted
	if not current then
		dress(if quiet() or DataController:InTutorial() then nil else "#FFFFFF")
	end
end

local function greet()
	local id = attribute("WeatherGuest")
	local animal = if type(id) == "string" then Animals.ById[id] else nil
	local now = if animal then animal.Id else nil
	if now == guest then
		return
	end
	guest = now
	local startAt = tonumber(attribute("WeatherGuestAt")) or 0
	AmbientController:SetGuest("Weather", now, startAt, tonumber(attribute("WeatherGuestUntil")) or 0)
	if not animal then
		return
	end
	local ends = tonumber(attribute("WeatherGuestUntil")) or 0
	whenFree(function()
		local left = ends - Workspace:GetServerTimeNow()
		if guest ~= animal.Id or left < 4 then
			return
		end
		SoundController:Play(if animal.Rank >= 7 then "weather_guest_rare" else "weather_guest")
		-- Rappelé par un joueur : son nom dans l'annonce
		local caller = attribute("WeatherCaller")
		local text = if type(caller) == "string" and caller ~= ""
			then Strings.get("Weather.Recalled", { player = caller, name = Strings.get(`Animal.{animal.Id}`) })
			else Strings.get("Weather.Guest", { name = Strings.get(`Animal.{animal.Id}.One`) })
		UIKit.Toast(text, animal.Event, {
			Detail = Strings.get("Weather.GuestLeft", {
				rarity = Strings.get(`Rarity.{animal.Rarity}`),
				n = math.ceil(left),
			}),
			Stay = Theme.Weather.Guest.Stay,
			IconSize = Theme.Weather.Guest.Size,
			Draw = function(parent: Instance, size: number)
				Preview.animalThumb(parent, animal.Id, nil, size)
			end,
		})
	end)
end

function WeatherController:Start()
	Hud.start()
	Scenery.start()
	if attribute("Weather") == nil then
		Workspace:GetAttributeChangedSignal("Weather"):Wait()
	end
	backdrop = readBackdrop()
	change(read(), true)
	greet()
	Workspace:GetAttributeChangedSignal("Season"):Connect(changeSeason)
	Workspace:GetAttributeChangedSignal("Weather"):Connect(function()
		change(read(), false)
	end)
	Workspace:GetAttributeChangedSignal("WeatherGuest"):Connect(greet)

	local second = -1
	RunService.Heartbeat:Connect(function(dt: number)
		local busy = quiet()
		Falls.step(dt, busy)
		Hud.setVisible(not busy and not DataController:InTutorial())
		if not busy and #waiting > 0 then
			local item = table.remove(waiting, 1)
			if item and os.clock() < item.Until then
				item.Show()
			end
		end
		local now = Workspace:GetServerTimeNow()
		if math.floor(now) ~= second then
			second = math.floor(now)
			Hud.update(read(), now)
		end
	end)

	-- Les ciels d'avance : sinon le premier éclair découvre un ciel vide
	local images = {}
	for _, look in WeatherDecor.ById do
		for _, id in look.Skybox or {} do
			local sky = Instance.new("Sky")
			sky.SkyboxFt = id
			table.insert(images, sky)
		end
		for _, fall in look.Falls do
			table.insert(images, fall.Texture)
		end
	end
	Preloader.add(Loading.Order.Scenes, images)
end

return WeatherController
