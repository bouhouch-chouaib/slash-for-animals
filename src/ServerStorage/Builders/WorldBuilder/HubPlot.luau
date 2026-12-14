--!strict
-- Un plot du hub (doc 03 §5) : enclos en bois brun, le même pour tous, ouvert par un portillon sans
-- portique, et un panneau encadré tourné vers l'entrée. Le sol est celui du lobby : le Floor et le point
-- du mannequin sont des repères invisibles (pas de dalles ni de socles).
-- Les noms Plot_i, Floor, DummySign, Board, DummySpot sont lus par les
-- services (PlotService, TrainingService) et les contrôleurs : ne pas les renommer sans eux.

local HubPlot = {}

local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

-- Clôture autour du plot, ouverte au milieu du côté avant (-Z local) par un portique
local function fence(plot: Instance, cf: CFrame, ctx: any)
	local G, Kit, props, cfg = ctx.Geometry, ctx.Kit, ctx.Biomes.Props, ctx.World.Hub
	local folder = G.folder(plot, "Fence")
	local half, gate, h = cfg.PlotSize / 2, cfg.GateWidth / 2, cfg.FenceHeight
	local rail = Kit.shade(props.Wood, 0.2)
	local cap, knob = props.WoodDark, Kit.shade(props.WoodDark, 0.15)
	local solid, caps = {}, {}
	-- Tracé : du bord droit du portillon, tour complet, jusqu'au bord gauche du portillon
	local path = {
		Vector3.new(gate, 0, -half),
		Vector3.new(half, 0, -half),
		Vector3.new(half, 0, half),
		Vector3.new(-half, 0, half),
		Vector3.new(-half, 0, -half),
		Vector3.new(-gate, 0, -half),
	}
	for s = 1, #path - 1 do
		local a, b = path[s], path[s + 1]
		local length = (b - a).Magnitude
		local mid = (a + b) / 2
		local alongX = math.abs(b.X - a.X) > math.abs(b.Z - a.Z)
		for _, y in cfg.FenceRailHeights do
			table.insert(solid, {
				mid.X,
				y - 0.25,
				mid.Z,
				if alongX then length else 0.45,
				0.5,
				if alongX then 0.45 else length,
				rail,
				"Rail",
			})
		end
		local count = math.max(1, math.round(length / cfg.FencePostSpacing))
		for k = if s == 1 then 0 else 1, count do
			local p = a:Lerp(b, k / count)
			-- Poteaux du portillon et des angles : plus gros, avec un pommeau
			local isGate = (s == 1 and k == 0) or (s == #path - 1 and k == count)
			if isGate or k == count then
				table.insert(solid, { p.X, 0, p.Z, 1.6, h + 0.8, 1.6, props.Wood, "Post" })
				table.insert(caps, { p.X, h + 0.8, p.Z, 2, 0.5, 2, cap })
				table.insert(caps, { p.X, h + 1.3, p.Z, 0.9, 0.7, 0.9, knob })
			else
				table.insert(solid, { p.X, 0, p.Z, 1.2, h, 1.2, props.Wood, "Post" })
				table.insert(caps, { p.X, h, p.Z, 1.6, 0.45, 1.6, cap })
			end
		end
	end
	Kit.blocks(G, folder, cf, solid)
	Kit.blocks(G, folder, cf, caps, Kit.SOFT)
end

-- Panneau en bois encadré, planté devant la clôture (texte et prix : TrainingController/Signs)
local function signpost(plot: Instance, name: string, cf: CFrame, ctx: any)
	local G, Kit, props = ctx.Geometry, ctx.Kit, ctx.Biomes.Props
	local model = G.model(plot, name)
	local dark = Kit.shade(props.WoodDark, -0.1)
	Kit.blocks(G, model, cf, {
		{ -2.6, 0, 0, 1.4, 0.4, 1.4, props.Stone },
		{ 2.6, 0, 0, 1.4, 0.4, 1.4, props.Stone },
		{ -2.6, 0.4, 0, 0.8, 4.6, 0.8, props.WoodDark, "Post" },
		{ 2.6, 0.4, 0, 0.8, 4.6, 0.8, props.WoodDark, "Post" },
	})
	local board = G.box(model, "Board", Vector3.new(6.4, 3, 0.5), cf * CFrame.new(0, 3.2, -0.5), props.Wood)
	Kit.blocks(G, model, cf, {
		{ 0, 4.7, -0.5, 7.4, 0.45, 0.8, dark },
		{ 0, 1.25, -0.5, 7.4, 0.45, 0.8, dark },
		{ -3.45, 1.7, -0.5, 0.5, 3, 0.8, dark },
		{ 3.45, 1.7, -0.5, 0.5, 3, 0.8, dark },
		{ -2.6, 5, 0, 1.1, 0.3, 1.1, dark },
		{ 2.6, 5, 0, 1.1, 0.3, 1.1, dark },
	}, Kit.DECOR)
	model.PrimaryPart = board
end

function HubPlot.build(plots: Instance, index: number, ctx: any)
	local World, Layout, G = ctx.World, ctx.Layout, ctx.Geometry
	local cfg = World.Hub
	local props = ctx.Biomes.Props
	local ps = cfg.PlotSize
	local half = ps / 2
	local x = Layout.plotX(index, cfg.PlotCount, cfg.PlotSpacing)
	local cf = CFrame.new(x, cfg.FloorY, cfg.PlotFrontZ + half) -- -Z local = portillon, vers le canyon

	local plot = G.model(plots, `Plot_{index}`)
	plot:SetAttribute("PlotIndex", index)
	-- Repère du plot (dessus au niveau du sol) : on marche sur les dalles du lobby
	local floor = G.box(plot, "Floor", Vector3.new(ps, 0.2, ps), cf * CFrame.new(0, -0.1, 0), props.Stone, GHOST)
	plot.PrimaryPart = floor
	fence(plot, cf, ctx)

	-- Panneau d'amélioration du mannequin, à droite du portillon, un peu tourné vers l'entrée, à côté de son coin
	-- d'entraînement. Aucun repère pour les animaux : ils se promènent où ils veulent dans la clôture
	local signZ = -half - cfg.SignGap
	local turn = math.rad(cfg.SignTurnDegrees)
	signpost(plot, "DummySign", cf * CFrame.new(cfg.SignOffsetX, 0, signZ) * CFrame.Angles(0, turn, 0), ctx)

	-- Centre du cercle d'entraînement (repère invisible, dessous au niveau du sol). Le cercle, le
	-- mannequin et son socle sont posés par TrainingService quand le plot a un propriétaire.
	local spot = cfg.DummySpot
	local anchor =
		G.box(plot, "DummySpot", Vector3.one, cf * CFrame.new(spot.X, 0.5, -half - spot.Front), props.Stone, GHOST)
	anchor:SetAttribute("PlotIndex", index)
end

return HubPlot
