--!strict
-- Effets de manga des lancers (Config/Throws) : image d'impact en silhouettes, traits de vitesse, regard dans
-- une bande. Rien ne touche au résultat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Theme = require(ReplicatedStorage.Config.Theme)
local Throws = require(ReplicatedStorage.Config.Throws)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Actor = { Model: Instance, Color: Color3? } -- Color : garde cette couleur (la lame)
export type Manga = {
	-- Les acteurs en silhouette, sur fond d'encre puis sur fond clair ; le reste du monde disparaît.
	-- `slash` : pente du trait qui traverse l'image (degrés) et sa couleur, nil sans trait
	Plate: (self: Manga, actors: { Actor }, dark: number, light: number, slash: number?, color: Color3?) -> (),
	Cut: (self: Manga) -> (), -- la planche s'en va avec son plan
	Rush: (self: Manga, strength: number, color: Color3) -> (), -- traits de vitesse (0 : aucun)
	Band: (self: Manga, on: boolean) -> (),
	Flash: (self: Manga, color: Color3, seconds: number) -> (), -- plein écran, bref
	Step: (self: Manga) -> (), -- à chaque image, une fois la caméra posée
	Destroy: (self: Manga) -> (),
}

local INK, WHITE = Theme.Colors.Ink, Theme.Colors.WarmWhite
local PLATE_AHEAD = 1.2 -- studs devant la caméra
local PLATE_PIXELS = 1080
local LINES_CELL = 512

local Manga = {}

local rng = Random.new()

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end

