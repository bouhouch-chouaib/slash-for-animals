--!strict
-- Modèles qui doivent apparaître en couleurs dès la première image : même téléchargée, la texture d'un modèle récent reste
-- grise jusqu'à deux secondes la première fois qu'on le dessine. On les dessine donc une fois d'avance, minuscules, tout
-- en bas de l'écran (Config/Loading.Warmup).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Loading = require(ReplicatedStorage.Config.Loading)
local Preloader = require(ReplicatedStorage.Shared.Preloader)

local Warmup = {}

local function copyOf(source: Model): Model
	local cfg = Loading.Warmup
	local copy = source:Clone()
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	copy:ScaleTo(copy:GetScale() * cfg.Height / math.max(copy:GetExtentsSize().Y, 0.1))
	return copy
end

-- Dessine `models` d'avance, une fois `tickets` chargés. Rend la main tout de suite
function Warmup.show(models: { any }, tickets: { Preloader.Ticket })
	task.spawn(function()
		local cfg = Loading.Warmup
		for _, ticket in tickets do
			while not ticket.Done do
				task.wait(Loading.PollSeconds)
			end
		end
		local folder = Instance.new("Folder")
		folder.Name = "Warmup"
		folder.Parent = Workspace
		local copies: { Model } = {}
		local connection = RunService.RenderStepped:Connect(function()
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local low = -math.tan(math.rad(camera.FieldOfView / 2)) * cfg.Away * cfg.Low
			for index, copy in copies do
				local x = (index - #models / 2) * cfg.Height * 2
				copy:PivotTo(camera.CFrame * CFrame.new(x, low, -cfg.Away))
			end
		end)
		for _, model in models do
			if typeof(model) == "Instance" and model:IsA("Model") then
				local copy = copyOf(model)
				copy.Parent = folder
				table.insert(copies, copy)
				task.wait() -- un par image : aucun à-coup
			end
		end
		task.wait(cfg.Seconds)
		connection:Disconnect()
		folder:Destroy()
	end)
end

return Warmup
