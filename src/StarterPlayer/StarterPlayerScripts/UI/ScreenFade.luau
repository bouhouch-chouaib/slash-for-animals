--!strict
-- Fondu au noir de tout l'écran, au-dessus de l'UI : on y cache un changement de place ou de caméra
-- (préparation du lancer, retour du Sniper). Un seul voile pour tout le jeu ; rien n'attend ici,
-- l'appelant patiente `seconds` s'il a besoin du noir complet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local DISPLAY_ORDER = 100

local ScreenFade = {}

local gui: ScreenGui? = nil
local cover: Frame? = nil
local serial = 0

local function build(): (ScreenGui, Frame)
	if gui and cover then
		return gui, cover
	end
	local screen = UIKit.screen("ScreenFade", DISPLAY_ORDER)
	screen.ScreenInsets = Enum.ScreenInsets.None -- jusqu'aux bords de l'écran, encoche comprise
	screen.Enabled = false
	local frame = UIKit.frame(screen, "Cover", UDim2.fromScale(1, 1), Theme.Colors.Ink)
	frame.BackgroundTransparency = 1
	gui, cover = screen, frame
	return screen, frame
end

function ScreenFade.toBlack(seconds: number)
	serial += 1
	local screen, frame = build()
	screen.Enabled = true
	UIKit.tween(frame, seconds, { BackgroundTransparency = 0 })
end

function ScreenFade.clear(seconds: number)
	serial += 1
	local mine = serial
	local screen, frame = build()
	UIKit.tween(frame, seconds, { BackgroundTransparency = 1 })
	task.delay(seconds, function()
		if serial == mine then
			screen.Enabled = false
		end
	end)
end

-- L'écran est noir, ou le voile n'a pas fini de se lever
function ScreenFade.isShown(): boolean
	return gui ~= nil and gui.Enabled
end

return ScreenFade
