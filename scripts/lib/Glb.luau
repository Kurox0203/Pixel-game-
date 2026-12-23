-- Minimal GLB (binary glTF 2.0) inspector used by the asset audit and tests.
-- Reads the JSON chunk and derives the numbers Roblox uses on import: triangles and
-- MeshParts (the Roblox 3D Importer creates one MeshPart per mesh primitive).

local serde = require("@lune/serde")

local Glb = {}

local function u32(bytes: string, offset: number): number
	local a, b, c, d = string.byte(bytes, offset, offset + 3)
	if a == nil or b == nil or c == nil or d == nil then
		error("unexpected end of GLB file", 0)
	end
	return a + b * 256 + c * 65536 + d * 16777216
end

function Glb.inspect(bytes: string)
	if type(bytes) ~= "string" or #bytes < 20 then
		error("GLB too short", 0)
	end
	if string.sub(bytes, 1, 4) ~= "glTF" then
		error("not a GLB file (bad magic)", 0)
	end
	local version = u32(bytes, 5)
	if version ~= 2 then
		error("unsupported GLB version " .. tostring(version), 0)
	end
	if string.sub(bytes, 17, 20) ~= "JSON" then
		error("GLB first chunk is not JSON", 0)
	end
	local chunkLength = u32(bytes, 13)
	if 20 + chunkLength > #bytes then
		error("truncated GLB JSON chunk", 0)
	end
	local ok, json = pcall(serde.decode, "json", string.sub(bytes, 21, 20 + chunkLength))
	if not ok or type(json) ~= "table" then
		error("invalid GLB JSON chunk: " .. tostring(json), 0)
	end

	local accessors = if type(json.accessors) == "table" then json.accessors else {}
	local meshes = if type(json.meshes) == "table" then json.meshes else {}
	local attributeSet = {}
	local triangles = 0
	local primitives = 0

	for _, mesh in meshes do
		local meshPrimitives = if type(mesh) == "table" and type(mesh.primitives) == "table"
			then mesh.primitives
			else {}
		for _, primitive in meshPrimitives do
			primitives += 1
			local attributes = if type(primitive) == "table" and type(primitive.attributes) == "table"
				then primitive.attributes
				else {}
			for name in attributes do
				attributeSet[name] = true
			end
			-- glTF accessor indices are 0-based; JSON decoding stores arrays at 1-based Lua indices.
			local positionIndex = attributes.POSITION
			local positionAccessor = if type(positionIndex) == "number" then accessors[positionIndex + 1] else nil
			if type(positionAccessor) ~= "table" or type(positionAccessor.count) ~= "number" then
				error("GLB primitive has no POSITION accessor", 0)
			end
			if primitive.indices ~= nil then
				local indexAccessor = if type(primitive.indices) == "number"
					then accessors[primitive.indices + 1]
					else nil
				if type(indexAccessor) ~= "table" or type(indexAccessor.count) ~= "number" then
					error("GLB primitive has an invalid indices accessor", 0)
				end
				triangles += indexAccessor.count // 3
			else
				triangles += positionAccessor.count // 3
			end
		end
	end

	local attributes = {}
	for name in attributeSet do
		table.insert(attributes, name)
	end
	table.sort(attributes)

	return {
		version = version,
		generator = if type(json.asset) == "table" then json.asset.generator else nil,
		bytes = #bytes,
		meshes = #meshes,
		nodes = if type(json.nodes) == "table" then #json.nodes else 0,
		primitives = primitives,
		meshParts = primitives,
		triangles = triangles,
		materials = if type(json.materials) == "table" then #json.materials else 0,
		textures = if type(json.textures) == "table" then #json.textures else 0,
		images = if type(json.images) == "table" then #json.images else 0,
		attributes = attributes,
	}
end

return Glb
