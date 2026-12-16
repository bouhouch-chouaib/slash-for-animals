--!strict
-- Le « ¿ » des animaux mystère (doc 04 §3) : blanc, avec ses deux fantômes cyan et rouge décalés, comme sur leur œuf.
-- Il saute de temps en temps. Sert d'icône à l'annonce et à leur rangée de l'Index. Réglages : Theme.Mystery.Mark.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

local MARK = "¿"

local MysteryMark = {}

function MysteryMark.build(size: number): Frame
	local cfg = Theme.Mystery.Mark
	local root = UIKit.frame(nil, "MysteryMark", UDim2.fromOffset(size, size))
	local ghosts: { TextLabel } = {}
	local function letter(color: string, z: number): TextLabel
		local label = UIKit.label({
			Name = "Letter",
			Text = MARK,
			Font = Theme.Fonts.Title,
			TextSize = math.floor(size * cfg.Text),
			Color = color,
			Size = UDim2.fromScale(1, 1),
			Parent = root,
		})
		label.ZIndex = z
		return label
	end
	for index, color in cfg.Ghosts do
		ghosts[index] = letter(color, 1)
	end
	local front = letter(Theme.Colors.WarmWhite, 2)

	local function place(shift: number, jump: number)
		for index, ghost in ghosts do
			local side = if index == 1 then 1 else -1
			ghost.Position = UDim2.fromOffset(size * shift * side + jump, size * shift * 0.3 * side)
		end
		front.Position = UDim2.fromOffset(jump, 0)
	end
	place(cfg.Split, 0)

	-- Il saute par à-coups tant qu'il est à l'écran
	task.spawn(function()
		task.wait()
		while root:IsDescendantOf(game) do
			task.wait(cfg.Every[1] + math.random() * (cfg.Every[2] - cfg.Every[1]))
			for _ = 1, cfg.Jumps do
				place(cfg.Split * (1 + math.random() * 1.5), (math.random() * 2 - 1) * size * cfg.Jump)
				task.wait(cfg.Frame)
			end
			place(cfg.Split, 0)
		end
	end)
	return root
end

return MysteryMark
