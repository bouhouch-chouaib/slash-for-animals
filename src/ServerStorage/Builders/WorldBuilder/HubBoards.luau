--!strict
-- Panneaux des murs latéraux du hub (doc 03 §5) : 3 classements à cadre doré sur le mur droit (Config/Leaderboards),
-- panneau d'événement en bois sur le mur gauche. Les noms Leaderboard_n, EventBoard, Header, Panel sont lus par le
-- client, qui y pose son UI.

local BoardEmblems = require(script.Parent.BoardEmblems)

local HubBoards = {}

function HubBoards.build(boards: Instance, ctx: any)
	local G, Kit, props = ctx.Geometry, ctx.Kit, ctx.Biomes.Props
	local cfg = ctx.World.Hub
	local F, hw = cfg.FloorY, cfg.Width / 2

	-- Classements : repère au pied du mur droit, -Z local = vers le hub. Une estrade de pierre commune, un poteau à
	-- lanterne entre les panneaux comme au tableau d'événements, et par panneau un cadre d'or, un bandeau à sa
	-- couleur et son emblème. Le bandeau et l'affiche sont dessinés par le client (LeaderboardController)
	local lb = cfg.Leaderboards
	local gold, goldDark, goldLight = props.Energy, Kit.shade(props.Energy, -0.24), Kit.shade(props.Energy, 0.3)
	local middle = Vector3.new(hw, F, lb.FirstZ + (lb.Count - 1) * lb.Spacing / 2)
	local row = CFrame.lookAt(middle, middle - Vector3.xAxis)
	local dais = G.model(boards, "LeaderboardDais")
	local length = (lb.Count - 1) * lb.Spacing + lb.Width + lb.Post.Base
	local base = {
		{ 0, 0, -lb.Dais.Depth / 2, length, lb.Dais.Height, lb.Dais.Depth, props.Stone },
		{ 0, 0, -lb.Dais.Depth - 0.4, length + 0.8, lb.Dais.Height / 2, 0.8, Kit.shade(props.Stone, -0.22) },
	}
	local dark = props.WoodDark
	for n = 0, lb.Count do
		local x = (n - lb.Count / 2) * lb.Spacing
		local z, y, post = -lb.Post.Z, lb.Dais.Height, lb.Post
		table.insert(base, { x, y, z, post.Base, 0.9, post.Base, Kit.shade(props.Stone, -0.12) })
		table.insert(base, { x, y + 0.9, z, post.Width, post.Height, post.Width, dark })
		table.insert(base, { x, y + 0.9, z, post.Width + 0.4, 0.5, post.Width + 0.4, gold })
		table.insert(base, { x, y + post.Height, z, post.Width + 0.4, 0.5, post.Width + 0.4, gold })
		-- Lanterne posée au sommet
		local top = y + post.Height + 0.9
		table.insert(base, { x, top, z, 1.7, 0.3, 1.7, props.Ink })
		table.insert(base, { x, top + 0.3, z, 1.2, 1.4, 1.2, "#FF9430", "Lantern", Kit.NEON })
		table.insert(base, { x, top + 1.7, z, 1.7, 0.4, 1.7, props.Ink })
		table.insert(base, { x, top + 2.1, z, 0.9, 0.4, 0.9, gold })
	end
	Kit.blocks(G, dais, row, base, Kit.SOFT)

	local w, screenSize, head, frame = lb.Width, lb.Screen, lb.Header, lb.Frame
	for n = 1, lb.Count do
		local look = ctx.Leaderboards.List[n]
		local fill = look.Fill
		local foot = Vector3.new(hw, F + lb.Dais.Height, lb.FirstZ + (n - 1) * lb.Spacing)
		local cf = CFrame.lookAt(foot, foot - Vector3.xAxis)
		local board = G.model(boards, `Leaderboard_{n}`)
		local h = screenSize.Height + frame * 2
		local side, shelf = w / 2 - frame / 2, h + head.Height - head.Over
		local list = {
			{ 0, 0, -0.6, w, h, 1.2, goldDark, "Frame" },
			-- Cadre épais : l'affiche est à peine en retrait, pour rester entière vue d'en bas
			{ -side, 0, -0.9, frame, h, 1.8, gold },
			{ side, 0, -0.9, frame, h, 1.8, gold },
			{ 0, 0, -0.9, w - frame * 2, frame, 1.8, gold },
			{ 0, h - frame, -0.9, w - frame * 2, frame, 1.8, gold },
			-- Bandeau : liseré d'or derrière, plaque à la couleur du panneau devant
			{ 0, h - head.Over - 0.4, -1.7, head.Width + 0.8, head.Height + 0.8, 1.8, goldDark },
			-- Gradins qui portent l'emblème
			{ 0, shelf + 0.4, -1.5, w * 0.62, 0.6, 2, gold },
			{ 0, shelf + 1, -1.5, w * 0.48, 0.5, 2, goldLight },
		}
		for _, x in { -side, side } do
			table.insert(list, { x, -0.1, -1.05, frame + 0.5, frame + 0.5, 2.3, Kit.shade(fill, -0.15) }) -- pieds
			table.insert(list, { x, h * 0.45, -1, frame + 0.3, 1.1, 2, goldLight }) -- bagues
		end
		Kit.blocks(G, board, cf, list, Kit.SOFT)
		BoardEmblems.build(board, look.Id, cf * CFrame.new(0, shelf + 1.5 + lb.Emblem.Outline, -1.5), lb.Emblem, ctx)
		local panel = G.box(
			board,
			"Panel",
			Vector3.new(screenSize.Width, screenSize.Height, 0.3),
			cf * CFrame.new(0, frame + screenSize.Height / 2, -1.5),
			props.Ink
		)
		board.PrimaryPart = panel
		local title = G.box(
			board,
			"Header",
			Vector3.new(head.Width, head.Height, 0.5),
			cf * CFrame.new(0, h - head.Over + head.Height / 2, -2.8),
			fill,
			Kit.DECOR
		)
		G.label(title, Enum.NormalId.Front, look.Title, ctx.text(look.Title), props, ctx.Theme.Fonts.Shop)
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
	local red, white = props.SellRed, props.WarmWhite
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
