--!strict
-- BLOCK EXPRESS — pure secret state machine (phase 3, Forêt de Sylve).
-- The hidden clearing holds 3 totems. Each totem costs 1 Sève Cristalline per player; when the
-- three totems are lit for the same player, the Vault opens, Moussarbre wakes up and the player
-- receives the Noyau de Sylve. No Roblox API: usable from unit tests and from SecretService.

export type State = {
	activated: { boolean },
	solved: boolean,
}

export type Outcome = "activated" | "solved" | "already" | "missing_seve" | "solved_already" | "invalid"

local SecretRules = {}

SecretRules.TOTEM_COUNT = 3
SecretRules.TOTEM_COST = 1
SecretRules.SEVE_RESOURCE = "SeveCristalline"
SecretRules.REWARD_CORE = "NoyauDeSylve"
SecretRules.REWARD_SECRET = "Foret"

local function newState(): State
	return { activated = { false, false, false }, solved = false }
end

function SecretRules.new(): State
	return newState()
end

function SecretRules.count(state: State): number
	local total = 0
	for index = 1, SecretRules.TOTEM_COUNT do
		if state.activated[index] then
			total += 1
		end
	end
	return total
end

function SecretRules.isSolved(state: State): boolean
	return state.solved == true
end

-- Activates one totem for a player. Mutates the state only when a Sève Cristalline is available
-- and the totem is not already active. Returns an Outcome string.
function SecretRules.activate(state: State, totemIndex: number, hasSeve: boolean): Outcome
	if state.solved then
		return "solved_already"
	end
	if type(totemIndex) ~= "number" or totemIndex % 1 ~= 0 then
		return "invalid"
	end
	if totemIndex < 1 or totemIndex > SecretRules.TOTEM_COUNT then
		return "invalid"
	end
	if state.activated[totemIndex] then
		return "already"
	end
	if not hasSeve then
		return "missing_seve"
	end
	state.activated[totemIndex] = true
	if SecretRules.count(state) >= SecretRules.TOTEM_COUNT then
		state.solved = true
		return "solved"
	end
	return "activated"
end

return table.freeze(SecretRules)
