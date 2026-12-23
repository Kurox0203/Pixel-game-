-- Headless tests for the procedural Forêt kit (15 models, 4 tints per face, budgets) and for
-- station quays 2 to 8 (compact station modules next to the detailed quay 1).

local Harness = require("./ServerHarness")
local ProceduralKit = require("../../src/shared/Game/ProceduralKit")
local AssetBudget = require("../../src/shared/Game/AssetBudget")

local function colorNear(color, r, g, b, tolerance): boolean
	local limit = tolerance or 0.01
	return math.abs(color.R * 255 - r) <= limit
		and math.abs(color.G * 255 - g) <= limit
		and math.abs(color.B * 255 - b) <= limit
end

return function(t)
	t:test("Forêt kit builds 15 tinted models inside the island triangle budget", function()
		local h = Harness.new({ players = { "Alice" } })
		local island = h.island
		local kit = island:FindFirstChild("KitForet")
		t:isTrue(kit ~= nil, "KitForet model exists")
		t:equal(kit:GetAttribute("KitModelCount"), #ProceduralKit.FORET_MODELS)
		t:isTrue(#ProceduralKit.FORET_MODELS >= 15)
		t:equal(kit:GetAttribute("TonesPerFace"), 4)
		t:equal(kit:GetAttribute("MeshParts"), 0)

		local seen: { [string]: boolean } = {}
		local total = 0
		local modelCount = 0
		for _, child in kit:GetChildren() do
			if child:IsA("Model") then
				modelCount += 1
				local id = child:GetAttribute("KitId")
				local spec = ProceduralKit.get(id)
				t:isTrue(spec ~= nil, "known kit id " .. tostring(id))
				if spec ~= nil then
					seen[id] = true
					t:equal(child.Name, "Kit_" .. id)
					t:equal(child:GetAttribute("Triangles"), spec.triangles)
					t:equal(child:GetAttribute("PartCount"), spec.parts)
					t:equal(child:GetAttribute("TonesPerFace"), 4)
					t:equal(child:GetAttribute("MeshParts"), 0)
					t:equal(child:GetAttribute("Category"), spec.category)
					local px = child:GetAttribute("PositionX")
					local pz = child:GetAttribute("PositionZ")
					t:isTrue(px >= -36 and px <= 124 and pz >= 520 and pz <= 680, "placed inside the island")
					local parts = 0
					for _, part in child:GetChildren() do
						if part:IsA("BasePart") then
							parts += 1
							t:isTrue(part.Anchored == true)
							t:isFalse(part.CanCollide, "kit decor never blocks gameplay")
							t:isFalse(part.CanQuery)
							t:equal(part:GetAttribute("TonesPerFace"), 4)
							local tint1 = part:GetAttribute("Tint1")
							local tint2 = part:GetAttribute("Tint2")
							local tint3 = part:GetAttribute("Tint3")
							local tint4 = part:GetAttribute("Tint4")
							t:isTrue(tint1 ~= nil and tint2 ~= nil and tint3 ~= nil and tint4 ~= nil)
							t:isTrue(
								tint1.R < tint2.R and tint2.R < tint3.R and tint3.R < tint4.R,
								"4 ordered tints on " .. part.Name
							)
						end
					end
					t:equal(parts, spec.parts, id .. " part count")
					total += spec.triangles
				end
			end
		end
		t:equal(modelCount, #ProceduralKit.FORET_MODELS)
		t:equal(total, kit:GetAttribute("Triangles"))
		for _, spec in ProceduralKit.FORET_MODELS do
			t:isTrue(seen[spec.id] == true, "model placed: " .. spec.id)
		end

		local shroomCap = kit:FindFirstChild("Kit_champignon_geant_sporange"):FindFirstChild("ShroomA_Cap1")
		t:isTrue(shroomCap ~= nil)
		t:isTrue(colorNear(shroomCap.Color, 235, 140, 72), "kit palette uses the Forêt colors")

		-- The whole island (terrain + props + gameplay + kit) still fits the 25 000 triangle target.
		local triangles = 0
		for _, descendant in island:GetDescendants() do
			if descendant:IsA("BasePart") then
				triangles += 12
			end
		end
		local budget = AssetBudget.validateIslandTriangles(triangles)
		t:equal(#budget.errors, 0, table.concat(budget.errors, "; "))
		t:equal(#budget.warnings, 0, table.concat(budget.warnings, "; "))
		t:isTrue(triangles <= AssetBudget.ISLAND_TARGET, "island stays under 25 000 triangles")
		t:isTrue(triangles >= 400 * 12 + total, "kit triangles are counted in the island budget")
	end)

	t:test("station builds quays 2 to 8 as modules next to the detailed quay 1", function()
		local h = Harness.new({ players = { "Alice" } })
		local station = h.station
		t:equal(station:GetAttribute("QuayCount"), 8)
		local quay1 = station:FindFirstChild("Quay")
		t:isTrue(quay1 ~= nil)
		t:equal(quay1:GetAttribute("Number"), 1)
		t:equal(quay1:GetAttribute("Length"), 70)
		t:equal(quay1:GetAttribute("TopY"), 5.02)
		t:isTrue(quay1:FindFirstChild("QuayDeck") ~= nil and quay1:FindFirstChild("QuayBenchSeat") ~= nil)
		t:isNil(quay1:GetAttribute("ModuleType"), "quay 1 keeps its phase 2 detailed model")

		local row = AssetBudget.getAsset("station_module")
		t:isTrue(row ~= nil)
		for number = 2, 8 do
			local quay = station:FindFirstChild("Quay_" .. number)
			t:isTrue(quay ~= nil, "Quay_" .. number .. " exists")
			if quay ~= nil then
				t:equal(quay:GetAttribute("Number"), number)
				t:equal(quay:GetAttribute("Length"), 70)
				t:equal(quay:GetAttribute("TopY"), 5.02)
				t:equal(quay:GetAttribute("ModuleType"), "StationModule")
				t:equal(quay:GetAttribute("TonesPerFace"), 4)
				t:equal(quay:GetAttribute("MeshParts"), 0)
				local parts = 0
				for _, child in quay:GetChildren() do
					if child:IsA("BasePart") then
						parts += 1
						t:isTrue(child.Anchored == true)
						t:equal(child:GetAttribute("TonesPerFace"), 4)
						t:isTrue(child:FindFirstChildOfClass("ProximityPrompt") == nil, "no prompt on quay modules")
					end
				end
				t:equal(parts, 10, "compact module has 10 parts")
				t:equal(quay:GetAttribute("Triangles"), parts * 12)
				t:isTrue(
					quay:GetAttribute("Triangles") > 0 and quay:GetAttribute("Triangles") <= row.target,
					"quay module within the station_module target"
				)
				t:isTrue(quay:FindFirstChild("QuayDeck") ~= nil)
				t:isTrue(quay:FindFirstChild("QuayNumberBoard") ~= nil)
				t:isTrue(quay:FindFirstChild("QuayFlag") ~= nil)
				t:isTrue(quay:FindFirstChild("QuayLampGlow") ~= nil)
				t:isTrue(quay:FindFirstChild("QuayBenchSeat") ~= nil)
			end
		end
		for _, child in station:GetChildren() do
			if string.sub(child.Name, 1, 5) == "Quay_" then
				local number = tonumber(string.sub(child.Name, 6)) or 0
				t:isTrue(number >= 2 and number <= 8, "no stray quay module: " .. child.Name)
			end
		end
	end)
end
