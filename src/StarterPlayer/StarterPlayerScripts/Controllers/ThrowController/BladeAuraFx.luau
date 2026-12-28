--!strict
-- Élan de la lame lancée (Config/LancerTiers.Aura) : des croissants brossés et une vrille tournent autour d'elle,
-- d'abord en main, ils éclatent quand elle part, puis filent avec elle. Mêmes formes que son vol jusqu'à l'animal
-- (CinematicController/Toon). À la couleur de la lame, sans contour. Local, rangé par Destroy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LancerTiers = require(ReplicatedStorage.Config.LancerTiers)
local Shapes = require(script.Parent.Parent.CinematicController.Toon.Shapes)

-- Où est la lame : son milieu, le sens de la pointe, sa longueur (studs)
export type Place = () -> (Vector3, Vector3, number)
export type Aura = {
	Light: (self: Aura, seconds: number) -> (), -- elle s'allume en autant
	Burst: (self: Aura) -> (), -- la lame part : elle éclate, puis se resserre
	SetShown: (self: Aura, shown: boolean) -> (),
	Destroy: (self: Aura) -> (),
}

local WHITE = Color3.new(1, 1, 1)
local HIDDEN = CFrame.new(0, -500, 0)

local BladeAuraFx = {}

-- `size` : taille du palier (Flight.Aura)
function BladeAuraFx.new(tint: Color3, size: number, place: Place): Aura
	local cfg = LancerTiers.Aura
	local folder = Instance.new("Folder")
	folder.Name = "ThrowAura"
	folder.Parent = Workspace
	local spins: { { Look: LancerTiers.AuraSpin, Put: (CFrame, Vector3) -> () } } = {}
	for _, look in cfg.Spins do
		local _, put = Shapes.make(look.Mesh, if look.White then WHITE else tint, folder)
		table.insert(spins, { Look = look, Put = put })
	end

	local lit, lightAt, lightSeconds = false, 0, 1
	local burstAt = -math.huge
	local shown = true
	local bornAt = os.clock()

	local connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if not (lit and shown) then
			for _, spin in spins do
				spin.Put(HIDDEN, Vector3.zero)
			end
			return
		end
		local middle, way, reach = place()
		local grown = 1 - (1 - math.clamp((now - lightAt) / lightSeconds, 0, 1)) ^ 3
		local pop = 1 + cfg.Burst.Grow * (1 - math.clamp((now - burstAt) / cfg.Burst.Seconds, 0, 1)) ^ 2
		-- Autour d'une grande lame, l'élan reste serré
		local wide = math.min(reach * size, cfg.Tall) * grown * pop
		local up = if math.abs(way.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
		for _, spin in spins do
			local look = spin.Look
			local frame = CFrame.lookAlong(middle + way * reach * look.Ahead, way, up)
				* CFrame.Angles(look.Lean, look.Lean * 0.7, (now - bornAt) * look.Turns * math.pi * 2)
			local across = wide * look.Size
			spin.Put(frame, Vector3.new(across, across, if look.Long then reach * look.Long * grown else across))
		end
	end)

	local aura = {} :: Aura
	function aura:Light(seconds: number)
		lit, lightAt, lightSeconds = true, os.clock(), math.max(seconds, 0.01)
	end
	function aura:Burst()
		if not lit then
			aura:Light(0)
		end
		burstAt = os.clock()
	end
	function aura:SetShown(on: boolean)
		shown = on
	end
	function aura:Destroy()
		connection:Disconnect()
		folder:Destroy()
	end
	return aura
end

return BladeAuraFx
