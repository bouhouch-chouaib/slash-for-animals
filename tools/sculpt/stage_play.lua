-- Place d'essai du boss : LocalScript (StarterPlayerScripts) qui joue le titan en boucle, repos puis onde de choc.
-- L'anneau orange et la secousse sont provisoires : les vraies zones viendront du combat (BossController).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
assert(game.PlaceId == 0, "place d'essai non publiée seulement")

local BossPose = require(ReplicatedStorage.Shared.BossPose)
local Config = require(ReplicatedStorage.Config.BossScene)

local EVERY = 7.5 -- secondes entre deux coups
local FIRST = 4
local RING_SECONDS = 1.1
local RING_TO = 46 -- rayon final, en studs
local ORANGE, WHITE = Color3.fromHex("#D65600"), Color3.fromRGB(215, 235, 255)

local boss = workspace:WaitForChild("MidnightBoss")
while #boss:GetChildren() < 46 do
	task.wait()
end
local rig = BossPose.new(boss, CFrame.new(0, 100.8, 68))
local clip = Config.Clips.Shock
local impact = 0
for _, event in clip.Events do
	if event.Name == "Impact" then
		impact = event.Time
	end
end
local rings = {}
for _, name in { "Arena__Warn__warn", "Arena__Warn__hot" } do
	local part = boss:WaitForChild(name)
	table.insert(rings, { Part = part, Size = part.Size, Radius = part.Size.X / 2 })
end

local camera = workspace.CurrentCamera
RunService:BindToRenderStep("TitanTest", Enum.RenderPriority.Camera.Value + 1, function()
	local now = workspace:GetServerTimeNow()
	local since = (now - FIRST) % EVERY
	-- `Freeze` (attribut du Workspace) fige le geste à un instant, pour les captures
	local freeze = workspace:GetAttribute("Freeze")
	if freeze then
		since = freeze
	end
	BossPose.apply(rig, if since < clip.Seconds then BossPose.clip("Shock", since, now) else BossPose.idle(now), now)

	local after = since - impact
	for _, ring in rings do
		local radius, fade, color = 7, 1, ORANGE
		if since < impact then
			radius, fade = 7 + 5 * since / impact, 1 - math.min(1, since / 0.15)
		elseif after < RING_SECONDS then
			local share = after / RING_SECONDS
			radius, fade, color = 12 + (RING_TO - 12) * share, math.max(0, share * 4 - 3), WHITE
		end
		local scale = radius / ring.Radius
		ring.Part.Size = Vector3.new(ring.Size.X * scale, ring.Size.Y, ring.Size.Z * scale)
		ring.Part.Transparency, ring.Part.Color = fade, color
	end
	if after > 0 and after < 0.7 then
		local force = (1 - after / 0.7) ^ 2 * 2.4
		camera.CFrame *= CFrame.new(math.noise(after * 22, 3) * force, math.noise(5, after * 22) * force * 1.6, 0) * CFrame.Angles(
			0,
			0,
			math.noise(after * 18, 9) * force * 0.02
		)
	end
end)
