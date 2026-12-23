--!strict
-- Client-only HUD for the phase 1 prototype: phase banner, hint, leaderstat counters and toast
-- notifications. Reads the server-owned ReplicatedStorage.ExpeditionState attributes and the
-- Remotes.Notify RemoteEvent; it never decides any rule.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

export type Hud = {
	start: (self: Hud) -> (),
	stop: (self: Hud) -> (),
}

local HarvestHud = {}

local INK = Color3.fromRGB(38, 42, 54)
local CREAM = Color3.fromRGB(248, 240, 224)
local CORAL = Color3.fromRGB(232, 106, 74)
local GAIN = Color3.fromRGB(46, 122, 84)
local WARN = Color3.fromRGB(176, 68, 52)
local WHITE = Color3.fromRGB(255, 255, 255)

local PANEL_WIDTH = 520
local PANEL_HEIGHT = 112
local TOAST_SECONDS = 2.5

local PHASE_FALLBACK_TITLE = "Gare de départ"
local PHASE_FALLBACK_HINT = "Approchez-vous du tableau des départs et maintenez E pour lancer le convoi."

local function describePhase(phase: string, countdown: number, biomeName: string): (string, string)
	if phase == "Boarding" then
		return string.format("Embarquement — départ dans %d s", math.max(0, countdown)),
			"Restez dans le train, le convoi va partir."
	elseif phase == "Travel" then
		return "En route vers " .. biomeName, "Le trajet dure environ 10 secondes. Restez dans la voiture."
	elseif phase == "Exploring" then
		return biomeName .. " — récoltez les ressources",
			"Maintenez E sur les 3 nœuds colorés. Ouvrez le coffre doré, puis le tableau de retour (corail)."
	elseif phase == "Returning" then
		return "Retour vers la gare…", "Le convoi rentre à la gare."
	end
	return PHASE_FALLBACK_TITLE, "Approchez-vous du tableau des départs (corail) et maintenez E pour lancer le convoi."
end

local function readStat(folder: Instance, name: string): number
	local value = folder:FindFirstChild(name)
	if value ~= nil and value:IsA("IntValue") then
		return value.Value
	end
	return 0
end

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end

