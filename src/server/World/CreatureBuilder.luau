--!strict
-- Builds Echo rigs from CreatureDefs. When the species voxel model is imported as a MeshPart
-- template, the Body is that MeshPart clone (vertex colors) and only the rarity VFX and the
-- 3 chroma trail Parts are added; otherwise the full procedural rig of tinted Parts is built
-- (1 Part = 12 triangles, 0 MeshPart, 4 tints per face: TonesPerFace = 4, Tint1..Tint4).
-- Also provides visibility/chroma helpers for CreatureService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CreatureDefs = require(ReplicatedStorage.Shared.Config.CreatureDefs)
local VoxelModelDefs = require(ReplicatedStorage.Shared.Game.VoxelModelDefs)
local VoxelModels = require(script.Parent.VoxelModels)

export type PartEntry = {
	part: BasePart,
	box: any,
	baseColor: { number },
}

export type Bundle = {
	model: Model,
	def: any,
	parts: { PartEntry },
	root: BasePart,
	position: { x: number, y: number, z: number },
	trail: { BasePart },
}

local CreatureBuilder = {}

local TINT_LEVELS = { 0.78, 0.90, 1.0, 1.12 }

local function roundChannel(value: number): number
	return math.max(0, math.min(255, math.floor(value + 0.5)))
end

local function tones(rgb: { number }): { { number } }
	local out: { { number } } = {}
	for _, level in TINT_LEVELS do
		table.insert(out, {
			roundChannel(rgb[1] * level),
			roundChannel(rgb[2] * level),
			roundChannel(rgb[3] * level),
		})
	end
	return out
end

local function rgbToColor(rgb: { number }): Color3
	return Color3.fromRGB(roundChannel(rgb[1]), roundChannel(rgb[2]), roundChannel(rgb[3]))
end

local function rgbToHsv(r: number, g: number, b: number): (number, number, number)
	local rn, gn, bn = r / 255, g / 255, b / 255
	local maxValue = math.max(rn, math.max(gn, bn))
	local minValue = math.min(rn, math.min(gn, bn))
	local delta = maxValue - minValue
	local hue = 0
	if delta > 0 then
		if maxValue == rn then
			hue = ((gn - bn) / delta) % 6
		elseif maxValue == gn then
			hue = (bn - rn) / delta + 2
		else
			hue = (rn - gn) / delta + 4
		end
		hue /= 6
	end
	local saturation = if maxValue > 0 then delta / maxValue else 0
	return hue, saturation, maxValue
end

local function hsvToRgb(h: number, s: number, v: number): { number }
	local hue = h % 1
	local i = math.floor(hue * 6)
	local f = hue * 6 - i
	local p = v * (1 - s)
	local q = v * (1 - f * s)
	local t = v * (1 - (1 - f) * s)
	local r, g, b
	local index = i % 6
	if index == 0 then
		r, g, b = v, t, p
	elseif index == 1 then
		r, g, b = q, v, p
	elseif index == 2 then
		r, g, b = p, v, t
	elseif index == 3 then
		r, g, b = p, q, v
	elseif index == 4 then
		r, g, b = t, p, v
	else
		r, g, b = v, p, q
	end
	return { roundChannel(r * 255), roundChannel(g * 255), roundChannel(b * 255) }
end

local function shiftHue(rgb: { number }, delta: number): { number }
	local h, s, v = rgbToHsv(rgb[1], rgb[2], rgb[3])
	if s <= 0 then
		-- Greys/whites get a soft prismatic tint instead of staying flat.
		return hsvToRgb(delta, 0.35, math.min(1, v + 0.08))
	end
	return hsvToRgb(h + delta, math.min(1, s * 1.05), math.min(1, v * 1.05))
end

local function rainbow(hue: number): { number }
	return hsvToRgb(hue / 360, 0.72, 1)
end

