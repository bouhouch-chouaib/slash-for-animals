--!strict
-- Panneaux des murs latéraux du hub (doc 03 §5) : 3 classements à cadre doré sur le mur droit,
-- panneau d'événement en bois sur le mur gauche. Leur contenu arrive après la V0 : seuls les titres
-- sont écrits. Les noms Leaderboard_n, EventBoard, Frame, Panel sont gardés pour ces étapes.

local HubBoards = {}

function HubBoards.build(boards: Instance, ctx: any)
	local G, Kit, props = ctx.Geometry, ctx.Kit, ctx.Biomes.Props
	local cfg = ctx.World.Hub
	local F, hw = cfg.FloorY, cfg.Width / 2

	-- Classements : repère au pied du mur droit, -Z local = vers le hub
	local lb = cfg.Leaderboards
	local w, h, bottom = lb.Width, lb.Height, lb.Bottom
	local gold, goldDark = props.Energy, Kit.shade(props.Energy, -0.2)
	local headers = {
		{ Key = "World.TopCash", Color = props.Green },
		{ Key = "World.TopRange", Color = props.SellRed },
		{ Key = "World.TopCatch", Color = props.Purple },
	}
	for n = 1, lb.Count do
		local foot = Vector3.new(hw, F, lb.FirstZ + (n - 1) * lb.Spacing)
		local cf = CFrame.lookAt(foot, foot - Vector3.xAxis)
		local header = headers[(n - 1) % #headers + 1]
		local board = G.model(boards, `Leaderboard_{n}`)
		local rowsBottom, rowsTop = bottom + 1.3, bottom + h - 4
		local rowCount = 7
		local rowStep = (rowsTop - rowsBottom) / rowCount
		local list = {
			{ -(w / 2 - 1.6), 0, -0.7, 1.2, bottom, 1.2, props.WoodDark }, -- pieds
			{ w / 2 - 1.6, 0, -0.7, 1.2, bottom, 1.2, props.WoodDark },
			{ 0, bottom, -0.6, w, h, 1.2, gold, "Frame" },
			{ 0, bottom + 0.5, -1.25, w - 1, h - 1, 0.2, goldDark },
			{ 0, bottom + h, -0.6, w * 0.4, 0.8, 1.2, gold }, -- fronton
			{ 0, bottom + h + 0.8, -0.6, w * 0.18, 0.7, 1.2, Kit.shade(gold, 0.2) },
		}
		for k = 0, rowCount - 1 do
			table.insert(list, {
				0,
				rowsBottom + k * rowStep + 0.1,
				-1.72,
				w - 2.6,
				rowStep - 0.25,
				0.12,
				if k % 2 == 0 then props.BlueDark else Kit.shade(props.BlueDark, -0.18),
			})
		end
		Kit.blocks(G, board, cf, list, Kit.DECOR)
		board.PrimaryPart = G.box(
			board,
			"Panel",
			Vector3.new(w - 1.6, h - 1.6, 0.3),
			cf * CFrame.new(0, bottom + h / 2, -1.5),
			props.Ink
		)
		local title = G.box(
			board,
			"Header",
			Vector3.new(w - 2.6, 2.2, 0.2),
			cf * CFrame.new(0, bottom + h - 2.3, -1.75),
			header.Color,
			Kit.DECOR
		)
		G.label(title, Enum.NormalId.Front, header.Key, ctx.text(header.Key), props)
	end

	-- Panneau d'événement : repère au pied du mur gauche, -Z local = vers le hub
	local eb = cfg.EventBoard
	local ew, eh, eBottom = eb.Width, eb.Height, eb.Bottom
	local foot = Vector3.new(-hw, F, eb.Z)
	local cf = CFrame.lookAt(foot, foot + Vector3.xAxis)
	local eventBoard = G.model(boards, "EventBoard")
	local dark = props.WoodDark
	local list = {
		{ -(ew / 2 + 0.2), 0, -1.6, 2.6, 1, 2.6, props.Stone }, -- socles
		{ ew / 2 + 0.2, 0, -1.6, 2.6, 1, 2.6, props.Stone },
		{ -(ew / 2 + 0.2), 1, -1.6, 2, eBottom + eh, 2, dark }, -- poteaux
		{ ew / 2 + 0.2, 1, -1.6, 2, eBottom + eh, 2, dark },
		{ 0, eBottom + eh + 1, -2.4, ew + 6, 0.8, 5.6, Kit.shade(props.SellRed, -0.14) }, -- toit en gradins
		{ 0, eBottom + eh + 1.8, -1.9, ew + 4, 0.8, 4.2, props.SellRed },
		{ 0, eBottom + eh + 2.6, -1.4, ew + 2, 0.8, 2.8, Kit.shade(props.SellRed, 0.12) },
		{ 0, eBottom, -0.5, ew, eh, 1, Kit.shade(dark, -0.1), "Frame" },
	}
	local plankCount = 6
	local plankHeight = eh / plankCount
	for k = 0, plankCount - 1 do
		table.insert(list, {
			0,
			eBottom + k * plankHeight + 0.08,
			-1.08,
			ew - 3.8,
			plankHeight - 0.16,
			0.18,
			Kit.shade(props.Wood, if k % 2 == 0 then -0.04 else 0.1),
		})
	end
	Kit.blocks(G, eventBoard, cf, list, Kit.DECOR)
	-- Bandeau du titre, puis l'affiche
	local banner = G.box(
		eventBoard,
		"Banner",
		Vector3.new(ew * 0.6, 3.4, 0.4),
		cf * CFrame.new(0, eBottom + eh - 2.6, -1.4),
		props.SellRed,
		Kit.DECOR
	)
	G.label(banner, Enum.NormalId.Front, "World.Events", ctx.text("World.Events"), props)
	local panel = G.box(
		eventBoard,
		"Panel",
		Vector3.new(ew - 8, eh - 8, 0.3),
		cf * CFrame.new(0, eBottom + (eh - 5) / 2 + 0.6, -1.35),
		props.Ink
	)
	eventBoard.PrimaryPart = panel
	G.label(panel, Enum.NormalId.Front, "World.EventsSoon", ctx.text("World.EventsSoon"), props)
end

return HubBoards
