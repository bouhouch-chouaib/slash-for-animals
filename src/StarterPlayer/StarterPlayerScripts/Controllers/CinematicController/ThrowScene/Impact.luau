--!strict
-- Image d'impact : une fraction de seconde où tout s'arrête sur une grande étoile (Config/Strikes.Hits), devant
-- l'animal, la main ou l'œuf. Formes « jouet 3D » (Toon) aux couleurs de la lame, dans le monde : ni encre, ni fond
-- plein écran, ni silhouette. Elle a sa propre horloge : la scène, elle, est figée. Rien ne touche au résultat.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Impacts = require(ReplicatedStorage.Config.Impacts)
local Strikes = require(ReplicatedStorage.Config.Strikes)
local Toon = require(script.Parent.Parent.Toon)

export type Actor = { Model: Instance, Blade: boolean? }
export type Impact = {
	Zoom: number, -- champ de la caméra × …, pendant le coup
	Roll: number, -- roulis en plus (radians)
	Play: (self: Impact, moment: string, actors: { Actor }, point: Vector3) -> (),
	Step: (self: Impact) -> (), -- à chaque image, une fois la caméra posée
	Cut: (self: Impact) -> (),
	Destroy: (self: Impact) -> (),
}

local ZOOM_BACK = 14 -- le champ revient d'autant plus vite

local Impact = {}

-- `colors` : une autre palette que celle de la lame (éclosion de l'œuf)
function Impact.new(camera: Camera, bladeId: string, colors: Impacts.Palette?): Impact
	local palette = colors or Impacts.Blades[bladeId] or Impacts.Blades.PocketKnife
	local toon: Toon.Toon? = nil
	local startedAt, punch = 0, 1
	local impact = { Zoom = 1, Roll = 0 } :: Impact

	local outlines: { Highlight } = {} -- contours noirs éteints pendant le coup (œuf)

	function impact:Cut()
		for _, outline in outlines do
			outline.Enabled = true
		end
		table.clear(outlines)
		if toon then
			toon:Destroy()
			toon = nil
		end
		impact.Zoom = 1
	end

	function impact:Play(moment: string, actors: { Actor }, point: Vector3)
		impact:Cut()
		local hit = Strikes.Hits[moment]
		local made = Toon.new(camera, palette)
		toon, startedAt = made, os.clock()
		punch = if GuiService.ReducedMotionEnabled then 1 else hit.Zoom
		local models: { Instance } = {}
		local ground = point
		for _, actor in actors do
			local model = actor.Model
			if not actor.Blade then
				table.insert(models, model)
				for _, item in model:GetDescendants() do
					if item:IsA("Highlight") and item.Name == "Outline" and item.Enabled then
						item.Enabled = false
						table.insert(outlines, item)
					end
				end
				if model:IsA("Model") then
					local middle, box = model:GetBoundingBox()
					ground = Vector3.new(point.X, middle.Y - box.Y / 2, point.Z)
				end
			end
		end
		local away = point - camera.CFrame.Position
		local half = away.Magnitude * math.tan(math.rad(camera.FieldOfView) / 2)
		made:Play(hit.Play, 0, {
			Point = point,
			Ground = ground,
			Way = if away.Magnitude > 0.1 then away.Unit else -Vector3.zAxis,
			Reach = half * hit.Fill,
			Models = if moment == "Loose" then nil else models,
		})
		impact:Step()
	end

	function impact:Step()
		if toon then
			local age = os.clock() - startedAt
			toon:Step(age)
			impact.Zoom = 1 - (1 - punch) * math.exp(-ZOOM_BACK * age)
		end
	end

	function impact:Destroy()
		impact:Cut()
	end
	return impact
end

return Impact
