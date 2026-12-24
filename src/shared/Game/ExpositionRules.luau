--!strict
-- BLOCK EXPRESS — pure Exposition wagon rules (GDD part 1 § 5 "Wagon Exposition").
-- A wagon exposes 4 pedestals at N1 and 6 at N2+. Each slot holds one tamed Echo id (or "").
-- Pure data with no requires (FakeRoblox's shared loader has no relative requires); the unit
-- test cross-checks ECHO_RARITY against CreatureDefs.

export type Slots = { string }

local ExpositionRules: any = {}

ExpositionRules.ECHO_RARITY = {
	Sporrin = "Common",
	Brindille = "Common",
	Chantelune = "Rare",
	Sylvocorne = "Epic",
	Moussarbre = "Legendary",
	Sablix = "Common",
	Cristou = "Common",
	Miragelle = "Rare",
	Dunodon = "Epic",
	Solarion = "Legendary",
	Floconne = "Common",
	Givri = "Common",
	Givrelin = "Rare",
	Yetika = "Epic",
	Stellacorne = "Legendary",
	Nuagibus = "Common",
	Zephirin = "Common",
	Astroblou = "Rare",
	Aerocerf = "Epic",
	Etherion = "Legendary",
	Brasix = "Common",
	Brasio = "Common",
	Pyrofee = "Rare",
	Magmarok = "Epic",
	Volkanos = "Legendary",
}

ExpositionRules.RARITY_COLORS = {
	Common = { 176, 204, 160 },
	Rare = { 92, 180, 232 },
	Epic = { 176, 132, 240 },
	Legendary = { 246, 200, 84 },
}

function ExpositionRules.maxSlots(level: number?): number
	local safe = tonumber(level) or 1
	if safe >= 2 then
		return 6
	end
	return 4
end

-- Returns a padded array of exactly maxSlots(level) entries (trimmed, valid, unique ids).
function ExpositionRules.normalize(slots: any, level: number?): Slots
	local maxSlots = ExpositionRules.maxSlots(level)
	local out: Slots = {}
	local seen: { [string]: boolean } = {}
	if type(slots) == "table" then
		for index = 1, maxSlots do
			local value = slots[index]
			if
				type(value) == "string"
				and value ~= ""
				and ExpositionRules.ECHO_RARITY[value] ~= nil
				and seen[value] ~= true
			then
				out[index] = value
				seen[value] = true
			else
				out[index] = ""
			end
		end
	else
		for index = 1, maxSlots do
			out[index] = ""
		end
	end
	return out
end

function ExpositionRules.assign(
	slots: any,
	echoId: string,
	slotIndex: number,
	level: number?
): (boolean, string?, Slots)
	local maxSlots = ExpositionRules.maxSlots(level)
	local normalized = ExpositionRules.normalize(slots, level)
	if type(echoId) ~= "string" or ExpositionRules.ECHO_RARITY[echoId] == nil then
		return false, "unknown_echo", normalized
	end
	if type(slotIndex) ~= "number" or slotIndex ~= slotIndex or slotIndex % 1 ~= 0 then
		return false, "invalid_slot", normalized
	end
	if slotIndex < 1 or slotIndex > maxSlots then
		return false, "slot_out_of_range", normalized
	end
	for index, value in normalized do
		if value == echoId and index ~= slotIndex then
			return false, "already_assigned", normalized
		end
	end
	normalized[slotIndex] = echoId
	return true, nil, normalized
end

function ExpositionRules.clear(slots: any, slotIndex: number, level: number?): (boolean, string?, Slots)
	local maxSlots = ExpositionRules.maxSlots(level)
	local normalized = ExpositionRules.normalize(slots, level)
	if type(slotIndex) ~= "number" or slotIndex < 1 or slotIndex > maxSlots or slotIndex % 1 ~= 0 then
		return false, "invalid_slot", normalized
	end
	normalized[slotIndex] = ""
	return true, nil, normalized
end

-- Auto-assigns a newly tamed Echo to the first free pedestal of an owned Exposition wagon.
-- Mutates profile.exposition.slots on success and returns (assigned, slotIndex).
function ExpositionRules.autoAssign(profile: any, echoId: string): (boolean, number?)
	if type(profile) ~= "table" or type(profile.exposition) ~= "table" then
		return false, nil
	end
	local wagons = profile.wagons
	if type(wagons) ~= "table" or type(wagons.exposition) ~= "table" or wagons.exposition.owned ~= true then
		return false, nil
	end
	local level = tonumber(wagons.exposition.level) or 1
	local slots = ExpositionRules.normalize(profile.exposition.slots, level)
	profile.exposition.slots = slots
	if ExpositionRules.ECHO_RARITY[echoId] == nil then
		return false, nil
	end
	for _, value in slots do
		if value == echoId then
			return false, nil
		end
	end
	for index, value in slots do
		if value == "" then
			slots[index] = echoId
			return true, index
		end
	end
	return false, nil
end

function ExpositionRules.figurineColor(echoId: string): { number }
	local rarity = ExpositionRules.ECHO_RARITY[echoId]
	local rgb = if rarity ~= nil then ExpositionRules.RARITY_COLORS[rarity] else nil
	return if rgb ~= nil then rgb else { 200, 200, 200 }
end

return table.freeze(ExpositionRules)
