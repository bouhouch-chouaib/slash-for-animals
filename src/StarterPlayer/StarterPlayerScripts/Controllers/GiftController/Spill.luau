--!strict
-- Les sucres d'orge d'un cadeau tranché (Config/Gifts.Spill) : ils jaillissent, rebondissent et attendent au sol ; marcher
-- dessus les ramasse, chacun une note plus haut que le précédent. Le serveur les a déjà donnés : ici, seulement le plaisir
-- de les prendre. Ce qui reste vient au joueur tout seul, et tout est compté d'un coup si une scène commence.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Gifts = require(ReplicatedStorage.Config.Gifts)
local Theme = require(ReplicatedStorage.Config.Theme)
local Blocks = require(ReplicatedStorage.Shared.Blocks)
local GiftMath = require(ReplicatedStorage.Shared.GiftMath)
local SoundController = require(script.Parent.Parent.SoundController)
local Fx = require(script.Parent.Parent.ThrowController.Fx)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

type Item = {
	Root: BasePart,
	Whole: Instance, -- ce qu'on détruit
	Cane: boolean,
	From: Vector3,
	To: Vector3,
	StartsAt: number,
	Seconds: number,
	Up: number,
	Phase: number,
	Landed: boolean,
	Pull: { At: number, From: Vector3 }?,
}
type Batch = { Items: { Item }, Total: number, Left: number, EndsAt: number, OnPick: (count: number) -> () }

local FLAT = Vector3.new(1, 0, 1)
local DROP_GAP, BIT_GAP = 0.05, 0.04 -- pas deux petits bruits en même temps
local HEIGHT = 9 -- écart de hauteur au plus pour ramasser

local localPlayer = Players.LocalPlayer
local cfg = Gifts.Spill

local Spill = {}

local batches: { Batch } = {}
local connection: RBXScriptConnection? = nil
local mold: Model? = nil
local lastDrop, lastBit = 0, 0

local function between(pair: { number }): number
	return pair[1] + (pair[2] - pair[1]) * math.random()
end

