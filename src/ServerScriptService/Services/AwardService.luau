--!strict
-- Badges Roblox (Config/Badges) : regarde à l'arrivée du joueur puis à chaque prise ce qu'il mérite, et le donne une seule
-- fois. Roblox affiche lui-même le message. Un badge raté (panne) est retenté à la prise ou à la visite suivante.
-- Pas pendant un essai (/tutorial, /clip). Dans Studio, écrit dans la console à la place.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Badges = require(ReplicatedStorage.Config.Badges)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local BadgeMath = require(ReplicatedStorage.Shared.BadgeMath)
local CaptureService = require(ServerScriptService.Services.CaptureService)
local DataService = require(ServerScriptService.Services.DataService)
local GiftService = require(ServerScriptService.Services.GiftService)

local IN_STUDIO = RunService:IsStudio()

local AwardService = {}

-- Badges déjà à lui, ou en train d'être donnés : on ne redemande pas à Roblox à chaque prise
local settled: { [Player]: { [string]: boolean } } = {}

local function award(player: Player, badge: Badges.Badge)
	local mine = settled[player]
	if not mine or mine[badge.Id] then
		return
	end
	mine[badge.Id] = true
	if IN_STUDIO then
		print(`[AwardService] {player.Name} · badge {badge.Id}`)
		return
	end
	if badge.Asset <= 0 then
		return
	end
	local ok, problem = pcall(function()
		if not BadgeService:UserHasBadgeAsync(player.UserId, badge.Asset) then
			BadgeService:AwardBadgeAsync(player.UserId, badge.Asset)
		end
	end)
	if not ok then
		mine[badge.Id] = nil
		warn(`[AwardService] badge {badge.Id} : {problem}`)
	end
end

local function review(player: Player, mutation: string?, gift: string?)
	local data = DataService:GetData(player)
	if not data or DataService:OnTrial(player) then
		return
	end
	local facts = { Now = os.time(), Caught = data.Stats.Caught, Mutation = mutation, Gift = gift }
	for _, badge in BadgeMath.earned(Badges.List, facts) do
		task.spawn(award, player, badge)
	end
end

local function onLoaded(player: Player)
	if not settled[player] then
		settled[player] = {}
	end
	review(player)
end

function AwardService:Init()
	-- Avant tout Start : aucun chargement de sauvegarde ne peut passer avant
	DataService.ProfileLoaded:Connect(onLoaded)
	CaptureService.Captured:Connect(function(player: Player, result: any)
		review(player, result.mutation)
	end)
	GiftService.Opened:Connect(function(player: Player)
		review(player, nil, Gifts.Season)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		settled[player] = nil
	end)
end

return AwardService
