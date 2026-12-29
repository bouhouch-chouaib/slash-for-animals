-- Place d'essai du boss : LocalScript (StarterPlayerScripts) qui joue les gestes et leurs effets en boucle.
-- Attributs du Workspace : `Only` (nom d'un geste) ne joue que lui ; `Hold` (secondes) l'arrête sur image ; `Hits`
-- (coups par seconde) frappe la main et le cœur ; `Free` laisse la caméra libre pendant la fin.
-- Il écrit `Now` (geste et seconde affichés) et `Cost` (millisecondes de script).
-- Le professeur est à copier dans ReplicatedStorage (MidnightProfessor).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
assert(game.PlaceId == 0, "place d'essai non publiée seulement")

local BossActor = require(ReplicatedStorage.Shared.BossActor)
local BossFx = require(ReplicatedStorage.Shared.BossFx)
local BossPose = require(ReplicatedStorage.Shared.BossPose)
local Config = require(ReplicatedStorage.Config.BossScene)

-- Geste, départ dans la boucle
local SHOW = {
	{ "Bolts", 1.5 },
	{ "Beam", 6 },
	{ "Shock", 11.5 },
	{ "Overheat", 14.9 },
	{ "Beam", 21.5 },
	{ "Defeat", 27 },
	{ "Arrive", 40 },
	{ "Slams", 49.5 }, -- la main puis l'épée, comme sous la moitié de sa vie ; `Alone` (Claw ou Sword) : une seule
}
local LOOP = 57.5
local ORIGIN = CFrame.new(0, 100.8, 68)
local RING_SECONDS, RING_TO = 1.1, 46
local ORANGE, WHITE = Color3.fromHex("#D65600"), Color3.fromRGB(215, 235, 255)
local TARGETS = { Vector3.new(0, 0, 26), Vector3.new(-24, 0, 6), Vector3.new(22, 0, 14), Vector3.new(6, 0, -8) }

local boss = workspace:WaitForChild("MidnightBoss")
while #boss:GetChildren() < 46 do
	task.wait()
end
local rig = BossPose.new(boss, ORIGIN)
local fx = BossFx.new(ORIGIN)
local actor: any = nil
local struck = 0
local shown: any = nil
local LINES = { ["Boss.Forever"] = "Il restera 23 h 59... POUR TOUJOURS !", ["Boss.Rise"] = "DEBOUT, MON TITAN !" }
local gui = Instance.new("ScreenGui")
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.Size, label.Position = UDim2.fromScale(1, 0.1), UDim2.fromScale(0, 0.82)
label.BackgroundTransparency, label.TextScaled, label.Font = 1, true, Enum.Font.FredokaOne
label.TextColor3, label.TextStrokeTransparency = Color3.new(1, 1, 1), 0.2
label.Parent = gui
-- La main et l'épée. Un rectangle orange montre la zone ; dans le jeu, c'est le combat qui la dessine
local function slam(name: string, x: number, z: number, start: number): any
	local at, axis, size = Vector3.new(x, 0, z), Vector3.zAxis, Vector3.new(36, 0.3, 32)
	if name == "Sword" then
		local from = Vector3.new(-57.6, 0, -68.8)
		local way = Vector3.new(x, 0, z) - from
		axis = way.Unit
		at, size = from + axis * (math.clamp(way.Magnitude + 14, 95, 138) - 27), Vector3.new(12, 0.3, 54)
	end
	local zone = Instance.new("Part")
	zone.Anchored, zone.CanCollide, zone.CastShadow = true, false, false
	zone.Material, zone.Color, zone.Transparency = Enum.Material.Neon, ORANGE, 1
	zone.Size, zone.CFrame = size, ORIGIN * CFrame.lookAlong(at + Vector3.new(0, 0.35, 0), axis)
	zone.Parent = workspace
	return { Name = name, At = at, Axis = axis, Start = start, Zone = zone, Impact = Config.Strikes[name].Impact }
end
local SLAMS = { slam("Claw", -12, 12, 0.5), slam("Sword", 14, 8, 0.5 + 1.2 + 1.9 - 0.95) }
local rings = {}
for _, name in { "Arena__Warn__warn", "Arena__Warn__hot" } do
	local part = boss:WaitForChild(name)
	table.insert(rings, { Part = part, Size = part.Size, Radius = part.Size.X / 2 })
end

local camera = workspace.CurrentCamera
local began = workspace:GetServerTimeNow()
local played, last = 0, 0
local held, heldAt = nil, 0
RunService:BindToRenderStep("TitanTest", Enum.RenderPriority.Camera.Value + 1, function()
	local now = workspace:GetServerTimeNow()
	if held then
		if workspace:GetAttribute("Hold") == held then
			now = heldAt
		else
			-- Reprise : l'horloge du spectacle repart d'où elle s'était arrêtée
			held, began, last = nil, now, math.huge
			fx:destroy()
			fx = BossFx.new(ORIGIN)
		end
	end
	local only = workspace:GetAttribute("Only")
	if only ~= shown then
		shown, began, played, last = only, now, 0, 0
	end
	local clock = (now - began)
		% (
			if only == "Defeat"
				then 13
				elseif only == "Arrive" then 10
				elseif only == "Slams" then 8
				elseif only then 6.5
				else LOOP
		)
	if clock < last then
		played = 0
	end
	last = clock
	local show = if only then { { only, 0.5 } } else SHOW
	local entry = nil
	for index, item in show do
		if clock >= item[2] then
			entry = item
			if item[1] ~= "Slams" and played < index then
				played = index
				local way = if index % 2 == 0 then 1 else -1
				workspace:SetAttribute("Way", way)
				if item[1] == "Defeat" or item[1] == "Arrive" then
					if actor then
						actor.Model:Destroy()
					end
					local man = ReplicatedStorage.MidnightProfessor:Clone()
					man.Parent = workspace
					actor = BossActor.new(man, ORIGIN)
				end
				fx:play(item[1], now - (clock - item[2]), { Targets = TARGETS, Seed = math.floor(now), Way = way })
			end
		end
	end
	local pose = BossPose.idle(now)
	local shock, shake, said = math.huge, 0, ""
	local slams = if entry and entry[1] == "Slams" then clock - entry[2] else nil
	local alone = workspace:GetAttribute("Alone")
	for _, strike in SLAMS do
		local since = if slams and (not alone or alone == strike.Name) then slams + 0.5 - strike.Start else -1
		if since < 0 then
			strike.Played = false
		elseif not strike.Played then
			strike.Played = true
			fx:play(strike.Name, now - since, { Seed = math.floor(now), At = strike.At, Axis = strike.Axis })
		end
		strike.Elapsed = since
		strike.Zone.Transparency = if since > 0 and since < strike.Impact then 0.55 - 0.3 * since / strike.Impact else 1
		if since >= strike.Impact then
			shake = math.max(shake, math.max(0, 1 - (since - strike.Impact) / 0.5) ^ 2 * 1.6)
		end
	end
	if slams then
		workspace:SetAttribute("Now", string.format("Slams %.2f", slams))
		if not workspace:GetAttribute("Free") then
			camera.CFrame = ORIGIN * CFrame.lookAt(Vector3.new(4, 20, 58), Vector3.new(0, 30, -30))
			camera.FieldOfView = 70
		end
		pose = BossPose.strikes(pose, SLAMS)
	elseif entry then
		local since = clock - entry[2]
		local clip = Config.Clips[entry[1]]
		workspace:SetAttribute("Now", string.format("%s %.2f", entry[1], since))
		-- Après la fin, il ne revient pas : la pose reste celle du geste
		if since < clip.Seconds or clip.Blast then
			pose = BossPose.clip(entry[1], since, now, workspace:GetAttribute("Way"))
		end
		if entry[1] == "Shock" then
			shock = since - clip.Events[2].Time
			shake = if shock > 0 then math.max(0, 1 - shock / 0.7) ^ 2 * 2.4 else 0
		elseif entry[1] == "Bolts" then
			local after = since - clip.Events[3].Time
			shake = if after > 0 then math.max(0, 1 - after / 0.5) ^ 2 * 1.4 else 0
		elseif entry[1] == "Beam" then
			shake = if since > 1 and since < 2.8 then 0.28 else 0
		elseif entry[1] == "Overheat" then
			local after = since - clip.Events[2].Time
			shake = if after > 0 then math.max(0, 1 - after / 0.6) ^ 2 * 1.8 else 0
		elseif Config.Camera[entry[1]] then
			-- Cinématique : le professeur, la caméra et ce qu'il dit
			BossActor.apply(actor, since, entry[1])
			if since < clip.Seconds and not workspace:GetAttribute("Free") then
				local view, fov = BossPose.camera(entry[1], since)
				camera.CFrame, camera.FieldOfView = ORIGIN * view, fov
			else
				camera.FieldOfView = 70
			end
			for _, line in Config.Lines[entry[1]] or {} do
				if since > line[2] and since < line[3] then
					said = line[1]
				end
			end
		end
	end
	label.Text = LINES[said] or ""
	local rate = workspace:GetAttribute("Hits")
	if rate and now - struck > 1 / rate and not held then
		struck = now
		local heart = entry and entry[1] == "Overheat"
		local side = math.random() * 2 - 1
		fx:hit(
			if heart then Vector3.new(side * 9, 9, -31) else Vector3.new(32 + side * 12, 8, -8),
			if heart then 1.6 else 1,
			now
		)
	end
	local start = os.clock()
	pose = fx:flinch(pose, now)
	BossPose.apply(rig, pose, now)
	fx:step(pose, now)
	workspace:SetAttribute("Cost", (os.clock() - start) * 1000)
	local hold = workspace:GetAttribute("Hold")
	if hold and not held and only and clock >= 0.5 + hold then
		held, heldAt = hold, now
		for _, item in fx.Holder:GetDescendants() do
			if item:IsA("ParticleEmitter") then
				item.TimeScale = 0
			end
		end
	end

	for _, ring in rings do
		local radius, fade, color = 7, 1, ORANGE
		if shock < 0 then
			radius, fade = 7 + 5 * (shock + 0.9) / 0.9, 1 - math.min(1, (shock + 0.9) / 0.15)
		elseif shock < RING_SECONDS then
			local share = shock / RING_SECONDS
			radius, fade, color = 12 + (RING_TO - 12) * share, math.max(0, share * 4 - 3), WHITE
		end
		local scale = radius / ring.Radius
		ring.Part.Size = Vector3.new(ring.Size.X * scale, ring.Size.Y, ring.Size.Z * scale)
		ring.Part.Transparency, ring.Part.Color = fade, color
	end
	if shake > 0 then
		local t = now % 100 * 22
		camera.CFrame *= CFrame.new(math.noise(t, 3) * shake, math.noise(5, t) * shake * 1.6, 0) * CFrame.Angles(
			0,
			0,
			math.noise(t, 9) * shake * 0.02
		)
	end
end)
