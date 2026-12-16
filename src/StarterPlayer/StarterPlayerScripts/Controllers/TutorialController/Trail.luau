--!strict
-- Chemin de flèches du tutoriel : des triangles jaunes cernés de brun, à plat sur le sol, qui glissent vers le but
-- (Config/Tutorial.Trail, calculs dans Shared/TutorialMath). Un triangle = deux coins couchés, et deux autres un peu
-- plus grands dessous pour le bord. Les flèches sont gardées et déplacées, jamais recréées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local TutorialMath = require(ReplicatedStorage.Shared.TutorialMath)

type Piece = { Part: WedgePart, Size: Vector3, At: CFrame } -- à sa taille normale, dans le repère de la flèche
type Arrow = { Pieces: { Piece }, Scale: number }

export type Trail = {
	-- Pose les flèches le long de `points`. `place` donne le point du sol du monde et le sens de la marche.
	Show: (self: Trail, points: { { x: number, z: number } }, place: (x: number, z: number) -> Vector3) -> (),
	Hide: (self: Trail) -> (),
}

local PARKED = CFrame.new(0, 4000, 0) -- flèches qui ne servent pas en ce moment

local Trail = {}

-- Les deux moitiés d'un triangle de cette base et de cette longueur, pointe vers -Z
local function halves(width: number, length: number, lift: number, shift: number, color: string, parent: Instance)
	local cfg = Tutorial.Trail
	local pieces: { Piece } = {}
	for _, side in { 1, -1 } do
		local part = Instance.new("WedgePart")
		part.Name = "Arrow"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = Color3.fromHex(color)
		part.Size = Vector3.new(cfg.Thick, width / 2, length)
		part.CFrame = PARKED
		part.Parent = parent
		-- Le coin est couché : son épaisseur (X) devient la hauteur, sa montée (Y) part vers le côté
		local at = CFrame.fromMatrix(
			Vector3.new(side * width / 4, lift, shift),
			Vector3.yAxis * -side,
			Vector3.xAxis * side,
			Vector3.zAxis
		)
		table.insert(pieces, { Part = part, Size = part.Size, At = at })
	end
	return pieces
end

function Trail.new(): Trail
	local cfg = Tutorial.Trail
	local folder = Instance.new("Folder")
	folder.Name = "TutorialTrail"
	folder.Parent = Workspace

	-- Le bord : le même triangle, agrandi autour du centre de son cercle inscrit
	local slope = math.sqrt((cfg.Width / 2) ^ 2 + cfg.Length ^ 2)
	local inner = cfg.Width * cfg.Length / (cfg.Width + 2 * slope)
	local grow = 1 + cfg.Border / inner
	local shift = (cfg.Length / 2 - inner) * (1 - grow)

	local arrows: { Arrow } = {}
	local shown = 0

	local function make(): Arrow
		local pieces = halves(cfg.Width, cfg.Length, cfg.Thick * 0.6, 0, cfg.Color, folder)
		for _, piece in halves(cfg.Width * grow, cfg.Length * grow, 0, shift, cfg.Edge, folder) do
			table.insert(pieces, piece)
		end
		return { Pieces = pieces, Scale = 1 }
	end

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local trail = {} :: Trail

	function trail:Show(points: { { x: number, z: number } }, place: (x: number, z: number) -> Vector3)
		table.clear(parts)
		table.clear(frames)
		local length = TutorialMath.length(points)
		local distances = TutorialMath.arrows(length, os.clock(), cfg)
		for index, distance in distances do
			local arrow = arrows[index]
			if not arrow then
				arrow = make()
				arrows[index] = arrow
			end
			local at, way = TutorialMath.along(points, distance)
			local ground = place(at.x, at.z)
			local toward = place(at.x + way.x, at.z + way.z) - ground
			local frame = CFrame.lookAlong(
				ground + Vector3.yAxis * cfg.Lift,
				Vector3.new(toward.X, 0, toward.Z) + Vector3.zAxis * -1e-4
			)
			-- Elles naissent aux pieds du joueur et fondent en arrivant au but
			local left = math.min(distance - cfg.Start, length - cfg.Stop - distance)
			local scale = math.clamp(left / cfg.Fade + 0.35, 0.35, 1)
			local resize = math.abs(scale - arrow.Scale) > 0.01
			if resize then
				arrow.Scale = scale
			end
			for _, piece in arrow.Pieces do
				if resize then
					piece.Part.Size = Vector3.new(piece.Size.X, piece.Size.Y * scale, piece.Size.Z * scale)
				end
				local offset = piece.At.Position
				table.insert(parts, piece.Part)
				table.insert(
					frames,
					frame * CFrame.new(offset.X * arrow.Scale, offset.Y, offset.Z * arrow.Scale) * piece.At.Rotation
				)
			end
		end
		for index = #distances + 1, shown do
			for _, piece in arrows[index].Pieces do
				table.insert(parts, piece.Part)
				table.insert(frames, PARKED)
			end
		end
		shown = #distances
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end

	function trail:Hide()
		for index = 1, shown do
			for _, piece in arrows[index].Pieces do
				piece.Part.CFrame = PARKED
			end
		end
		shown = 0
	end

	return trail
end

return Trail
