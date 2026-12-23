--!strict
-- Template: client system (LocalScript or ModuleScript child of src/client/init.client.luau).
-- Client entry code runs once; create UI from here or from modules under src/client/ui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared:WaitForChild("Core"):WaitForChild("Logger"))

local logger = Logger.new("ExampleClientFeature")

local function start()
	local player = Players.LocalPlayer
	if player == nil then
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		player = Players.LocalPlayer
	end
	logger.info("Client feature started", { playerName = player.Name })
end

start()
