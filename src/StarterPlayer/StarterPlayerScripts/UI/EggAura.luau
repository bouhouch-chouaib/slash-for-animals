--!strict
-- Aura en images autour d'un œuf à l'écran (Theme.Daily.Eggs) : un halo qui bat, et des grains de lumière qui montent
-- (Rise) ou qui tournent autour, tantôt devant, tantôt derrière (Orbit). Ne tourne que quand on le demande.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

export type Look = {
	Halo: { Color: string, Size: number, Beat: number, Transparency: number }, -- Size : en part du cadre ; Beat : /s
	Grains: {
		Motion: string, -- Rise ou Orbit
		Image: string, -- BladeAuras.Textures
		Colors: { string },
		Count: number,
		Seconds: number, -- une montée, ou un tour
		Size: { number }, -- la plus petite, la plus grande, en part du cadre
		Reach: number, -- jusqu'où ils vont, en part du cadre
	},
}
export type Aura = { SetRunning: (self: Aura, on: boolean) -> () }

type Grain = { Label: ImageLabel, Phase: number, Side: number, Size: number }

local EggAura = {}

local function image(parent: Instance, name: string, texture: string, color: string): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Image = texture
	label.ImageColor3 = UIKit.hex(color)
	label.Parent = parent
	return label
end

-- `holder` : cadre carré de l'œuf ; l'œuf lui-même est entre `behind` et `front` (ZIndex)
function EggAura.attach(holder: GuiObject, look: Look, behind: number, front: number): Aura
	local halo = image(holder, "Halo", BladeAuras.Textures.Glow, look.Halo.Color)
	halo.ZIndex = behind
	local cfg = look.Grains
	local grains: { Grain } = {}
	for index = 1, cfg.Count do
		local label = image(holder, "Grain", BladeAuras.Textures[cfg.Image], cfg.Colors[(index - 1) % #cfg.Colors + 1])
		-- Répartis sans hasard : le nombre d'or évite les paquets
		local spread = index * 0.618 % 1
		local grain = {
			Label = label,
			Phase = index / cfg.Count,
			Side = spread * 2 - 1,
			Size = cfg.Size[1] + (cfg.Size[2] - cfg.Size[1]) * (index * 0.382 % 1),
		}
		table.insert(grains, grain)
	end

	local function draw(time: number)
		local beat = 0.5 + 0.5 * math.sin(time * look.Halo.Beat * math.pi * 2)
		local size = look.Halo.Size * (0.94 + 0.12 * beat)
		halo.Size = UDim2.fromScale(size, size)
		halo.ImageTransparency = look.Halo.Transparency * (1 - 0.45 * beat)
		for _, grain in grains do
			local at = (time / cfg.Seconds + grain.Phase) % 1
			local label = grain.Label
			local x, y, shown, scale
			if cfg.Motion == "Orbit" then
				local angle = at * math.pi * 2
				local depth = math.sin(angle) -- 1 : devant l'œuf ; -1 : derrière
				x = math.cos(angle) * cfg.Reach
				y = grain.Side * 0.34 + depth * 0.09
				shown = 0.65 + 0.35 * depth
				scale = 0.75 + 0.35 * depth
				label.ZIndex = if depth > 0 then front else behind
			else
				x = grain.Side * 0.46 + math.sin((at + grain.Phase) * math.pi * 2) * 0.05
				y = 0.42 - at * cfg.Reach
				shown = math.sin(at * math.pi)
				scale = 1 - 0.4 * at
				label.ZIndex = if grain.Size > (cfg.Size[1] + cfg.Size[2]) / 2 then front else behind
			end
			label.Position = UDim2.fromScale(0.5 + x, 0.5 + y)
			label.Size = UDim2.fromScale(grain.Size * scale, grain.Size * scale)
			label.ImageTransparency = 1 - shown
		end
	end

	local connection: RBXScriptConnection? = nil
	local aura = {} :: Aura
	function aura:SetRunning(on: boolean)
		if on and connection then
			return
		end
		if connection then
			connection:Disconnect()
			connection = nil
		end
		halo.Visible = on
		for _, grain in grains do
			grain.Label.Visible = on
		end
		if on then
			connection = RunService.RenderStepped:Connect(function()
				draw(os.clock())
			end)
		end
	end
	draw(0)
	aura:SetRunning(false)
	return aura
end

return EggAura
