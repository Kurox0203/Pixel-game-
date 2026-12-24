--!strict
-- Builds the 15 Forêt kit models on the island from ProceduralKit recipes. When the matching
-- voxel model is imported as a MeshPart template, the model is a single MeshPart clone instead
-- of the Part boxes; otherwise the procedural recipe is built (Parts with 4 face tints stored as
-- Tint1..Tint4, TonesPerFace = 4). MeshParts, VoxelModelCount and ProceduralModelCount
-- attributes tell which path was used.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProceduralKit = require(ReplicatedStorage.Shared.Game.ProceduralKit)
local VoxelModelDefs = require(ReplicatedStorage.Shared.Game.VoxelModelDefs)
local VoxelModels = require(script.Parent.VoxelModels)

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
	model:SetAttribute("TonesPerFace", ProceduralKit.TONES_PER_FACE)
	model:SetAttribute("PositionX", position.x)
	model:SetAttribute("PositionY", position.y)
	model:SetAttribute("PositionZ", position.z)

	-- Imported voxel MeshPart when its GLB template exists (Forêt kit ids map to file ids).
	local voxelDef = VoxelModelDefs.forKit("Foret", modelId)
	if voxelDef ~= nil then
		local mesh = VoxelModels.spawn(
			voxelDef.id,
			model,
			{ x = position.x, y = position.y, z = position.z },
			{ name = "Mesh", collide = false, touch = false, query = false }
		)
		if mesh ~= nil then
			model:SetAttribute("Source", "Voxel")
			model:SetAttribute("VoxelModelId", voxelDef.id)
			model:SetAttribute("PartCount", 1)
			model:SetAttribute("Triangles", voxelDef.triangles)
			model:SetAttribute("MeshParts", 1)
			model.Parent = parent
			return model
		end
	end

	-- Procedural fallback: Parts with 4 tints per face, 0 MeshParts.
	model:SetAttribute("Source", "Procedural")
	model:SetAttribute("PartCount", spec.parts)
	model:SetAttribute("Triangles", spec.triangles)
	model:SetAttribute("MeshParts", spec.meshParts)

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
	local meshParts = 0
	local voxelCount = 0
	local proceduralCount = 0
	for _, placement in PLACEMENTS do
		local model = ForestKit.build(folder, placement.id, placement.position)
		if model ~= nil then
			count += 1
			totalTriangles += tonumber(model:GetAttribute("Triangles")) or 0
			meshParts += tonumber(model:GetAttribute("MeshParts")) or 0
			if model:GetAttribute("Source") == "Voxel" then
				voxelCount += 1
			else
				proceduralCount += 1
			end
		end
	end
	folder:SetAttribute("KitModelCount", count)
	folder:SetAttribute("TonesPerFace", 4)
	folder:SetAttribute("MeshParts", meshParts)
	folder:SetAttribute("Triangles", totalTriangles)
	folder:SetAttribute("VoxelModelCount", voxelCount)
	folder:SetAttribute("ProceduralModelCount", proceduralCount)
	folder:SetAttribute(
		"Source",
		if voxelCount == 0 then "Procedural" elseif proceduralCount == 0 then "Voxel" else "Mixed"
	)
	folder.Parent = island
	return folder
end

return ForestKit
