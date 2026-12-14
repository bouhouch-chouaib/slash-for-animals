-- Range les calques de l'arc-en-ciel (tools/stud/animal_kit.py, `rainbow_mask`) dans la place :
-- ReplicatedStorage/Assets/RainbowSkins/<Id>, un SurfaceAppearance par espèce. À lancer en mode édition (Ropilot) :
--   loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/stud/rainbow-skins.lua", true))()({
--       Clownfish = "rbxassetid://…", Chick = "rbxassetid://…" })
-- Un script du jeu n'a pas le droit de choisir l'image d'un SurfaceAppearance : il faut qu'ils soient déjà rangés.

return function(images)
	local assets = game:GetService("ReplicatedStorage"):WaitForChild("Assets")
	local folder = assets:FindFirstChild("RainbowSkins")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "RainbowSkins"
		folder.Parent = assets
	end
	local count = 0
	for id, image in images do
		local old = folder:FindFirstChild(id)
		if old then
			old:Destroy()
		end
		local skin = Instance.new("SurfaceAppearance")
		skin.Name = id
		skin.AlphaMode = Enum.AlphaMode.Transparency
		skin.ColorMap = image
		skin.Parent = folder
		count += 1
	end
	return count .. " calque(s) rangé(s)"
end
