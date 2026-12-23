--!strict
-- Server-side validators. Nothing from a client payload is trusted without one of these checks.

local Validators = {}

function Validators.getRoot(player: Player): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root ~= nil and root:IsA("BasePart") then
		return root
	end
	return nil
end

function Validators.isNear(player: Player, position: Vector3, maxDistance: number): boolean
	local root = Validators.getRoot(player)
	if root == nil then
		return false
	end
	if maxDistance <= 0 then
		return false
	end
	return (root.Position - position).Magnitude <= maxDistance
end

function Validators.isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

return table.freeze(Validators)
