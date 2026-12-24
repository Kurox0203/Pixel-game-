--!strict
-- Builds the 8 kit models of a biome (2 to 5) on its island from BiomeKits specs. When the
-- matching voxel model is imported as a MeshPart template, the model is a single MeshPart clone
-- instead of the Part boxes; otherwise the procedural recipe is built (4 face tints, 0 MeshParts).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BiomeKits = require(ReplicatedStorage.Shared.Game.BiomeKits)
local VoxelModelDefs = require(ReplicatedStorage.Shared.Game.VoxelModelDefs)
local VoxelModels = require(script.Parent.VoxelModels)

export type Placement = { id: string, position: { x: number, y: number, z: number } }

-- Curated spots on the flat central area (x 20..80, z 576..646), away from nodes, chests,
-- totems, Vault, guardian, bells, Echo spawns, dock and boards. Decor never collides.
local PLACEMENTS: { Placement } = {
	{ id = "1", position = { x = 24, y = 5, z = 606 } },
	{ id = "2", position = { x = 30, y = 5, z = 634 } },
	{ id = "3", position = { x = 44, y = 5, z = 576 } },
	{ id = "4", position = { x = 42, y = 5, z = 646 } },
	{ id = "5", position = { x = 78, y = 5, z = 586 } },
	{ id = "6", position = { x = 82, y = 5, z = 608 } },
	{ id = "7", position = { x = 94, y = 5, z = 632 } },
	{ id = "8", position = { x = 42, y = 5, z = 624 } },
}

local BiomeKit = {}
BiomeKit.PLACEMENTS = PLACEMENTS

local function toneColor3(tint: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(tint.r, tint.g, tint.b)
end

function BiomeKit.build(
	parent: Instance,
	biomeId: string,
	modelId: string,
	position: { x: number, y: number, z: number }
): Model?
	local spec = BiomeKits.get(biomeId, modelId)
	if spec == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Kit_" .. spec.id
	model:SetAttribute("BiomeId", biomeId)
	model:SetAttribute("KitId", spec.id)
	model:SetAttribute("KitName", spec.name)
	model:SetAttribute("Category", spec.category)
	model:SetAttribute("TonesPerFace", BiomeKits.TONES_PER_FACE)
	model:SetAttribute("PositionX", position.x)
	model:SetAttribute("PositionY", position.y)
	model:SetAttribute("PositionZ", position.z)

	-- Imported voxel MeshPart when its GLB template exists (accented kit ids map to ASCII ids).
	local voxelDef = VoxelModelDefs.forKit(biomeId, spec.id)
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
		local base = BiomeKits.color(biomeId, box.color)
		local tones = BiomeKits.tones(base)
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
		part:SetAttribute("BiomePalette", "BiomeKits")
		part:SetAttribute("Tint1", toneColor3(tones[1]))
		part:SetAttribute("Tint2", toneColor3(tones[2]))
		part:SetAttribute("Tint3", toneColor3(tones[3]))
		part:SetAttribute("Tint4", toneColor3(tones[4]))
		part.Parent = model
	end

	model.Parent = parent
	return model
end

function BiomeKit.buildAll(island: Instance, biomeId: string): Model?
	local specs = BiomeKits.modelsFor(biomeId)
	if #specs == 0 then
		return nil
	end
	local folderName = "Kit" .. biomeId
	local existing = island:FindFirstChild(folderName)
	if existing ~= nil then
		existing:Destroy()
	end
	local folder = Instance.new("Model")
	folder.Name = folderName
	folder:SetAttribute("BiomeId", biomeId)
	local count = 0
	local totalTriangles = 0
	local meshParts = 0
	local voxelCount = 0
	local proceduralCount = 0
	for index, spec in specs do
		local placement = PLACEMENTS[(index - 1) % #PLACEMENTS + 1]
		local model = BiomeKit.build(folder, biomeId, spec.id, placement.position)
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

return BiomeKit
