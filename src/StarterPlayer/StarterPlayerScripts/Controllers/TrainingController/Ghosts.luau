--!strict
-- Silhouettes de la couleur de la lame laissées derrière lui par une ruée ou un salto (Config/Choreo.Ghosts) :
-- le corps copié là où il était, qui s'efface. Copies gardées en réserve : une par silhouette, créée la
-- première fois. Coupées quand l'appareil peine (MinFps). Local au joueur.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)

type Ghost = { Parts: { BasePart }, At: { CFrame }, Age: number, Busy: boolean, Shown: boolean }

export type Handle = {
	Dash: (self: Handle, count: number) -> (), -- les `count` prochaines, une toutes les Every s
	Destroy: (self: Handle) -> (),
}

local AWAY = CFrame.new(0, -500, 0)

local Ghosts = {}

-- Parties visibles du corps : membres et tête, sans la racine
local function bodyParts(character: Model): { BasePart }
	local parts: { BasePart } = {}
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" then
			table.insert(parts, child)
		end
	end
	return parts
end

function Ghosts.attach(character: Model, color: Color3): Handle
	local cfg = Choreo.Ghosts
	local sources = bodyParts(character)
	local folder = Instance.new("Folder")
	folder.Name = "TrainGhosts"
	folder.Parent = Workspace

	local pool: { Ghost } = {}
	local wanted, nextAt = 0, 0
	local frame = 1 / 60 -- durée moyenne d'une image

	local function make(): Ghost
		local parts: { BasePart } = {}
		for _, source in sources do
			local copy = source:Clone()
			copy:ClearAllChildren()
			-- La tête de Roblox est une Part avec un SpecialMesh : on le garde, sans visage
			local mesh = source:FindFirstChildWhichIsA("DataModelMesh")
			if mesh then
				mesh:Clone().Parent = copy
			end
			if copy:IsA("MeshPart") then
				copy.TextureID = ""
			end
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanQuery = false
			copy.CanTouch = false
			copy.CastShadow = false
			copy.Material = Enum.Material.Neon
			copy.Color = color
			copy.CFrame = AWAY
			copy.Parent = folder
			table.insert(parts, copy)
		end
		return { Parts = parts, At = {}, Age = 0, Busy = false, Shown = false }
	end

	local function free(): Ghost?
		for _, ghost in pool do
			if not ghost.Busy then
				return ghost
			end
		end
		if #pool >= cfg.Pool then
			return nil
		end
		local ghost = make()
		table.insert(pool, ghost)
		return ghost
	end

	local connection = RunService.RenderStepped:Connect(function(dt: number)
		frame += (dt - frame) * 0.1
		for _, ghost in pool do
			if ghost.Busy then
				ghost.Age += dt
				local u = (ghost.Age - cfg.Delay) / cfg.Seconds
				if u >= 0 and not ghost.Shown then
					-- Le corps est-il parti ? Sinon elle le couvrirait
					if (sources[1].Position - ghost.At[1].Position).Magnitude < cfg.MinGap then
						ghost.Busy = false
						continue
					end
					ghost.Shown = true
					for index, part in ghost.Parts do
						part.CFrame = ghost.At[index]
					end
				end
				if u >= 1 then
					ghost.Busy, ghost.Shown = false, false
					for _, part in ghost.Parts do
						part.CFrame = AWAY
					end
				elseif ghost.Shown then
					local clear = cfg.Transparency + (1 - cfg.Transparency) * u
					for _, part in ghost.Parts do
						part.Transparency = clear
					end
				end
			end
		end
		local now = os.clock()
		if wanted <= 0 or now < nextAt then
			return
		end
		wanted -= 1
		nextAt = now + cfg.Every
		local ghost = free()
		if not ghost then
			return
		end
		ghost.Busy = true
		ghost.Age = 0
		for index, source in sources do
			ghost.At[index] = source.CFrame
		end
	end)

	local handle = {} :: Handle
	function handle:Dash(count: number)
		if frame > 1 / cfg.MinFps or GuiService.ReducedMotionEnabled then
			return
		end
		wanted = math.max(wanted, count)
	end
	function handle:Destroy()
		connection:Disconnect()
		folder:Destroy()
	end
	return handle
end

return Ghosts
