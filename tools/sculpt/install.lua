-- Pose les modèles du boss dans ServerStorage/NewYear : NewYearArena, MidnightMachine, ProfessorMidnight.
-- Commande Studio (mode édition). Refaite, elle remplace ces trois modèles et rien d'autre.
-- Rien ne part chez les joueurs tant que le combat ne copie pas un modèle dans Workspace. Le pivot des trois est le centre
-- du sol de l'arène : `copie:PivotTo(centre)` les met tous à leur place.
local AssetService = game:GetService("AssetService")
local ServerStorage = game:GetService("ServerStorage")

local GLOW = { glow = "#1672FF", glowL = "#36A4FF", warn = "#D65600", hot = "#E8800A" }
-- Pièce, maillage, taille, place depuis le centre du sol. `*` : elle fait de l'ombre
local MODELS = {
	NewYearArena = {
		Texture = 122265771840907,
		Parts = [[
Arena__Bolt__glow 98322748487070 288.7141 109.7452 98.8422 12.1397 125.6179 -83.2952
Arena__Bolt__glowL 110391812062716 305.5047 232.2926 114.7679 34.3256 91.1875 -76.3363
Arena__Crack__glowL 77065456512607 18.4592 0.4 21.8475 21.6763 -0.0654 -14.8821
Arena__Cloud 74060490896921 491.8917 66.1105 250.6302 -9.12 -23.9848 -98.8724
Arena__Debris 96277742406491 294.3472 173.921 150.0507 7.6918 61.6021 -51.8882
Arena__Floor 121207259673126 97.0905 61.4531 97.0905 -0.0383 -21.8861 0.0423
Arena__Floor__glow 122868419920019 9.9316 0.44 9.9316 0.0329 -0.0854 -0.0289
Arena__Floor__glowL 116097408272944 93.5669 9.64 83.8 -0.0757 4.3946 -0.0015
Arena__Gear0 95127417682405 36.5637 36.5961 13.8328 -115.9945 11.2146 -84.0015
Arena__Gear1 73123180785591 42.0904 42.963 18.3068 120.0055 99.2146 -100.0015
Arena__Gear2 110218286253517 18.006 18.9916 11.3253 100.0055 51.2146 -12.0015
Arena__Gear3 105000305558125 27.9151 28.4003 15.3595 -123.9945 123.2146 -108.0015
]],
	},
	MidnightMachine = {
		Texture = 122265771840907,
		Parts = [[
Titan__Body* 81490725108312 117.6861 132.9658 44.4847 0.0832 21.6391 -68.9336
Titan__Body__glow 81465147637773 75.1786 81.9538 36.7957 0.0055 8.9115 -63.8384
Titan__Body__glowL 79481027202248 85.8234 78.4982 38.7814 0.0055 50.7523 -69.4722
Titan__ClockHand0 82956876226219 5.9963 10.8144 0.64 0.194 37.4008 -49.5215
Titan__ClockHand1 114104580020204 4.5434 15.6774 0.64 -1.2303 39.7814 -48.7215
Titan__DialGear 92713072227995 19.4997 19.5798 1.2096 0.0055 32.0146 -52.3119
Titan__HaloIn 93021140952552 106.206 106.206 2.72 0.0055 75.2146 -94.0015
Titan__HaloOut 127849143477178 195.2 195.2 10.272 0.0055 75.2146 -94.0015
Titan__HaloOut__glowL 118699691021248 173.36 173.36 8.736 0.0055 75.2146 -94.0015
Titan__HandL* 135420324952009 44.6712 21.2096 40.191 37.1319 8.0098 -23.5176
Titan__HandL__glowL 102000969205072 5.5803 1.04 5.5803 43.2773 19.0146 -29.6733
Titan__HandR* 74401060148170 21.5689 24.7744 25.3179 -75.9452 77.9254 -34.9633
Titan__Head* 91168640185377 69.7523 73.8714 34.4746 0.0055 84.685 -67.2098
Titan__Head__glow 83275177435095 48.0613 29.237 10.2808 0.0055 72.6319 -59.3043
Titan__Head__glowL 131199375725369 32 40.9171 16.2821 0.0055 88.4221 -60.4669
Titan__LowerL* 105945324822460 59.2954 31.4025 41.575 75.6001 16.6086 -49.1256
Titan__LowerL__glow 131568172182439 19.0069 22.5768 21.4559 59.6413 13.2737 -42.0688
Titan__LowerL__glowL 88751592235919 18.0899 15.7142 14.9189 87.1682 18.5192 -54.4106
Titan__LowerR* 137359133017037 41.2357 47.9626 36.4265 -89.1148 53.6273 -53.2501
Titan__LowerR__glow 110656847111579 21.117 16.9812 20.617 -80.509 64.8692 -47.6499
Titan__LowerR__glowL 117709875617836 21.5458 9.0538 15.1929 -91.1393 39.744 -56.3055
Titan__ShoulderL* 81050863880956 37.8685 57.6393 48.6882 58.6272 64.8168 -69.3858
Titan__ShoulderL__glow 112119071757432 26.2993 21.0464 45.008 61.4656 47.9944 -68.2905
Titan__ShoulderL__glowL 125724103181681 22.2241 12.9487 27.376 54.8811 74.0196 -69.8015
Titan__ShoulderR* 116272966681353 37.8685 57.6393 48.6882 -58.6162 68.8168 -69.3858
Titan__ShoulderR__glow 107603588257692 26.2993 21.0464 45.008 -61.4546 51.9944 -68.2905
Titan__ShoulderR__glowL 72778150350568 22.2241 12.9487 27.376 -54.8701 78.0196 -69.8015
Titan__Sword* 84652056627483 56.6162 74.258 12.7458 -62.1228 100.151 -30.2903
Titan__Sword__glow 140652748925956 43.0836 55.2021 8.2628 -54.2694 111.4361 -29.3391
Titan__Sword__glowL 86588011864312 31.7401 41.1237 10.5498 -56.8098 107.5258 -29.2373
Titan__UpperL 132363971866497 30.43 33.1297 24.7961 67.7046 29.8999 -62.6678
Titan__UpperR 103846704794407 32.8791 19.8501 23.966 -71.867 47.3031 -63.9759
]],
	},
	ProfessorMidnight = {
		Texture = 78493205234762,
		Parts = [[
Professor__ArmL 100067804714426 3.1782 10.6991 2.3608 3.0963 5.3696 26.1889
Professor__ArmL__glow 131742419626814 0.9712 9.1291 0.2825 3.3359 5.3319 26.8863
Professor__ArmL__glowL 85317448419582 0.4907 0.4907 0.4907 3.3412 7.9476 26.8361
Professor__ArmR 91902316236049 3.4382 3.9208 4.523 -1.3662 6.1798 26.3301
Professor__ArmR__glow 98520573190191 1.3609 2.6769 3.4207 -2.0057 5.8757 26.5319
Professor__ArmR__glowL 131478743735659 0.3806 1.4862 0.8674 -2.1056 6.7191 27.8519
Professor__Body* 89980098650948 3.6541 4.8299 2.9453 0.8456 5.8764 25.2178
Professor__Body__glow 89028676230310 1.9524 2.6398 0.5455 1.4496 5.3516 26.2197
Professor__Body__glowL 108196505984039 3.8182 3.4758 2.6412 0.7341 7.1544 25.1815
Professor__Coat* 94190214303206 5.5348 7.7697 3.1144 1.4375 4.8939 24.9657
Professor__Head* 127111140105810 2.9055 4.0945 2.6821 1.1621 8.2837 25.6096
Professor__Head__glow 78227507515599 2.649 3.282 1.2374 1.3684 8.7549 26.2136
Professor__Head__glowL 103290074417323 0.2327 0.2358 0.1238 0.3212 7.8408 26.6463
Professor__LegL 103843097447882 1.581 4.3111 1.9975 1.5236 2.1763 26.1496
Professor__LegL__glow 82318654093650 0.1845 1.0551 0.3251 1.7887 1.2328 26.5677
Professor__LegR 76738005369558 1.4989 4.3063 1.681 -0.0013 2.1739 25.7694
Professor__LegR__glow 94741997030728 0.2228 1.0135 0.444 -0.2206 1.1465 26.0985
]],
	},
}
-- Lumières de l'orage : place, couleur, portée, force
local LIGHTS = {
	{ Vector3.new(0, 32.2, -28), Color3.fromRGB(60, 150, 255), 45, 1.2 },
	{ Vector3.new(0, 94.2, -88), Color3.fromRGB(80, 160, 255), 60, 2 },
	{ Vector3.new(40, 64.2, 7), Color3.fromRGB(255, 214, 170), 60, 1.6 },
	{ Vector3.new(-40, 64.2, 7), Color3.fromRGB(170, 190, 255), 60, 1.4 },
}