local function ghost(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

local function cane(): (BasePart, Instance)
	local model = mold
	if not model then
		model = Blocks.build("Cane", Gifts.Cane, CFrame.identity, { CanCollide = false })
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				ghost(part)
			end
		end
		mold = model
	end
	local copy = (model :: Model):Clone()
	return copy.PrimaryPart :: BasePart, copy
end

local function bit(index: number): (BasePart, Instance)
	local part = Instance.new("Part")
	part.Name = "CandyBit"
	part.Size = Vector3.one * cfg.BitSize
	part.Color = Color3.fromHex(cfg.BitColors[(index - 1) % #cfg.BitColors + 1])
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CastShadow = false
	ghost(part)
	return part, part
end

-- Texte qui monte puis rétrécit. `icon` : avec le dessin du sucre d'orge
local function float(at: Vector3, text: string, size: number, seconds: number, rise: number, icon: boolean)
	local spot = Instance.new("Attachment")
	spot.WorldPosition = at
	spot.Parent = Workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(size * 5, size * 1.6)
	gui.AlwaysOnTop = true
	gui.Adornee = spot
	gui.ResetOnSpawn = false
	local group = UIKit.frame(gui, "Group", UDim2.fromScale(1, 1))
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = group
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.5)
	local label = UIKit.chunkyLabel({
		Name = "Text",
		Text = text,
		TextSize = size,
		Color = if icon then "#FFFFFF" else Theme.Colors.Candy,
		Size = UDim2.fromScale(1, 1),
		XAlign = if icon then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		Parent = group,
	})
	if icon then
		label.Position = UDim2.new(0.5, size * 0.05, 0, 0)
		local image = Icons.build("Candy", size * 1.4)
		image.AnchorPoint = Vector2.new(1, 0.5)
		image.Position = UDim2.new(0.5, -size * 0.15, 0.5, 0)
		image.Parent = group
	end
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	UIKit.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	TweenService:Create(spot, TweenInfo.new(seconds, Enum.EasingStyle.Quad), {
		WorldPosition = at + Vector3.new(0, rise, 0),
	}):Play()
	task.delay(seconds * 0.7, function()
		UIKit.tween(scale, seconds * 0.3, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	task.delay(seconds, function()
		gui:Destroy()
		spot:Destroy()
	end)
end

-- Un sucre d'orge entre dans la poche du joueur
local function take(batch: Batch, item: Item, at: Vector3, now: number)
	if not item.Cane then
		if now - lastBit > BIT_GAP then
			lastBit = now
			SoundController:Play("candy_bit")
		end
		return
	end
	batch.Left -= 1
	batch.OnPick(1)
	SoundController:Play("candy_pick", nil, GiftMath.note(batch.Total - batch.Left, cfg.Notes, cfg.Octaves))
	Fx.burst(at, Color3.fromHex(cfg.BitColors[batch.Left % 2 + 1]), 3, 0.24)
	float(at + Vector3.new(0, 1.4, 0), "+1", cfg.Popup.Text, cfg.Popup.Seconds, cfg.Popup.Rise, false)
	if batch.Left == 0 then
		local total = cfg.Total
		SoundController:Play("candy_all")
		float(at + Vector3.new(0, total.Up, 0), `+{batch.Total}`, total.Text, total.Seconds, 1.4, true)
	end
end

-- Tout ce qui reste est compté, sans spectacle
local function close(batch: Batch)
	for _, item in batch.Items do
		item.Whole:Destroy()
	end
	table.clear(batch.Items)
	if batch.Left > 0 then
		batch.OnPick(batch.Left)
		batch.Left = 0
	end
end

-- Place un bonbon à cette heure
local function place(item: Item, now: number)
	local since = now - item.StartsAt
	local rest = item.To
	if since < item.Seconds then
		local u = since / item.Seconds
		local at = item.From:Lerp(rest, u) + Vector3.new(0, 4 * u * (1 - u) * item.Up, 0)
		item.Root.CFrame = CFrame.new(at) * CFrame.Angles(since * 9 + item.Phase, since * 6, since * 7)
		return
	end
	if not item.Landed then
		item.Landed = true
		if now - lastDrop > DROP_GAP then
			lastDrop = now
			SoundController:Play("candy_drop")
		end
	end
	local u = (since - item.Seconds) / cfg.Bounce.Seconds
	local hop = if u < 1 then 4 * u * (1 - u) * cfg.Bounce.Height else 0
	if not item.Cane then
		item.Root.CFrame = CFrame.new(rest + Vector3.new(0, hop, 0)) * CFrame.Angles(0, item.Phase, 0)
		return
	end
	local bob = (1 - math.cos((since - item.Seconds) / cfg.Bob.Seconds * 2 * math.pi)) * cfg.Bob.Height / 2
	item.Root.CFrame = CFrame.new(rest + Vector3.new(0, hop + bob, 0))
		* CFrame.Angles(0, math.rad(cfg.Turn) * since + item.Phase, 0)
		* CFrame.Angles(0, 0, math.rad(cfg.Tilt))
end

local function step()
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local body = if root and root:IsA("BasePart") then root.Position else nil
	for index = #batches, 1, -1 do
		local batch = batches[index]
		if not camera or camera.CameraType == Enum.CameraType.Scriptable or not body then
			close(batch)
		end
		local late = 0 -- rang de ceux qui viennent tout seuls
		for number = #batch.Items, 1, -1 do
			local item = batch.Items[number]
			if now < item.StartsAt then
				continue
			end
			if not item.Whole.Parent then
				item.Whole.Parent = Workspace
			end
			local pull = item.Pull
			if pull and now >= pull.At and body then
				local u = math.min((now - pull.At) / cfg.PullSeconds, 1)
				local at = pull.From:Lerp(body, u * u)
				item.Root.CFrame = CFrame.new(at) * item.Root.CFrame.Rotation
				if u >= 1 then
					item.Whole:Destroy()
					table.remove(batch.Items, number)
					take(batch, item, at, now)
				end
				continue
			end
			place(item, now)
			if pull or not body or not item.Landed then
				continue
			end
			local away = item.To - body
			local near = if item.Cane then cfg.Near.Cane else cfg.Near.Bit
			if (away * FLAT).Magnitude <= near and math.abs(away.Y) < HEIGHT then
				item.Pull = { At = now, From = item.Root.Position }
			elseif now > batch.EndsAt then
				item.Pull = { At = now + late * cfg.Stagger, From = item.To }
				late += 1
			end
		end
		if #batch.Items == 0 then
			table.remove(batches, index)
		end
	end
	if #batches == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- Fait jaillir `candy` sucres d'orge de `center`. `onPick` : tant viennent d'être ramassés (leur somme fait `candy`)
function Spill.start(center: Vector3, candy: number, onPick: (count: number) -> ())
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { localPlayer.Character :: Instance }
	params.RespectCanCollide = true
	local now = os.clock()
	local batch: Batch = { Items = {}, Total = candy, Left = candy, EndsAt = now + cfg.Keep, OnPick = onPick }
	local turn = math.random() * 2 * math.pi
	local rank = 0
	local function add(count: number, isCane: boolean, from: number)
		for index, spot in GiftMath.spill(count, cfg.Ring, from) do
			-- Jamais derrière un mur ni sous un meuble : il retombe devant
			local out = Vector3.new(spot.X, 0, spot.Z)
			local wall = Workspace:Raycast(center, out + out.Unit, params)
			if wall then
				out = out.Unit * math.max(wall.Distance - 1, 0)
			end
			local ground = Workspace:Raycast(center + out + Vector3.new(0, 1, 0), Vector3.new(0, -20, 0), params)
			local floor = if ground then ground.Position else center + out - Vector3.new(0, 1.7, 0)
			local root, whole
			if isCane then
				root, whole = cane()
			else
				root, whole = bit(index)
			end
			rank += 1
			table.insert(batch.Items, {
				Root = root,
				Whole = whole,
				Cane = isCane,
				From = center,
				To = floor + Vector3.new(0, if isCane then cfg.Hover else cfg.BitSize / 2, 0),
				StartsAt = now + rank * cfg.Every,
				Seconds = between(cfg.Seconds),
				Up = between(cfg.Up),
				Phase = math.random() * 2 * math.pi,
				Landed = false,
			})
		end
	end
	add(candy, true, turn)
	add(cfg.Bits, false, turn + 1)
	table.insert(batches, batch)
	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end

return Spill
