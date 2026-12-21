--!strict
-- Tournage d'un clip (commande de debug /clip, DebugService) : tant que l'attribut « Clip » du joueur est vrai,
-- le chat et la liste des joueurs sont cachés, pour une image propre. Ils reviennent tels qu'ils étaient.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local ATTRIBUTE = "Clip"
local CORE_GUIS = { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList }

local ClipController = {}

local saved: { window: boolean, input: boolean, core: { [Enum.CoreGuiType]: boolean } }? = nil

local function hide()
	if saved then
		return
	end
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	local input = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	local state = {
		window = if window then window.Enabled else true,
		input = if input then input.Enabled else true,
		core = {},
	}
	for _, kind in CORE_GUIS do
		state.core[kind] = StarterGui:GetCoreGuiEnabled(kind)
		StarterGui:SetCoreGuiEnabled(kind, false)
	end
	if window then
		window.Enabled = false
	end
	if input then
		input.Enabled = false
	end
	saved = state
end

local function show()
	local state = saved
	if not state then
		return
	end
	saved = nil
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	local input = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	if window then
		window.Enabled = state.window
	end
	if input then
		input.Enabled = state.input
	end
	for kind, enabled in state.core do
		StarterGui:SetCoreGuiEnabled(kind, enabled)
	end
end

local function update()
	if Players.LocalPlayer:GetAttribute(ATTRIBUTE) == true then
		hide()
	else
		show()
	end
end

function ClipController:Start()
	Players.LocalPlayer:GetAttributeChangedSignal(ATTRIBUTE):Connect(update)
	update()
end

return ClipController
