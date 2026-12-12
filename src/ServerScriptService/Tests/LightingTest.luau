--!strict
-- Test des couleurs et de l'éclairage des biomes (doc 03 §3) : couleurs valides, sols qui ne saturent
-- pas. Module pur, dépendances injectées, lancé par tests/run-tests.luau et RunTests.server.

local LightingTest = {}

export type Deps = { Biomes: any, Zones: any, log: (string) -> () }

local WHITE_FLOOR = 0.9 -- composante la plus faible d'un sol considéré comme blanc
local WHITE_BRIGHTNESS = 1.5 -- soleil maximal sur un sol blanc : au-delà, il brûle
local HUB_GROUND_MAX = 0.8 -- composante la plus forte du sol du hub : au-delà, le vert sature

-- Composantes 0-1 d'une couleur « #RRGGBB », ou nil si elle est mal écrite
local function channels(hex: any): { number }?
	if type(hex) ~= "string" or not string.match(hex, "^#%x%x%x%x%x%x$") then
		return nil
	end
	local out = {}
	for i = 2, 6, 2 do
		table.insert(out, (tonumber(string.sub(hex, i, i + 1), 16) :: number) / 255)
	end
	return out
end

function LightingTest.run(deps: Deps): { passed: number, failed: number }
	local Biomes, log = deps.Biomes, deps.log
	local passed, failed = 0, 0

	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			log(`  ÉCHEC : {label}`)
		end
	end

	for _, zone in deps.Zones.List do
		check(Biomes.ById[zone.Id] ~= nil, `biome de la zone {zone.Id}`)
	end

	for id, biome in Biomes.ById do
		local light = biome.Lighting
		local colors = {
			biome.Ground[1],
			biome.Ground[2],
			biome.Wall,
			biome.Grass,
			light.Ambient,
			light.OutdoorAmbient,
			light.ColorShiftTop,
			light.Atmosphere.Color,
			light.ColorCorrection.TintColor,
		}
		for i, color in colors do
			check(channels(color) ~= nil, `{id} : couleur {i} valide`)
		end

		local ground = channels(biome.Ground[1])
		if ground and math.min(table.unpack(ground)) >= WHITE_FLOOR then
			check(light.Brightness <= WHITE_BRIGHTNESS, `{id} : le sol blanc ne brûle pas`)
		end
	end

	for i, hex in Biomes.ById.Hub.Ground do
		local color = channels(hex)
		check(color ~= nil and math.max(table.unpack(color)) <= HUB_GROUND_MAX, `herbe du hub {i} sous la saturation`)
	end

	log(`LightingTest : {passed} ok, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return LightingTest
