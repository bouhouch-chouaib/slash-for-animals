--!strict
-- Un plot du hub (doc 03 §5) : la base de niveau 1 (PlotBases ; PlotService met celle du joueur) et deux panneaux
-- encadrés tournés vers l'entrée : le mannequin d'un côté du portillon, la base de l'autre. Le sol est celui du
-- lobby : le Floor et le point du mannequin sont des repères invisibles (pas de dalles ni de socles).
-- Les noms Plot_i, Floor, Base, DummySign, BaseSign, Board, DummySpot sont lus par les
-- services (PlotService, TrainingService) et les contrôleurs : ne pas les renommer sans eux.

local PlotBases = require(script.Parent.PlotBases)

local HubPlot = {}

local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

-- Panneau en bois encadré, planté devant la clôture (texte et prix : TrainingController/Signs, BaseController)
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
	local base = PlotBases.build(1, cf, {
		Geometry = G,
		Kit = ctx.Kit,
		World = World,
		Colors = ctx.PlotBases.Colors,
		Props = props,
		Levels = ctx.Plot.Levels,
	})
	base.Parent = plot

	-- Panneau d'amélioration du mannequin, à droite du portillon, un peu tourné vers l'entrée, à côté de son coin
	-- d'entraînement. Aucun repère pour les animaux : ils se promènent où ils veulent dans la clôture
	local signZ = -half - cfg.SignGap
	local turn = math.rad(cfg.SignTurnDegrees)
	signpost(plot, "DummySign", cf * CFrame.new(cfg.SignOffsetX, 0, signZ) * CFrame.Angles(0, turn, 0), ctx)
	-- Panneau d'amélioration de la base, de l'autre côté : à droite quand on regarde sa base
	signpost(plot, "BaseSign", cf * CFrame.new(-cfg.SignOffsetX, 0, signZ) * CFrame.Angles(0, -turn, 0), ctx)

	-- Centre du cercle d'entraînement (repère invisible, dessous au niveau du sol). Le cercle, le
	-- mannequin et son socle sont posés par TrainingService quand le plot a un propriétaire.
	local spot = cfg.DummySpot
	local anchor =
		G.box(plot, "DummySpot", Vector3.one, cf * CFrame.new(spot.X, 0.5, -half - spot.Front), props.Stone, GHOST)
	anchor:SetAttribute("PlotIndex", index)
end

return HubPlot
