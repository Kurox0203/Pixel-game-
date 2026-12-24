--!strict
-- BLOCK EXPRESS — phase 8 localization controller: active language (fr/en), translate(key, vars),
-- change listeners so open screens can re-render without reloading. Backed by Shared.UI.Strings.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Strings = require(ReplicatedStorage.Shared.UI.Strings)
local SettingsRules = require(ReplicatedStorage.Shared.UI.SettingsRules)

export type Localization = {
	language: string,
	t: (self: Localization, key: string, vars: { [string]: any }?) -> string,
	localize: (self: Localization, text: string) -> string,
	itemName: (self: Localization, id: string?, fallback: string?) -> string,
	has: (self: Localization, key: string) -> boolean,
	setLanguage: (self: Localization, language: string) -> boolean,
	onChange: (self: Localization, listener: (string) -> ()) -> () -> (),
}

local LocalizationController = {}
LocalizationController.__index = LocalizationController

function LocalizationController.new(initialLanguage: string?): any
	local language = initialLanguage or "fr"
	if table.find(SettingsRules.LANGUAGES, language) == nil then
		language = "fr"
	end
	local self: any = setmetatable({
		language = language,
		_listeners = {},
	}, LocalizationController)
	return self
end

function LocalizationController.t(self: any, key: string, vars: { [string]: any }?): string
	return Strings.translate(self.language, key, vars)
end

function LocalizationController.localize(self: any, text: string): string
	return Strings.localizeReward(self.language, text)
end

function LocalizationController.itemName(self: any, id: string?, fallback: string?): string
	return Strings.itemName(self.language, id, fallback)
end

function LocalizationController.has(self: any, key: string): boolean
	return Strings.hasKey(self.language, key)
end

function LocalizationController.setLanguage(self: any, language: string): boolean
	if table.find(SettingsRules.LANGUAGES, language) == nil or language == self.language then
		return false
	end
	self.language = language
	for _, listener in table.clone(self._listeners) do
		pcall(listener, language)
	end
	return true
end

function LocalizationController.onChange(self: any, listener: (string) -> ()): () -> ()
	table.insert(self._listeners, listener)
	return function()
		local index = table.find(self._listeners, listener)
		if index ~= nil then
			table.remove(self._listeners, index)
		end
	end
end

return LocalizationController
