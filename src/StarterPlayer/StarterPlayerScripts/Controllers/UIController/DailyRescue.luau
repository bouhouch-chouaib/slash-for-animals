--!strict
-- Le gel sauve la flamme (doc 04 §4.12) : au retour d'un jour raté, elle vacille, le flocon bondit de sa case en laissant
-- une traînée de givre, éclate sur elle et reste derrière comme un bouclier. Mesures : Theme.Daily.Rescue.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Theme = require(ReplicatedStorage.Config.Theme)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Scene = {
	Head: GuiObject, -- cadre où il vole ; From, To : en pixels de la maquette dans ce cadre
	From: Vector2,
	To: Vector2,
	Icon: number, -- taille du flocon dans sa case
	Holder: GuiObject, -- cadre de la flamme
	Flame: ImageLabel,
	Size: number, -- de la flamme
	Left: () -> (), -- le flocon quitte sa case
	Hit: () -> (), -- il touche la flamme
	Done: () -> (), -- terminé, pas appelé s'il est coupé
}

local DailyRescue = {}

-- Rend de quoi couper l'animation : tout est rangé d'un coup
function DailyRescue.play(scene: Scene): () -> ()
	local cfg = Theme.Daily.Rescue
	local alive = true
	local tweens: { Tween } = {}
	local parts: { Instance } = {}

	local scale = Instance.new("UIScale")
	scale.Parent = scene.Holder
	table.insert(parts, scale)
	local layer = UIKit.frame(scene.Head, "Rescue", UDim2.fromScale(1, 1))
	layer.ZIndex = 6
	table.insert(parts, layer)

	local function tween(object: Instance, seconds: number, goals: { [string]: any }, style: Enum.EasingStyle?): Tween
		local new = UIKit.tween(object, seconds, goals, style)
		table.insert(tweens, new)
		return new
	end
	local function crystal(at: Vector2, size: number, index: number): ImageLabel
		local image = Instance.new("ImageLabel")
		image.Name = "Crystal"
		image.BackgroundTransparency = 1
		image.Image = Theme.Images.Sparkle
		image.ImageColor3 = UIKit.hex(cfg.Colors[index % #cfg.Colors + 1])
		image.Size = UDim2.fromOffset(size, size)
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromOffset(at.X, at.Y)
		image.Parent = layer
		return image
	end
	local function stop()
		if not alive then
			return
		end
		alive = false
		for _, running in tweens do
			running:Cancel()
		end
		for _, part in parts do
			part:Destroy()
		end
		scene.Holder.Rotation = 0
	end

	task.spawn(function()
		-- Elle vacille, prête à reculer
		scene.Flame.ImageColor3 = Color3.new(1, 1, 1)
		task.wait(cfg.Wait)
		if not alive then
			return
		end
		tween(scene.Flame, cfg.Falter, { ImageColor3 = UIKit.hex(Theme.Daily.Weak) })
		tween(scale, cfg.Falter, { Scale = cfg.Shrink })
		local began = os.clock()
		while alive and os.clock() - began < cfg.Falter do
			scene.Holder.Rotation = math.sin((os.clock() - began) * cfg.Shiver) * 4
			RunService.Heartbeat:Wait()
		end
		if not alive then
			return
		end
		scene.Holder.Rotation = 0

		-- Le flocon bondit, en courbe, sa traînée derrière lui
		scene.Left()
		UIKit.playSound("freeze_leap")
		local flake = Icons.build("WeatherSnow", scene.Icon) :: ImageLabel
		flake.AnchorPoint = Vector2.new(0.5, 0.5)
		flake.ZIndex = 2
		flake.Parent = layer
		began = os.clock()
		local index, last = 0, 0
		while alive do
			local time = math.min((os.clock() - began) / cfg.Leap, 1)
			local eased = time * time * (3 - 2 * time)
			local at = scene.From:Lerp(scene.To, eased) - Vector2.new(0, math.sin(eased * math.pi) * cfg.Arc)
			local size = scene.Icon * (1 + (cfg.Grow - 1) * eased)
			flake.Position = UDim2.fromOffset(at.X, at.Y)
			flake.Size = UDim2.fromOffset(size, size)
			flake.Rotation = -360 * eased
			if os.clock() - last >= cfg.Trail.Every then
				last = os.clock()
				index += 1
				local grain = crystal(at, size * cfg.Trail.Size * (0.6 + 0.4 * (index * 0.618 % 1)), index)
				tween(grain, cfg.Trail.Seconds, {
					Position = UDim2.fromOffset(at.X + (index * 0.382 % 1 - 0.5) * size, at.Y + size * 0.5),
					ImageTransparency = 1,
					Rotation = 90,
				})
			end
			if time >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		if not alive then
			return
		end

		-- Le choc : éclair, anneau, cristaux, et la flamme repart
		UIKit.playSound("freeze_save")
		scene.Hit()
		scene.Flame.ImageColor3 = Color3.new(1, 1, 1)
		scale.Scale = cfg.Swell
		tween(scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		local ring = UIKit.frame(layer, "Ring", UDim2.fromOffset(scene.Size * 0.5, scene.Size * 0.5), Theme.Daily.Frost)
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromOffset(scene.To.X, scene.To.Y)
		ring.BackgroundTransparency = 0.35
		UIKit.corner(ring, 999)
		local edge = UIKit.stroke(ring, cfg.Ring, "#FFFFFF", true)
		tween(ring, 0.45, {
			Size = UDim2.fromOffset(scene.Size * cfg.Reach, scene.Size * cfg.Reach),
			BackgroundTransparency = 1,
		})
		tween(edge, 0.45, { Transparency = 1 })
		for count = 1, cfg.Crystals do
			local angle = count / cfg.Crystals * math.pi * 2
			local far = scene.Size * (0.6 + 0.45 * (count * 0.382 % 1))
			local grain = crystal(scene.To, scene.Size * cfg.Crystal * (0.6 + 0.4 * (count * 0.618 % 1)), count)
			tween(grain, 0.7, {
				Position = UDim2.fromOffset(scene.To.X + math.cos(angle) * far, scene.To.Y + math.sin(angle) * far),
				ImageTransparency = 1,
				Rotation = 140,
			})
		end

		-- Le bouclier : il passe derrière la flamme, droit (son tas de neige en bas), se balance, puis s'efface
		flake.ZIndex = 1
		flake.Position = UDim2.fromScale(0.5, 0.5)
		flake.Rotation = -cfg.Sway
		flake.Parent = scene.Holder
		table.insert(parts, flake)
		local wide = scene.Size * cfg.Shield
		tween(flake, 0.35, { Size = UDim2.fromOffset(wide, wide) }, Enum.EasingStyle.Back)
		tween(flake, cfg.Hold + cfg.Fade, { Rotation = cfg.Sway }, Enum.EasingStyle.Sine)
		task.wait(cfg.Hold)
		if not alive then
			return
		end
		tween(flake, cfg.Fade, { ImageTransparency = 1 })
		tween(scene.Flame, cfg.Fade, { ImageColor3 = UIKit.hex(Theme.Daily.Weak) }) -- l'œuf du jour reste à ouvrir
		task.wait(cfg.Fade)
		if alive then
			stop()
			scene.Done()
		end
	end)
	return stop
end

return DailyRescue
