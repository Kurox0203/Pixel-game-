--!strict
-- BLOCK EXPRESS — phase 8 UI state controller: owns the last UiSync snapshot, applies optimistic
-- local updates, sends UiRequest / UiUpdate / ShopRequest / ShopEquip to the server and notifies
-- screens/listeners whenever the snapshot or settings change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SettingsRules = require(ReplicatedStorage.Shared.UI.SettingsRules)

export type State = {
	snapshot: any,
	settings: any,
	_listeners: { (any) -> () },
	_connections: { RBXScriptConnection },
	_heartbeat: RBXScriptConnection?,
	_attached: boolean,
	_requested: boolean,
}

local UIStateController = {}
UIStateController.__index = UIStateController

local function remotesFolder(): Instance?
	return ReplicatedStorage:FindFirstChild("Remotes")
end

local function remote(name: string): RemoteEvent?
	local folder = remotesFolder()
	if folder == nil then
		return nil
	end
	local event = folder:FindFirstChild(name)
	if event ~= nil and event:IsA("RemoteEvent") then
		return event
	end
	return nil
end

function UIStateController.new(snapshot: any?): any
	local initial = if type(snapshot) == "table" then snapshot else { loaded = false }
	local self: any = setmetatable({
		snapshot = initial,
		settings = SettingsRules.sanitize(if type(initial.settings) == "table" then initial.settings else nil),
		_listeners = {},
		_connections = {},
		_heartbeat = nil,
		_attached = false,
		_requested = false,
	}, UIStateController)
	return self
end

function UIStateController.onChange(self: any, listener: (any) -> ()): () -> ()
	table.insert(self._listeners, listener)
	return function()
		local index = table.find(self._listeners, listener)
		if index ~= nil then
			table.remove(self._listeners, index)
		end
	end
end

function UIStateController.emit(self: any, reason: string)
	for _, listener in table.clone(self._listeners) do
		pcall(listener, self.snapshot, reason)
	end
end

function UIStateController.fire(_self: any, name: string, ...: any): boolean
	local event = remote(name)
	if event == nil then
		return false
	end
	local args = table.pack(...)
	local ok = pcall(function()
		event:FireServer(table.unpack(args, 1, args.n))
	end)
	return ok
end

function UIStateController.requestSync(self: any)
	if not self._requested then
		self._requested = true
	end
	self:fire("UiRequest")
end

function UIStateController._applySnapshot(self: any, snapshot: any)
	if type(snapshot) ~= "table" then
		return
	end
	self.snapshot = snapshot
	if type(snapshot.settings) == "table" then
		self.settings = SettingsRules.sanitize(snapshot.settings)
	end
	self:emit("snapshot")
end

function UIStateController._tryAttach(self: any): boolean
	if self._attached then
		return true
	end
	local syncEvent = remote("UiSync")
	if syncEvent == nil then
		return false
	end
	self._attached = true
	table.insert(
		self._connections,
		syncEvent.OnClientEvent:Connect(function(snapshot: any)
			self:_applySnapshot(snapshot)
		end)
	)
	return true
end

function UIStateController.start(self: any)
	if self._heartbeat ~= nil then
		return
	end
	if self:_tryAttach() then
		self:requestSync()
	end
	self._heartbeat = RunService.Heartbeat:Connect(function()
		if not self._attached then
			if self:_tryAttach() then
				self:requestSync()
			end
		end
	end)
end

function UIStateController.stop(self: any)
	if self._heartbeat ~= nil then
		self._heartbeat:Disconnect()
		self._heartbeat = nil
	end
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	self._attached = false
	self._requested = false
end

function UIStateController.updateSettings(self: any, patch: any): boolean
	if type(patch) ~= "table" then
		return false
	end
	-- Optimistic local merge so toggles feel instant, then immediate server save + UiSync.
	local merged = table.clone(self.settings)
	for key, value in patch do
		merged[key] = value
	end
	self.settings = SettingsRules.sanitize(merged)
	if type(self.snapshot) == "table" then
		self.snapshot.settings = self.settings
	end
	self:emit("settings")
	return self:fire("UiUpdate", patch)
end

function UIStateController.setTrackedQuest(self: any, questId: any): boolean
	local holder = { ui = table.clone(self.settings) }
	local sanitized = SettingsRules.setTrackedQuest(holder, questId)
	self.settings.trackedQuestId = sanitized
	self.settings = SettingsRules.sanitize(self.settings)
	if type(self.snapshot) == "table" then
		self.snapshot.trackedQuest = sanitized
		if type(self.snapshot.settings) == "table" then
			self.snapshot.settings.trackedQuestId = sanitized
		end
	end
	self:emit("settings")
	return self:fire("UiUpdate", { trackedQuestId = sanitized })
end

function UIStateController.requestPurchase(self: any, itemId: string): boolean
	return self:fire("ShopRequest", itemId)
end

function UIStateController.equip(self: any, itemId: string): boolean
	return self:fire("ShopEquip", itemId)
end

function UIStateController.player(_self: any): Player?
	return Players.LocalPlayer
end

return UIStateController