local function applyPartColor(entry: PartEntry, rgb: { number })
	local part = entry.part
	local shades = tones(rgb)
	part.Color = rgbToColor(shades[3])
	part:SetAttribute("TonesPerFace", 4)
	part:SetAttribute("Tint1", rgbToColor(shades[1]))
	part:SetAttribute("Tint2", rgbToColor(shades[2]))
	part:SetAttribute("Tint3", rgbToColor(shades[3]))
	part:SetAttribute("Tint4", rgbToColor(shades[4]))
end

local function isTrailName(name: string): boolean
	return string.sub(name, 1, 16) == "VFX_RainbowTrail"
end

local function defaultTransparency(box: any): number
	local name = box.name
	if isTrailName(name) then
		return 1
	end
	if name == "VFX_LightColumn" then
		return 0.45
	elseif name == "VFX_Aura" then
		return 0.3
	elseif name == "VFX_ColumnBase" then
		return 0.2
	elseif name == "VFX_Crown" or name == "VFX_Spark" then
		return 0.1
	end
	return 0
end

function CreatureBuilder.build(def: any, options: any?): Bundle
	local opts = options or {}
	local position = opts.position or def.spawn or { x = 0, y = 0, z = 0 }
	local chroma = opts.chroma == true
	local model = Instance.new("Model")
	model.Name = "Echo_" .. def.id
	model:SetAttribute("SpeciesId", def.id)
	model:SetAttribute("EchoName", def.name)
	model:SetAttribute("Biome", def.biome)
	model:SetAttribute("Zone", def.zone)
	model:SetAttribute("Rarity", def.rarity)
	model:SetAttribute("Bait", def.bait)
	model:SetAttribute("PartCount", def.parts)
	model:SetAttribute("Triangles", def.triangles)
	model:SetAttribute("MeshParts", 0)
	model:SetAttribute("Source", "Procedural")
	model:SetAttribute("TonesPerFace", 4)
	model:SetAttribute("SpawnPointX", position.x)
	model:SetAttribute("SpawnPointY", position.y)
	model:SetAttribute("SpawnPointZ", position.z)
	model:SetAttribute("Active", false)
	model:SetAttribute("AnimState", "idle")
	model:SetAttribute("Chroma", chroma)

	local bundle: Bundle = {
		model = model,
		def = def,
		parts = {},
		root = nil :: any,
		position = { x = position.x, y = position.y, z = position.z },
		trail = {},
	}

	-- Imported voxel MeshPart: replaces the body boxes; rarity VFX and the 3 chroma trail Parts
	-- are still built so gameplay visuals keep working. Falls back to all procedural boxes.
	local voxelDef = VoxelModelDefs.forEcho(def.id)
	local mesh: MeshPart? = nil
	if voxelDef ~= nil then
		mesh = VoxelModels.spawn(
			voxelDef.id,
			model,
			{ x = position.x, y = position.y, z = position.z },
			{ name = "Body", collide = false, touch = false, query = false }
		)
	end
	local usingVoxel = mesh ~= nil
	local extraParts = 0

	if mesh ~= nil and voxelDef ~= nil then
		local height = mesh.Size.Y
		if height <= 0 then
			height = voxelDef.size.y
		end
		-- Synthetic rig box: CreatureService animates entries at center.X/Z + pos and baseY + pos[2].
		local meshBox = {
			name = "Body",
			size = { 2.2, height, 3.0 },
			pos = { 0, height / 2, 0 },
			color = { 255, 255, 255 },
			vfx = false,
		}
		local meshEntry: PartEntry = { part = mesh, box = meshBox, baseColor = { 255, 255, 255 } }
		applyPartColor(meshEntry, meshEntry.baseColor)
		table.insert(bundle.parts, meshEntry)
		bundle.root = mesh
	end

	for _, box in def.rig.boxes do
		local include = if usingVoxel then (box.vfx == true or isTrailName(box.name)) else true
		if include then
			local part = Instance.new("Part")
			part.Name = box.name
			part.Anchored = true
			part.Size = Vector3.new(box.size[1], box.size[2], box.size[3])
			part.CFrame = CFrame.new(position.x + box.pos[1], position.y + box.pos[2], position.z + box.pos[3])
			part.Material = Enum.Material.SmoothPlastic
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part:SetAttribute("VFX", box.vfx == true)
			part:SetAttribute("BaseTransparency", defaultTransparency(box))
			part.Transparency = defaultTransparency(box)
			local entry: PartEntry =
				{ part = part, box = box, baseColor = { box.color[1], box.color[2], box.color[3] } }
			applyPartColor(entry, entry.baseColor)
			part.Parent = model
			table.insert(bundle.parts, entry)
			if box.name == "Body" then
				bundle.root = part
			end
			if isTrailName(box.name) then
				table.insert(bundle.trail, part)
			end
			if usingVoxel then
				extraParts += 1
			end
		end
	end

	if bundle.root == nil then
		bundle.root = bundle.parts[1].part
	end
	model.PrimaryPart = bundle.root
	bundle.parts[1].part.Parent = model

	if usingVoxel and voxelDef ~= nil then
		model:SetAttribute("Source", "Voxel")
		model:SetAttribute("VoxelModelId", voxelDef.id)
		model:SetAttribute("PartCount", #bundle.parts)
		model:SetAttribute("Triangles", voxelDef.triangles + extraParts * 12)
		model:SetAttribute("MeshParts", 1)
	end

	CreatureBuilder.applyChroma(bundle, chroma)
	if opts.parent ~= nil then
		model.Parent = opts.parent
	end
	return bundle
end

function CreatureBuilder.setVisible(bundle: Bundle, visible: boolean)
	for _, entry in bundle.parts do
		local transparency = tonumber(entry.part:GetAttribute("BaseTransparency")) or 0
		entry.part.Transparency = if visible then transparency else 1
	end
end

-- Switches a rig between its natural colors and its prismatic chroma variant. Also controls the
-- rainbow trail visibility (Transparency 0.15 when chroma, 1 otherwise).
function CreatureBuilder.applyChroma(bundle: Bundle, chroma: boolean)
	bundle.model:SetAttribute("Chroma", chroma == true)
	local trailIndex = 0
	for _, entry in bundle.parts do
		local name = entry.box.name
		if isTrailName(name) then
			trailIndex += 1
			local baseTransparency = if chroma then 0.15 else 1
			entry.part:SetAttribute("BaseTransparency", baseTransparency)
			entry.part.Transparency = baseTransparency
			local trailColors = { { 246, 110, 128 }, { 250, 214, 110 }, { 116, 214, 246 } }
			local rgb = trailColors[(trailIndex - 1) % #trailColors + 1]
			entry.baseColor = { rgb[1], rgb[2], rgb[3] }
			applyPartColor(entry, entry.baseColor)
		elseif chroma then
			applyPartColor(entry, shiftHue(entry.baseColor, 0.38))
		else
			applyPartColor(entry, entry.baseColor)
		end
	end
end

-- Animates the rainbow trail colors for a chroma Echo (hue in degrees).
function CreatureBuilder.applyHue(bundle: Bundle, hue: number)
	if bundle.model:GetAttribute("Chroma") ~= true then
		return
	end
	local trailIndex = 0
	for _, entry in bundle.parts do
		if isTrailName(entry.box.name) then
			trailIndex += 1
			local rgb = rainbow(hue + (trailIndex - 1) * 120)
			entry.baseColor = { rgb[1], rgb[2], rgb[3] }
			applyPartColor(entry, rgb)
		end
	end
end

function CreatureBuilder.buildAll(parent: Instance): { [string]: Bundle }
	local out: { [string]: Bundle } = {}
	for _, def in CreatureDefs.ALL do
		local bundle = CreatureBuilder.build(def, { parent = parent })
		out[def.id] = bundle
	end
	return out
end

return CreatureBuilder