local function newLabel(
	name: string,
	parent: Instance,
	position: UDim2,
	size: UDim2,
	font: Enum.Font,
	textSize: number,
	color: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.RichText = false
	label.Parent = parent
	return label
end

function HarvestHud.new(): Hud
	local connection: RBXScriptConnection? = nil
	local notifyConnection: RBXScriptConnection? = nil
	local toastUntil = 0
	local refreshElapsed = 0
	local notifyEvent: RemoteEvent? = nil

	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BlockExpressHud")
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BlockExpressHud"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 10
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 12)
	panel.Size = UDim2.fromOffset(PANEL_WIDTH, PANEL_HEIGHT)
	panel.BackgroundColor3 = CREAM
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Parent = screenGui
	addCorner(panel, 14)
	addStroke(panel, INK, 3)

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.AnchorPoint = Vector2.new(0, 0.5)
	accent.Position = UDim2.fromScale(0, 0.5)
	accent.Size = UDim2.fromOffset(8, PANEL_HEIGHT - 28)
	accent.BackgroundColor3 = CORAL
	accent.BorderSizePixel = 0
	accent.Parent = panel
	addCorner(accent, 4)

	local title =
		newLabel("Title", panel, UDim2.fromOffset(22, 8), UDim2.new(1, -40, 0, 28), Enum.Font.GothamBold, 20, CORAL)
	title.Text = PHASE_FALLBACK_TITLE

	local hint = newLabel("Hint", panel, UDim2.fromOffset(22, 36), UDim2.new(1, -40, 0, 42), Enum.Font.Gotham, 14, INK)
	hint.TextWrapped = true
	hint.TextYAlignment = Enum.TextYAlignment.Top
	hint.Text = PHASE_FALLBACK_HINT

	local stats =
		newLabel("Stats", panel, UDim2.fromOffset(22, 80), UDim2.new(1, -40, 0, 24), Enum.Font.GothamBold, 16, INK)
	stats.TextXAlignment = Enum.TextXAlignment.Right
	stats.Text = "Éclats : 0 · Coffres : 0"

	local toast = Instance.new("Frame")
	toast.Name = "Toast"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 12 + PANEL_HEIGHT + 8)
	toast.Size = UDim2.fromOffset(PANEL_WIDTH, 32)
	toast.BackgroundColor3 = INK
	toast.BorderSizePixel = 0
	toast.Visible = false
	toast.Parent = screenGui
	addCorner(toast, 16)
	addStroke(toast, CREAM, 2)

	local toastLabel =
		newLabel("ToastLabel", toast, UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, 0), Enum.Font.GothamBold, 15, WHITE)
	toastLabel.TextXAlignment = Enum.TextXAlignment.Center
	local toastStroke = toast:FindFirstChildOfClass("UIStroke")

	local function showToast(payload: any)
		if type(payload) ~= "table" or type(payload.text) ~= "string" then
			return
		end
		toastLabel.Text = payload.text
		if payload.kind == "gain" then
			toast.BackgroundColor3 = GAIN
		elseif payload.kind == "warn" then
			toast.BackgroundColor3 = WARN
		else
			toast.BackgroundColor3 = INK
		end
		if toastStroke ~= nil then
			toastStroke.Color = CREAM
		end
		toast.Visible = true
		toastUntil = os.clock() + TOAST_SECONDS
	end

	local function refresh()
		local stateFolder = ReplicatedStorage:FindFirstChild("ExpeditionState")
		local phase = "Station"
		local countdown = 0
		local biomeName = "Forêt de Sylve"
		if stateFolder ~= nil then
			local rawPhase = stateFolder:GetAttribute("Phase")
			if type(rawPhase) == "string" then
				phase = rawPhase
			end
			local rawCountdown = stateFolder:GetAttribute("Countdown")
			if type(rawCountdown) == "number" then
				countdown = rawCountdown
			end
			local rawBiome = stateFolder:GetAttribute("BiomeName")
			if type(rawBiome) == "string" then
				biomeName = rawBiome
			end
		end
		local phaseTitle, phaseHint = describePhase(phase, countdown, biomeName)
		title.Text = phaseTitle
		hint.Text = phaseHint

		local eclats = 0
		local coffres = 0
		local statsFolder = player:FindFirstChild("leaderstats")
		if statsFolder ~= nil then
			eclats = readStat(statsFolder, "Éclats")
			coffres = readStat(statsFolder, "Coffres")
		end
		stats.Text = string.format("Éclats : %d · Coffres : %d", eclats, coffres)

		if toast.Visible and os.clock() >= toastUntil then
			toast.Visible = false
		end

		-- Connect the notification event lazily: the server creates Remotes during its init.
		if notifyEvent == nil then
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if remotes ~= nil then
				local candidate = remotes:FindFirstChild("Notify")
				if candidate ~= nil and candidate:IsA("RemoteEvent") then
					notifyEvent = candidate
					local event = candidate
					notifyConnection = event.OnClientEvent:Connect(showToast)
				end
			end
		end
	end

	local api: Hud = {
		start = function(_self: Hud)
			if connection ~= nil then
				return
			end
			refresh()
			connection = RunService.Heartbeat:Connect(function(dt: number)
				refreshElapsed += math.min(math.max(dt, 0), 0.1)
				if refreshElapsed >= 0.1 then
					refreshElapsed = 0
					refresh()
				end
			end)
		end,

		stop = function(_self: Hud)
			if connection ~= nil then
				connection:Disconnect()
				connection = nil
			end
			if notifyConnection ~= nil then
				notifyConnection:Disconnect()
				notifyConnection = nil
			end
			if screenGui.Parent ~= nil then
				screenGui:Destroy()
			end
		end,
	}

	return api
end

return HarvestHud
