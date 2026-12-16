--!strict
-- Panneaux des murs latéraux du hub (doc 03 §5) : 3 classements à cadre doré sur le mur droit,
-- panneau d'événement en bois sur le mur gauche. Des classements, seuls les titres sont écrits. Les noms
-- Leaderboard_n, EventBoard, Frame, Panel sont gardés : le client y pose son UI.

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

	-- Panneau d'événement : repère au pied du mur gauche, -Z local = vers le hub. Cadre de bois à liseré d'or, toile
	-- rayée comme celle des stands, et un nuage d'orage sur le toit : on sait de loin qu'il parle de météo.
	-- L'affiche elle-même est dessinée par le client (WeatherController/EventBoard)
	local eb = cfg.EventBoard
	local ew, eh, eBottom = eb.Width, eb.Height, eb.Bottom
	local screen, sign = eb.Screen, eb.Sign
	local foot = Vector3.new(-hw, F, eb.Z)
	local cf = CFrame.lookAt(foot, foot + Vector3.xAxis)
	local eventBoard = G.model(boards, "EventBoard")
	local dark, red, white = props.WoodDark, props.SellRed, props.WarmWhite
	local top = eBottom + eh
	local list = {
		{ 0, eBottom, -0.5, ew, eh, 1, Kit.shade(dark, -0.1), "Frame" },
		-- Liseré d'or derrière l'affiche et la pancarte
		{ 0, eBottom + screen.Y - 0.5, -1.1, screen.Width + 1, screen.Height + 1, 0.3, gold },
		{ 0, eBottom + sign.Y - 0.4, -1.5, sign.Width + 0.8, sign.Height + 0.8, 0.5, gold },
	}
	for side = -1, 1, 2 do
		local x = side * (ew / 2 + 0.2)
		table.insert(list, { x, 0, -1.6, 3, 1, 3, props.Stone }) -- socle
		table.insert(list, { x, 1, -1.6, 2, top, 2, dark }) -- poteau
		table.insert(list, { x, 1, -1.6, 2.4, 0.6, 2.4, gold }) -- bagues
		table.insert(list, { x, top - 1.2, -1.6, 2.4, 0.6, 2.4, gold })
		-- Lanterne pendue au poteau
		table.insert(list, { x, top - 4, -3.1, 0.4, 0.4, 1.4, Kit.shade(dark, -0.2) })
		table.insert(list, { x, top - 4.6, -3.6, 1.4, 0.4, 1.4, props.Ink })
		table.insert(list, { x, top - 6, -3.6, 1, 1.4, 1, "#FF9430", "Lantern", Kit.NEON })
		table.insert(list, { x, top - 6.3, -3.6, 1.4, 0.3, 1.4, props.Ink })
	end
	-- Toile : trois gradins et un bord en dents, une bande sur deux plus longue
	local stripe = (ew + 6) / eb.Stripes
	for k = 1, eb.Stripes do
		local x = -(ew + 6) / 2 + (k - 0.5) * stripe
		local tone = if k % 2 == 1 then red else white
		for step = 0, 2 do
			table.insert(list, { x, top + 1 + step * 0.8, -4.3 + step * 1.6, stripe, 0.8, 1.8, tone })
		end
		local drop = if k % 2 == 1 then 1.5 else 1
		table.insert(list, { x, top + 1.4 - drop, -5.3, stripe, drop, 0.4, tone })
	end
	-- Nuage d'orage sur le toit, son éclair devant
	local roof = top + 3.4
	for _, b in
		{
			{ 0, 0, 13, 2.4, 2.6, white },
			{ -1.6, 2.4, 8.4, 1.8, 2.4, white },
			{ -2.4, 4.2, 4.4, 1.2, 2.2, white },
			{ 3.6, 2.4, 3, 1, 2.2, white },
		}
	do
		table.insert(list, { b[1], roof + b[2], -2, b[3], b[4], b[5], b[6] })
	end
	for _, b in { { 1.6, 2.2, 1.6, 1.4 }, { 0.8, 1.4, 2.4, 0.9 }, { 1.2, 0.5, 1, 1 }, { 0.4, -0.6, 1, 1.2 } } do
		table.insert(list, { b[1], roof + b[2], -3.6, b[3], b[4], 0.6, gold })
	end
	Kit.blocks(G, eventBoard, cf, list, Kit.DECOR)
	local banner = G.box(
		eventBoard,
		"Banner",
		Vector3.new(sign.Width, sign.Height, 0.4),
		cf * CFrame.new(0, eBottom + sign.Y + sign.Height / 2, -1.8),
		red,
		Kit.DECOR
	)
	-- Même police que « Sell » et « Blade Shop »
	local font = ctx.Theme.Fonts.Shop
	G.label(banner, Enum.NormalId.Front, "World.Events", ctx.text("World.Events"), props, font)
	local panel = G.box(
		eventBoard,
		"Panel",
		Vector3.new(screen.Width, screen.Height, 0.3),
		cf * CFrame.new(0, eBottom + screen.Y + screen.Height / 2, -1.3),
		props.Ink
	)
	eventBoard.PrimaryPart = panel
end

return HubBoards
