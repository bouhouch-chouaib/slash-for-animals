-- Place d'essai du boss (jamais la place commune) : néons, réglages de performance, lumière d'orage.
-- Le ciel est provisoire (nuit étoilée de Roblox) ; le vrai ciel d'orage reste à faire.
-- À lancer une fois après l'import de MidnightBoss (échelle 4) et MidnightProfessor (échelle 0,34).
local Lighting = game:GetService("Lighting")
assert(game.PlaceId == 0, "place d'essai non publiée seulement")
local GLOW = {
	glow = Color3.fromHex("#1672FF"),
	glowL = Color3.fromHex("#36A4FF"),
	warn = Color3.fromHex("#D65600"),
	hot = Color3.fromHex("#E8800A"),
}
local SHADOW = {
	Body = true,
	Head = true,
	ShoulderL = true,
	ShoulderR = true,
	LowerL = true,
	LowerR = true,
	HandL = true,
	HandR = true,
	Sword = true,
	Coat = true,
}

local neon, solid = 0, 0
for _, model in { workspace.MidnightBoss, workspace.MidnightProfessor } do
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local words = string.split(part.Name, "__")
			local tint = GLOW[words[#words]]
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			part.CollisionFidelity = Enum.CollisionFidelity.Box
			part.CastShadow = tint == nil and SHADOW[words[2]] == true
			if tint then
				part.Material, part.Color = Enum.Material.Neon, tint
				neon += 1
			else
				part.Material = Enum.Material.SmoothPlastic
				solid += 1
			end
		end
	end
end

local base = workspace:FindFirstChild("Baseplate")
if base then
	base.Transparency, base.CanCollide = 1, false
	for _, t in base:GetChildren() do
		if t:IsA("Texture") then
			t.Transparency = 1
		end
	end
end
-- Sol plein juste sous les dalles : invisible, il laisserait passer la caméra des joueurs
local floor = workspace:FindFirstChild("ArenaFloor") or Instance.new("Part")
floor.Name, floor.Shape, floor.Size = "ArenaFloor", Enum.PartType.Cylinder, Vector3.new(4, 92, 92)
floor.CFrame, floor.Anchored, floor.Transparency = CFrame.new(0, 98.78, 68) * CFrame.Angles(0, 0, math.rad(90)), true, 0
floor.Color, floor.Material, floor.CastShadow = Color3.fromHex("#0C0F28"), Enum.Material.SmoothPlastic, false
floor.Parent = workspace
local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
if spawn then
	spawn.CFrame, spawn.Transparency, spawn.CanCollide = CFrame.new(0, 101, 102), 1, false
	for _, d in spawn:GetChildren() do
		if d:IsA("Decal") then
			d.Transparency = 1
		end
	end
end

for _, c in Lighting:GetChildren() do
	c:Destroy()
end
Lighting.ClockTime, Lighting.GeographicLatitude, Lighting.Brightness = 0.6, 25, 2.4
Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(168, 156, 170), Color3.fromRGB(176, 164, 180)
Lighting.ColorShift_Top, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale =
	Color3.fromRGB(60, 48, 24), 0, 0.2
Lighting.ExposureCompensation = 0.25
local function add(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
add("Sky", { StarCount = 3000, CelestialBodiesShown = false }, Lighting)
add("Atmosphere", {
	Density = 0.22,
	Offset = 0.1,
	Color = Color3.fromRGB(120, 80, 230),
	Decay = Color3.fromRGB(70, 40, 190),
	Glare = 0,
	Haze = 1.2,
}, Lighting)
add("BloomEffect", { Intensity = 0.35, Size = 24, Threshold = 1.6 }, Lighting)
add("ColorCorrectionEffect", { Saturation = 0, Contrast = 0.08, Brightness = 0 }, Lighting)
local rig = workspace:FindFirstChild("StormLights") or add("Folder", { Name = "StormLights" }, workspace)
rig:ClearAllChildren()
for _, l in
	{
		{ Vector3.new(0, 133, 40), Color3.fromRGB(60, 150, 255), 45, 1.2 },
		{ Vector3.new(0, 195, -20), Color3.fromRGB(80, 160, 255), 60, 2 },
		{ Vector3.new(40, 165, 75), Color3.fromRGB(255, 214, 170), 60, 1.6 },
		{ Vector3.new(-40, 165, 75), Color3.fromRGB(170, 190, 255), 60, 1.4 },
	}
do
	local p = add(
		"Part",
		{ Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, Position = l[1] },
		rig
	)
	add("PointLight", { Color = l[2], Range = l[3], Brightness = l[4], Shadows = false }, p)
end
return `{solid} pièces mates, {neon} néons, fait`
