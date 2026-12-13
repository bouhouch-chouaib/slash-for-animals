--!strict
-- Applique le preset d'éclairage d'un biome (doc 03 §3) : Lighting, Atmosphere, Bloom, ColorCorrection.
-- Utilisé par LightingController (en jeu, avec transition) et par le constructeur du greybox (en édition).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Biomes = require(ReplicatedStorage.Config.Biomes)

local BiomeLighting = {}

-- Un seul effet de chaque sorte sous Lighting : on réutilise celui qui existe, sinon on le crée
local function effect(className: string, name: string): Instance
	local existing = Lighting:FindFirstChildOfClass(className :: any)
	if existing then
		return existing
	end
	local created = Instance.new(className :: any)
	created.Name = name
	created.Parent = Lighting
	return created
end

-- Crée les effets manquants et pose les réglages communs à tous les biomes.
-- `biomes` : copie de Config/Biomes à utiliser à la place de celle en cache (constructeur en édition).
function BiomeLighting.setup(biomes: any?)
	local common = (biomes or Biomes).Common
	Lighting.GlobalShadows = common.GlobalShadows
	Lighting.ShadowSoftness = common.ShadowSoftness
	Lighting.EnvironmentDiffuseScale = common.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = common.EnvironmentSpecularScale

	effect("Atmosphere", "Atmosphere")
	effect("BloomEffect", "Bloom")
	effect("ColorCorrectionEffect", "ColorCorrection")

	local sunRays = effect("SunRaysEffect", "SunRays") :: SunRaysEffect
	sunRays.Intensity = common.SunRays.Intensity
	sunRays.Spread = common.SunRays.Spread

	-- Ciel commun à tous les biomes : un seul Sky sous Lighting
	local sky = effect("Sky", "Sky") :: Sky
	for face, id in common.Sky.Skybox do
		(sky :: any)["Skybox" .. face] = id
	end
	sky.SunAngularSize = common.Sky.SunAngularSize
	sky.SunTextureId = common.Sky.SunTexture

	local depthOfField = effect("DepthOfFieldEffect", "DepthOfField") :: DepthOfFieldEffect
	depthOfField.Enabled = false
	depthOfField.FarIntensity = common.DepthOfField.FarIntensity
	depthOfField.FocusDistance = common.DepthOfField.FocusDistance
end

-- Objectifs (instance → propriétés) d'un preset
local function goals(preset: Biomes.LightingPreset): { { instance: Instance, props: { [string]: any } } }
	return {
		{
			instance = Lighting,
			props = {
				ClockTime = preset.ClockTime,
				GeographicLatitude = preset.GeographicLatitude or 0,
				Brightness = preset.Brightness,
				Ambient = Color3.fromHex(preset.Ambient),
				OutdoorAmbient = Color3.fromHex(preset.OutdoorAmbient),
				ColorShift_Top = Color3.fromHex(preset.ColorShiftTop),
			},
		},
		{
			instance = effect("Atmosphere", "Atmosphere"),
			props = {
				Density = preset.Atmosphere.Density,
				Haze = preset.Atmosphere.Haze,
				Offset = preset.Atmosphere.Offset or 0,
				Color = Color3.fromHex(preset.Atmosphere.Color),
			},
		},
		{
			instance = effect("BloomEffect", "Bloom"),
			props = {
				Intensity = preset.Bloom.Intensity,
				Size = preset.Bloom.Size,
				Threshold = preset.Bloom.Threshold,
			},
		},
		{
			instance = effect("ColorCorrectionEffect", "ColorCorrection"),
			props = {
				Saturation = preset.ColorCorrection.Saturation,
				Contrast = preset.ColorCorrection.Contrast,
				TintColor = Color3.fromHex(preset.ColorCorrection.TintColor),
			},
		},
	}
end

-- Passe au preset du biome. seconds = 0 : immédiat ; sinon transition (tweens annulés au prochain appel)
local running: { Tween } = {}

-- Ambiance passagère posée par-dessus un preset : pour chaque classe d'effet (« Lighting »,
-- « ColorCorrectionEffect »…), les propriétés à remplacer ; une couleur s'écrit en hexadécimal.
export type Mood = { [string]: { [string]: any } }

function BiomeLighting.apply(biomeId: string, seconds: number?, biomes: any?, mood: Mood?)
	local biome = (biomes or Biomes).ById[biomeId]
	if not biome then
		warn(`[BiomeLighting] Biome inconnu : {biomeId}`)
		return
	end

	for _, tween in running do
		tween:Cancel()
	end
	table.clear(running)

	local duration = seconds or 0
	for _, goal in goals(biome.Lighting) do
		for prop, value in (mood and mood[goal.instance.ClassName]) or {} do
			goal.props[prop] = if type(value) == "string" then Color3.fromHex(value) else value
		end
		if duration > 0 then
			local tween = TweenService:Create(
				goal.instance,
				TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				goal.props
			)
			table.insert(running, tween)
			tween:Play()
		else
			for prop, value in goal.props do
				(goal.instance :: any)[prop] = value
			end
		end
	end
end

return BiomeLighting
