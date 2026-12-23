--!strict
-- Ordered lifecycle for systems (init -> start -> stop). Pure Luau: no Roblox APIs.
--
-- A system is a table: { name: string, init?: (context) -> (), start?: (context) -> (), stop?: (context) -> () }.
-- init and start run in registration order; stop runs in reverse registration order.

export type Context = { [string]: any }

export type System = {
	name: string,
	init: ((context: Context) -> ())?,
	start: ((context: Context) -> ())?,
	stop: ((context: Context) -> ())?,
}

export type State = "idle" | "initialized" | "started" | "stopped"

type Phase = "init" | "start" | "stop"

export type Lifecycle = {
	context: Context,
	register: (self: Lifecycle, system: System) -> Lifecycle,
	init: (self: Lifecycle) -> (),
	start: (self: Lifecycle) -> (),
	stop: (self: Lifecycle) -> (),
	getState: (self: Lifecycle) -> State,
	getSystems: (self: Lifecycle) -> { System },
}

local Lifecycle = {}

local function getHandler(system: System, phase: Phase): ((Context) -> ())?
	if phase == "init" then
		return system.init
	elseif phase == "start" then
		return system.start
	end
	return system.stop
end

local function runPhase(system: System, phase: Phase, context: Context): (boolean, string?)
	local handler = getHandler(system, phase)
	if handler == nil then
		return true, nil
	end
	local fn = handler :: (Context) -> ()
	local ok, err = pcall(fn, context)
	if not ok then
		return false, string.format("System '%s' failed during %s: %s", system.name, phase, tostring(err))
	end
	return true, nil
end

function Lifecycle.new(context: Context?): Lifecycle
	local ctx: Context = context or {}
	local systems: { System } = {}
	local registeredNames: { [string]: boolean } = {}
	local state: State = "idle"

	local api: Lifecycle
	api = {
		context = ctx,

		register = function(_self: Lifecycle, system: System): Lifecycle
			if type(system) ~= "table" then
				error("Lifecycle: system must be a table", 2)
			end
			local raw = system :: any
			local name = raw.name
			if type(name) ~= "string" or name == "" then
				error("Lifecycle: system.name must be a non-empty string", 2)
			end
			if registeredNames[name] then
				error(string.format("Lifecycle: system '%s' is already registered", name), 2)
			end
			for _, phase in { "init", "start", "stop" } do
				local handler = raw[phase]
				if handler ~= nil and type(handler) ~= "function" then
					error(string.format("Lifecycle: system '%s' field '%s' must be a function", name, phase), 2)
				end
			end
			if state ~= "idle" then
				error(string.format("Lifecycle: cannot register '%s' from state '%s'", name, state), 2)
			end
			registeredNames[name] = true
			table.insert(systems, system)
			return api
		end,

		init = function(_self: Lifecycle)
			if state ~= "idle" then
				error(string.format("Lifecycle: init() is not allowed from state '%s'", state), 2)
			end
			for _, system in systems do
				local ok, err = runPhase(system, "init", ctx)
				if not ok then
					error(err or "Lifecycle: unknown init error", 0)
				end
			end
			state = "initialized"
		end,

		start = function(_self: Lifecycle)
			if state ~= "initialized" then
				error(string.format("Lifecycle: start() is not allowed from state '%s'", state), 2)
			end
			for _, system in systems do
				local ok, err = runPhase(system, "start", ctx)
				if not ok then
					error(err or "Lifecycle: unknown start error", 0)
				end
			end
			state = "started"
		end,

		stop = function(_self: Lifecycle)
			if state ~= "started" then
				error(string.format("Lifecycle: stop() is not allowed from state '%s'", state), 2)
			end
			local failures: { string } = {}
			for index = #systems, 1, -1 do
				local ok, err = runPhase(systems[index], "stop", ctx)
				if not ok and err ~= nil then
					table.insert(failures, err)
				end
			end
			state = "stopped"
			if #failures > 0 then
				error(table.concat(failures, "\n"), 0)
			end
		end,

		getState = function(_self: Lifecycle): State
			return state
		end,

		getSystems = function(_self: Lifecycle): { System }
			return table.clone(systems)
		end,
	}

	return api
end

return Lifecycle
