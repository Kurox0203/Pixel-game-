--!strict
-- Loads the voxel models imported into Roblox as MeshParts and returns clones for the world
-- builders. Roblox cannot read a GLB file at runtime: each GLB is imported once in Studio
-- (File -> Import 3D) and stored as a template in ReplicatedStorage.Assets.VoxelModels, named
-- after its file id (`arbre_geant_sylve`, `wagon_maison`, `totem_foret`, ...). A template is
-- either a MeshPart with that name or a Model with that name holding one MeshPart.
--
-- When a template is missing, every caller keeps its procedural Parts, so the game boots and
-- plays with or without the import. Builders call reset() at the start of a world build so a
-- template added in Studio is picked up on the next Play without republishing the code.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VoxelModelDefs = require(ReplicatedStorage.Shared.Game.VoxelModelDefs)

export type BasePosition = { x: number, y: number, z: number }

export type SpawnOptions = {
	name: string?,
	collide: boolean?,
	touch: boolean?,
	query: boolean?,
	transparency: number?,
	yaw: number?,
}

local VoxelModels: any = {}

local rootOverride: Instance? = nil
local resolvedRoot: Instance? = nil
local rootResolved = false
local templateCache: { [string]: MeshPart } = {}
local missingTemplates: { [string]: boolean } = {}

local function nameMatches(instance: Instance, id: string): boolean
	return instance.Name == id or instance.Name == id .. ".glb"
end

local function firstMeshPart(node: Instance): MeshPart?
	local candidate: any = node
	if candidate:IsA("MeshPart") then
		return candidate
	end
	for _, child in node:GetChildren() do
		local found = firstMeshPart(child)
		if found ~= nil then
			return found
		end
	end
	return nil
end

local function findTemplateContainer(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets ~= nil then
		local folder = assets:FindFirstChild("VoxelModels")
		if folder ~= nil then
			return folder
		end
	end
	local direct = ReplicatedStorage:FindFirstChild("VoxelModels")
	if direct ~= nil then
		return direct
	end
	local ok, serverStorage = pcall(function()
		return game:GetService("ServerStorage")
	end)
	if ok and serverStorage ~= nil then
		local storage: any = serverStorage
		local folder = storage:FindFirstChild("VoxelModels")
		if folder ~= nil then
			return folder
		end
	end
	return nil
end

local function getRoot(): Instance?
	if rootOverride ~= nil then
		return rootOverride
	end
	if not rootResolved then
		rootResolved = true
		resolvedRoot = findTemplateContainer()
	end
	return resolvedRoot
end

local function lookupTemplate(root: Instance, id: string): MeshPart?
	for _, child in root:GetChildren() do
		if nameMatches(child, id) then
			local mesh = firstMeshPart(child)
			if mesh ~= nil then
				return mesh
			end
		end
	end
	-- Studio may keep the import inside a wrapper model or folder: also accept a MeshPart named
	-- after the model anywhere under the VoxelModels folder.
	for _, descendant in root:GetDescendants() do
		local candidate: any = descendant
		if candidate:IsA("MeshPart") and nameMatches(candidate, id) then
			return candidate
		end
	end
	return nil
end

-- Clears the template cache. Call it at the start of each world build.
function VoxelModels.reset()
	templateCache = {}
	missingTemplates = {}
	rootResolved = false
	resolvedRoot = nil
end

-- Optional explicit container (tests and tools); nil restores the automatic lookup.
function VoxelModels.setRoot(root: Instance?)
	rootOverride = root
	VoxelModels.reset()
end

function VoxelModels.root(): Instance?
	return getRoot()
end

-- Returns the imported MeshPart template for a model id, or nil when it is not imported.
function VoxelModels.template(id: string): MeshPart?
	if type(id) ~= "string" or VoxelModelDefs.get(id) == nil then
		return nil
	end
	local cached = templateCache[id]
	if cached ~= nil then
		return cached
	end
	if missingTemplates[id] == true then
		return nil
	end
	local root = getRoot()
	if root == nil then
		missingTemplates[id] = true
		return nil
	end
	local found = lookupTemplate(root, id)
	if found == nil then
		missingTemplates[id] = true
		return nil
	end
	templateCache[id] = found
	return found
end

function VoxelModels.has(id: string): boolean
	return VoxelModels.template(id) ~= nil
end

-- Clones the template MeshPart and places it so the bottom-center of its bounding box sits at
-- `base` (GeoMeshy convention: 1 unit = 1 stud, base at y = 0, centered in x/z). Returns nil when
-- the model is not imported, so the caller can build its procedural fallback.
function VoxelModels.spawn(id: string, parent: Instance, base: BasePosition, options: SpawnOptions?): MeshPart?
	local def = VoxelModelDefs.get(id)
	if def == nil then
		return nil
	end
	local source = VoxelModels.template(id)
	if source == nil then
		return nil
	end
	local ok, result = pcall(function()
		return source:Clone()
	end)
	if not ok or result == nil then
		return nil
	end
	local mesh: any = result
	if not mesh:IsA("MeshPart") then
		return nil
	end

	local opts: SpawnOptions = options or {}
	mesh.Name = opts.name or id
	mesh.Anchored = true
	mesh.CanCollide = opts.collide == true
	mesh.CanTouch = opts.touch == true
	mesh.CanQuery = opts.query == true
	mesh.Massless = true
	mesh.Color = Color3.new(1, 1, 1)
	mesh.Material = Enum.Material.SmoothPlastic
	mesh.TopSurface = Enum.SurfaceType.Smooth
	mesh.BottomSurface = Enum.SurfaceType.Smooth
	mesh.Transparency = opts.transparency or 0

	local size = mesh.Size
	local height = if size.Y > 0 then size.Y else def.size.y
	local yaw = opts.yaw or 0
	mesh.CFrame = CFrame.new(base.x, base.y + height / 2, base.z) * CFrame.Angles(0, yaw, 0)
	mesh:SetAttribute("VoxelModelId", def.id)
	mesh:SetAttribute("VoxelTriangles", def.triangles)
	mesh.Parent = parent
	return mesh
end

return VoxelModels
