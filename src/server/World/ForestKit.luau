--!strict
-- Builds the 15 procedural Forêt kit models on the island from ProceduralKit recipes.
-- Every Part carries its 4 face tints as attributes (Tint1..Tint4, TonesPerFace = 4) and the
-- model exposes its triangle count (1 Part = 12 triangles, 0 MeshParts) for budget checks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProceduralKit = require(ReplicatedStorage.Shared.Game.ProceduralKit)

export type Placement = { id: string, position: { x: number, y: number, z: number } }

-- Curated spots on the flat clearing (interior rows 3..18, columns 2..19), away from the
-- gameplay nodes, chests, totems, Vault, dock and boards.
local PLACEMENTS: { Placement } = {
	{ id = "arbre_geant_sylve", position = { x = 8, y = 5, z = 548 } },
	{ id = "arbre_geant_ancien", position = { x = 74, y = 5, z = 550 } },
	{ id = "champignon_geant_sporange", position = { x = 18, y = 5, z = 566 } },
	{ id = "champignon_geant_bois", position = { x = 92, y = 5, z = 652 } },
	{ id = "arbre_standard_sylve", position = { x = 10, y = 5, z = 642 } },
	{ id = "buisson_mousse", position = { x = 48, y = 5, z = 654 } },
	{ id = "rocher_mousse", position = { x = 90, y = 5, z = 640 } },
	{ id = "fleur_lumen", position = { x = 30, y = 5, z = 606 } },
	{ id = "panneau_sylve", position = { x = 26, y = 5, z = 592 } },
	{ id = "totem_sylve", position = { x = 102, y = 5, z = 566 } },
	{ id = "voute_sylve", position = { x = 102, y = 5, z = 576 } },
	{ id = "moussarbre", position = { x = 102, y = 5, z = 554 } },
	{ id = "coffre_chemin", position = { x = 46, y = 5, z = 570 } },
	{ id = "coffre_cache", position = { x = 52, y = 5, z = 570 } },
	{ id = "quai_biome_foret", position = { x = 66, y = 5, z = 652 } },
}

local ForestKit = {}
ForestKit.PLACEMENTS = PLACEMENTS

local function toneColor3(tint: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(tint.r, tint.g, tint.b)
end

function ForestKit.build(parent: Instance, modelId: string, position: { x: number, y: number, z: number }): Model?
	local spec = ProceduralKit.get(modelId)
	if spec == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Kit_" .. spec.id
	model:SetAttribute("KitId", spec.id)
	model:SetAttribute("KitName", spec.name)
	model:SetAttribute("Category", spec.category)
	model:SetAttribute("PartCount", spec.parts)
	model:SetAttribute("Triangles", spec.triangles)
	model:SetAttribute("MeshParts", spec.meshParts)
	model:SetAttribute("TonesPerFace", spec.tonesPerFace)
	model:SetAttribute("PositionX", position.x)
	model:SetAttribute("PositionY", position.y)
	model:SetAttribute("PositionZ", position.z)

	for _, box in spec.boxes do
		local base = ProceduralKit.color(box.color)
		local tones = ProceduralKit.tones(base)
		local part = Instance.new("Part")
		part.Name = box.name
		part.Anchored = true
		part.Size = Vector3.new(box.size[1], box.size[2], box.size[3])
		part.CFrame = CFrame.new(position.x + box.position.x, position.y + box.position.y, position.z + box.position.z)
		part.Color = toneColor3(tones[3])
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part:SetAttribute("TonesPerFace", 4)
		part:SetAttribute("ColorKey", box.color)
		part:SetAttribute("Tint1", toneColor3(tones[1]))
		part:SetAttribute("Tint2", toneColor3(tones[2]))
		part:SetAttribute("Tint3", toneColor3(tones[3]))
		part:SetAttribute("Tint4", toneColor3(tones[4]))
		part.Parent = model
	end

	model.Parent = parent
	return model
end

function ForestKit.buildAll(island: Instance): Model
	local existing = island:FindFirstChild("KitForet")
	if existing ~= nil then
		existing:Destroy()
	end
	local folder = Instance.new("Model")
	folder.Name = "KitForet"
	local count = 0
	local totalTriangles = 0
	for _, placement in PLACEMENTS do
		local model = ForestKit.build(folder, placement.id, placement.position)
		if model ~= nil then
			count += 1
			totalTriangles += tonumber(model:GetAttribute("Triangles")) or 0
		end
	end
	folder:SetAttribute("KitModelCount", count)
	folder:SetAttribute("TonesPerFace", 4)
	folder:SetAttribute("MeshParts", 0)
	folder:SetAttribute("Triangles", totalTriangles)
	folder.Parent = island
	return folder
end

return ForestKit