local made, waiting, problems = {}, 0, {}
for name, info in MODELS do
	local model = Instance.new("Model")
	model.Name = name
	made[name] = model
	for line in string.gmatch(info.Parts, "[^\n]+") do
		local w = string.split(line, " ")
		waiting += 1
		task.spawn(function()
			local n = table.create(6)
			for index = 3, 8 do
				n[index - 2] = tonumber(w[index])
			end
			local ok, part = pcall(function()
				return AssetService:CreateMeshPartAsync(
					Content.fromAssetId(tonumber(w[2]) :: number),
					{ CollisionFidelity = Enum.CollisionFidelity.Box }
				)
			end)
			if ok then
				part.Name = string.gsub(w[1], "%*", "")
				local words = string.split(part.Name, "__")
				local tint = GLOW[words[3]]
				part.Size, part.CFrame = Vector3.new(n[1], n[2], n[3]), CFrame.new(n[4], n[5], n[6])
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
				part.CastShadow = string.find(w[1], "*", 1, true) ~= nil
				if tint then
					part.Material, part.Color = Enum.Material.Neon, Color3.fromHex(tint)
				else
					part.Material, part.TextureID = Enum.Material.SmoothPlastic, `rbxassetid://{info.Texture}`
				end
				part.Parent = model
			else
				table.insert(problems, `{w[1]} : {part}`)
			end
			waiting -= 1
		end)
	end
