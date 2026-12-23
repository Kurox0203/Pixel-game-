-- Cloud integration suite: builds procedural maps as real Roblox instances.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local MapGen = require(ReplicatedStorage.Shared.MapGen)
	local MapBuilder = require(ServerScriptService.Server.World.MapBuilder)

	t:test("MapBuilder creates floor, walls and spawns from generated data", function()
		local data = MapGen.generate({ seed = 1337, width = 24, height = 24 })
		local container = Instance.new("Folder")
		container.Name = "MapBuilderTest"
		container.Parent = ServerStorage
		local ok, err = pcall(function()
			local model = MapBuilder.build(data, { parent = container, origin = Vector3.new(0, 5, 0) })
			local floors = model:FindFirstChild("Floor")
			local walls = model:FindFirstChild("Walls")
			local spawns = model:FindFirstChild("Spawns")
			t:isTrue(model:IsA("Model"))
			t:isTrue(floors ~= nil and walls ~= nil and spawns ~= nil)
			t:equal(#floors:GetChildren(), data.floorCount)
			t:equal(#walls:GetChildren(), data.width * data.height - data.floorCount)
			t:equal(#spawns:GetChildren(), #data.spawns)
			t:equal(model:GetAttribute("Seed"), 1337)
			t:equal(model:GetAttribute("Width"), 24)
			for _, part in floors:GetChildren() do
				t:isTrue(part:IsA("Part"))
				t:isTrue(part.Anchored)
				t:isTrue(math.abs(part.Position.Y - 4.5) < 0.001, "floor top sits at origin.Y")
			end
			for _, spawn in spawns:GetChildren() do
				t:isTrue(spawn:IsA("SpawnLocation"))
				t:isTrue(spawn.Anchored)
				t:isTrue(math.abs(spawn.Position.Y - 5.5) < 0.001, "spawn sits above the floor")
			end
		end)
		container:Destroy()
		if not ok then
			error(err, 0)
		end
	end)

	t:test("MapBuilder rejects inconsistent map data with a clear error", function()
		local data = MapGen.generate({ seed = 7, width = 16, height = 16 })
		data.tiles[1][1] = 99
		local container = Instance.new("Folder")
		container.Parent = ServerStorage
		local ok, err = pcall(function()
			MapBuilder.build(data, { parent = container })
		end)
		container:Destroy()
		t:isFalse(ok)
		t:isTrue(
			string.find(tostring(err), "unknown tile value 99", 1, true) ~= nil,
			"error should name the tile value"
		)
	end)
end
