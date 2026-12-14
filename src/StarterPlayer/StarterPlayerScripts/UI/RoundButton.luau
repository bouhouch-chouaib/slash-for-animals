--!strict
-- Gros bouton rond à presser vite (bulle x2, REBOND !) : disque brillant à tenons posé sur son socle encre, et
-- tout autour l'anneau doré du temps restant, qui vire au rouge à la fin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local UIKit = require(script.Parent:WaitForChild("UIKit"))

export type Look = { Disc: number, Ring: number, Rim: number, Lip: number }
export type RoundButton = {
	Root: TextButton,
	Scale: UIScale, -- du bouton entier
	Face: Frame, -- le disque : y poser texte et image
	FaceScale: UIScale,
	Flash: Frame, -- éclair blanc du clic
	SetTime: (self: RoundButton, share: number) -> (), -- part du temps restant, de 1 à 0
}

local URGENT = 1 / 3 -- dernière part du temps, où l'anneau vire au rouge

local RoundButton = {}

local function circle(parent: Instance, name: string, size: number): Frame
	local frame = UIKit.frame(parent, name, UDim2.fromOffset(size, size))
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = frame
	return frame
end

function RoundButton.new(name: string, look: Look, color: string): RoundButton
	local inner = look.Disc + Theme.Outline * 2 -- bord intérieur de l'anneau
	local size = inner + (look.Ring + look.Rim) * 2
	local root = Instance.new("TextButton")
	root.Name = name
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(size, size)
	local scale = Instance.new("UIScale")
	scale.Parent = root

	-- Socle encre : l'épaisseur du bouton dessous, le bord autour de l'anneau
	for index, drop in { look.Lip, 0 } do
		local base = UIKit.frame(root, `Base{index}`, UDim2.fromScale(1, 1), Theme.Colors.Ink)
		base.Position = UDim2.fromOffset(0, drop)
		base.ZIndex = 0
		UIKit.corner(base, size / 2)
	end

	-- Compte à rebours : une piste foncée, et l'anneau en deux moitiés coupées dont le dégradé
	-- tourne (il cache ce qui est écoulé)
	UIKit.stroke(circle(root, "Track", inner), look.Ring, Theme.Gloss[color].Lip, true)
	local strokes: { UIStroke } = {}
	local halves: { [string]: UIGradient } = {}
	for _, side in { "Left", "Right" } do
		local clip = UIKit.frame(root, `Timer{side}`, UDim2.fromScale(0.5, 1))
		clip.ClipsDescendants = true
		clip.Position = UDim2.fromScale(if side == "Left" then 0 else 0.5, 0)
		clip.ZIndex = 2
		local ring = circle(clip, "Ring", inner)
		ring.Position = UDim2.fromScale(if side == "Left" then 1 else 0, 0.5)
		local stroke = UIKit.stroke(ring, look.Ring, Theme.Colors.Energy, true)
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.501, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = stroke
		table.insert(strokes, stroke)
		halves[side] = gradient
	end

	local face = UIKit.Plate(root, "Face", look.Disc, look.Disc, color, look.Disc / 2)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.ZIndex = 3
	local faceScale = Instance.new("UIScale")
	faceScale.Parent = face
	local flash = UIKit.frame(face, "Flash", UDim2.fromScale(1, 1), "#FFFFFF")
	flash.BackgroundTransparency = 1
	flash.ZIndex = 5
	UIKit.corner(flash, look.Disc / 2)

	local button = { Root = root, Scale = scale, Face = face, FaceScale = faceScale, Flash = flash } :: RoundButton
	local gold, red = UIKit.hex(Theme.Colors.Energy), UIKit.hex(Theme.Colors.Close)
	function button:SetTime(share: number)
		local left = math.clamp(share, 0, 1)
		halves.Right.Rotation = math.min(left * 360, 180)
		halves.Left.Rotation = math.max(left * 360, 180)
		local ringColor = gold:Lerp(red, math.clamp(1 - left / URGENT, 0, 1))
		for _, stroke in strokes do
			stroke.Color = ringColor
		end
	end
	button:SetTime(1)

	return button
end

return RoundButton
