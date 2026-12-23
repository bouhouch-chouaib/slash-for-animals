--!strict
-- Les cadeaux de la cinématique : décor seulement, le serveur n'en sait rien. Un cadeau et son parachute, plié ou ouvert.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Sleigh)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)

export type Parcel = {
	Name: string,
	Size: number,
	Place: (self: Parcel, at: CFrame, open: number) -> (), -- open : 0 = parachute plié, 1 = ouvert
	Destroy: (self: Parcel) -> (),
}

local Parcels = {}

local FAR = CFrame.new(0, -500, 0)

function Parcels.new(name: string, size: number, parent: Instance): Parcel?
	local gift = SeasonModels.build(Config.Folder, name, size)
	local cloth = SeasonModels.build(Config.Folder, "GiftChute", size * Config.Chute.Height)
	if not gift or not cloth then
		return nil
	end
	gift.Parent = parent
	local whole = cloth:GetScale()
	local shown = false

	local parcel = { Name = name, Size = size } :: Parcel
	function parcel:Place(at: CFrame, open: number)
		gift:PivotTo(at)
		if open <= 0.02 then
			if shown then
				cloth.Parent = nil
				shown = false
			end
			return
		end
		if not shown then
			cloth.Parent = parent
			shown = true
		end
		cloth:ScaleTo(whole * open)
		-- Le parachute reste droit, quoi que fasse le cadeau
		local top = (at * CFrame.new(0, size * Config.Chute.Up, 0)).Position
		cloth:PivotTo(CFrame.new(top) * CFrame.Angles(0, select(2, at:ToOrientation()), 0))
	end
	function parcel:Destroy()
		gift:Destroy()
		cloth:Destroy()
	end
	gift:PivotTo(FAR)
	return parcel
end

return Parcels