end
while waiting > 0 do
	task.wait()
end
-- Rien n'est remplacé s'il manque une pièce
assert(#problems == 0, table.concat(problems, "\n"))

-- Le vrai sol, plein et opaque, juste sous les dalles : invisible, il laisserait passer la caméra des joueurs
local ground = Instance.new("Part")
ground.Name, ground.Shape, ground.Size = "Arena__Ground", Enum.PartType.Cylinder, Vector3.new(4, 92, 92)
ground.CFrame, ground.Anchored = CFrame.new(0, -2.02, 0) * CFrame.Angles(0, 0, math.pi / 2), true
ground.Color, ground.Material, ground.CastShadow = Color3.fromHex("#0C0F28"), Enum.Material.SmoothPlastic, false
ground.Parent = made.NewYearArena
for index, l in LIGHTS do
	local at = Instance.new("Part")
	at.Name, at.Size, at.Transparency = `Arena__Light{index}`, Vector3.one, 1
	at.Anchored, at.CanCollide, at.CanTouch, at.CanQuery, at.CastShadow = true, false, false, false, false
	at.Position = l[1]
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = l[2], l[3], l[4], false
	light.Parent = at
	at.Parent = made.NewYearArena
end

local folder = ServerStorage:FindFirstChild("NewYear") or Instance.new("Folder")
folder.Name, folder.Parent = "NewYear", ServerStorage
local report = {}
for name, model in made do
	model.WorldPivot = CFrame.identity
	local old = folder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	model.Parent = folder
	table.insert(report, `{name} {#model:GetChildren()} pièces`)
end
return table.concat(report, ", ")