function Manga.new(camera: Camera, gui: Instance): Manga
	local root = UIKit.frame(gui, "Manga", UDim2.fromScale(1, 1))
	root.ZIndex = 0
	local alive = true
	local plate: { Part: Part, Highlights: { Highlight } }? = nil

	-- Traits de vitesse : du bord vers le centre, jamais dedans
	local rushCfg = Throws.Rush
	local rush = UIKit.frame(root, "Rush", UDim2.fromScale(1, 1))
	rush.Visible = false
	local streaks: { Frame } = {}
	for index = 1, rushCfg.Count do
		local streak = UIKit.frame(rush, "Streak", UDim2.fromOffset(10, 2), WHITE)
		streak.AnchorPoint = Vector2.new(0.5, 0.5)
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new(1, 0)
		fade.Parent = streak
		streaks[index] = streak
	end
	local rushStrength, rushAt = 0, 0

	-- Bande du regard
	local bandCfg = Throws.Band
	local lids: { Frame } = {}
	for index = 1, 2 do
		local lid = UIKit.frame(root, `Lid{index}`, UDim2.fromScale(1.4, 1), INK)
		lid.AnchorPoint = Vector2.new(0.5, if index == 1 then 1 else 0)
		lid.Position = UDim2.fromScale(0.5, if index == 1 then -0.2 else 1.2)
		lid.Rotation = bandCfg.Angle
		lid.ZIndex = 3
		local edge = UIKit.frame(lid, "Edge", UDim2.new(1, 0, 0, 4), WHITE)
		edge.AnchorPoint = Vector2.new(0, if index == 1 then 1 else 0)
		edge.Position = UDim2.fromScale(0, if index == 1 then 1 else 0)
		lids[index] = lid
	end

	local function clearPlate()
		if plate then
			plate.Part:Destroy()
			for _, highlight in plate.Highlights do
				highlight:Destroy()
			end
			plate = nil
		end
	end
	local function placePlate()
		if plate then
			local high = 2 * PLATE_AHEAD * math.tan(math.rad(camera.FieldOfView) / 2) * 1.2
			local view = camera.ViewportSize
			plate.Part.Size = Vector3.new(high * view.X / math.max(view.Y, 1), high, 0.05)
			plate.Part.CFrame = camera.CFrame * CFrame.new(0, 0, -PLATE_AHEAD) * CFrame.Angles(0, math.pi, 0)
		end
	end

	local manga = {} :: Manga
	function manga:Plate(actors: { Actor }, dark: number, light: number, slash: number?, color: Color3?)
		clearPlate()
		local part = Instance.new("Part")
		part.Name = "ImpactPlate"
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		local view = camera.ViewportSize
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Front
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.CanvasSize = Vector2.new(PLATE_PIXELS * view.X / math.max(view.Y, 1), PLATE_PIXELS)
		surface.LightInfluence = 0
		surface.ClipsDescendants = true
		surface.Parent = part
		local back = UIKit.frame(surface, "Back", UDim2.fromScale(1, 1), INK)
		local lines = Instance.new("ImageLabel")
		lines.BackgroundTransparency = 1
		lines.AnchorPoint = Vector2.new(0.5, 0.5)
		lines.Position = UDim2.fromScale(0.5, 0.5)
		lines.Size = UDim2.fromScale(1.15, 1.15)
		lines.Image = Focus.Textures.Lines
		lines.ImageRectSize = Vector2.new(LINES_CELL, LINES_CELL)
		lines.ImageRectOffset = Vector2.new(rng:NextInteger(0, 1), rng:NextInteger(0, 1)) * LINES_CELL
		lines.Visible = false
		lines.Parent = back
		if slash then
			local cut = Instance.new("ImageLabel")
			cut.BackgroundTransparency = 1
			cut.AnchorPoint = Vector2.new(0.5, 0.5)
			cut.Position = UDim2.fromScale(0.5, 0.5)
			cut.Size = UDim2.fromScale(1.25, 0.2)
			cut.Rotation = slash
			cut.Image = Focus.Textures.Slash
			cut.ImageColor3 = color or UIKit.hex(WHITE)
			cut.ZIndex = 3
			cut.Parent = back
		end
		part.Parent = Workspace

		local highlights: { Highlight } = {}
		local plain: { Highlight } = {}
		for _, actor in actors do
			local highlight = Instance.new("Highlight")
			highlight.Name = "ImpactSilhouette"
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.FillTransparency = 0
			highlight.OutlineTransparency = 0
			highlight.FillColor = actor.Color or UIKit.hex(WHITE)
			highlight.OutlineColor = highlight.FillColor
			highlight.Adornee = actor.Model
			highlight.Enabled = false
			highlight.Parent = part
			table.insert(highlights, highlight)
			if not actor.Color then
				table.insert(plain, highlight)
			end
		end
		local mine = { Part = part, Highlights = highlights }
		plate = mine
		placePlate()
		task.spawn(function()
			-- Le fond met une image ou deux à s'afficher : les silhouettes et le chrono l'attendent
			RunService.RenderStepped:Wait()
			RunService.RenderStepped:Wait()
			for _, highlight in highlights do
				highlight.Enabled = true
			end
			task.wait(dark)
			if plate ~= mine then
				return
			end
			back.BackgroundColor3 = UIKit.hex(WHITE)
			lines.Visible = true
			for _, highlight in plain do
				highlight.FillColor = UIKit.hex(INK)
				highlight.OutlineColor = highlight.FillColor
			end
			task.wait(light)
			if plate == mine then
				clearPlate()
			end
		end)
	end
	function manga:Rush(strength: number, color: Color3)
		rushStrength = strength
		rush.Visible = strength > 0.01
		for _, streak in streaks do
			streak.BackgroundColor3 = color
		end
	end
	function manga:Band(on: boolean)
		local half = bandCfg.Height / 2
		for index, lid in lids do
			local sign = if index == 1 then -1 else 1
			local goal = if on then 0.5 + sign * half else 0.5 + sign * 0.75
			UIKit.tween(lid, bandCfg.Seconds, { Position = UDim2.fromScale(0.5, goal) })
		end
	end
	function manga:Cut()
		clearPlate()
	end
	function manga:Flash(color: Color3, seconds: number)
		local flash = UIKit.frame(root, "Flash", UDim2.fromScale(1, 1))
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.1
		flash.ZIndex = 5
		UIKit.tween(flash, seconds, { BackgroundTransparency = 1 }).Completed:Once(function()
			flash:Destroy()
		end)
	end
	function manga:Step()
		placePlate()
		if rush.Visible and os.clock() - rushAt >= rushCfg.EverySeconds then
			rushAt = os.clock()
			local view = camera.ViewportSize
			local reach = view.Magnitude / 2
			for _, streak in streaks do
				local angle = rng:NextNumber() * math.pi * 2
				local long = between(rushCfg.Length) * reach
				local inner = (rushCfg.Inner + rng:NextNumber(0, 0.3)) * reach
				local middle = inner + long / 2
				streak.Size = UDim2.fromOffset(long, between(rushCfg.Width))
				streak.Position = UDim2.new(0.5, math.cos(angle) * middle, 0.5, math.sin(angle) * middle)
				streak.Rotation = math.deg(angle)
				streak.BackgroundTransparency = 1 - rushStrength * rng:NextNumber(0.4, 1)
			end
		end
	end
	function manga:Destroy()
		if alive then
			alive = false
			clearPlate()
			root:Destroy()
		end
	end
	return manga
end

return Manga
