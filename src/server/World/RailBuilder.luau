--!strict
-- Builds the gray-box rail along a RailPath as anchored segments. Server-side module.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RailPath = require(ReplicatedStorage.Shared.Game.RailPath)

export type Options = {
	parent: Instance?,
	segmentLength: number?,
	width: number?,
	thickness: number?,
	color: Color3?,
}

local RailBuilder = {}

local DEFAULTS = {
	segmentLength = 20,
	width = 10,
	thickness = 1,
	color = Color3.fromRGB(92, 96, 104),
}

function RailBuilder.build(path: RailPath.Path, options: Options?): Model
	local opts: Options = options or {}
	local parent = opts.parent or workspace
	local segmentLength = opts.segmentLength or DEFAULTS.segmentLength
	local width = opts.width or DEFAULTS.width
	local thickness = opts.thickness or DEFAULTS.thickness
	local color = opts.color or DEFAULTS.color

	if segmentLength <= 0 or width <= 0 or thickness <= 0 then
		error("RailBuilder: segmentLength, width and thickness must be positive", 2)
	end

	local existing = parent:FindFirstChild("Rail")
	if existing ~= nil then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Rail"

	local totalLength = path:getLength()
	local count = math.max(1, math.ceil(totalLength / segmentLength))
	local length = totalLength / count
	-- Rail top sits 1 stud below the path (path y = train floor top level).
	local drop = 1 + thickness / 2

	for index = 1, count do
		local centerDistance = (index - 0.5) * length
		local sample = path:sample(centerDistance)
		local part = Instance.new("Part")
		part.Name = string.format("Segment_%02d", index)
		part.Anchored = true
		part.Size = Vector3.new(width, thickness, length + 0.4)
		part.CFrame = CFrame.new(sample.position.x, sample.position.y, sample.position.z)
			* CFrame.Angles(0, sample.yaw, 0)
			* CFrame.new(0, -drop, 0)
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
	end

	model.Parent = parent
	return model
end

return RailBuilder
