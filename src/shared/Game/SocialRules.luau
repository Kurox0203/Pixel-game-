--!strict
-- BLOCK EXPRESS — pure social rules (GDD part 2 § 6.10): 4 relayed emotes (60 studs),
-- 1 heart per player, per train and per UTC day on the owner's Wagon Exposition, and the
-- cosmetic heartsReceived counter. No Roblox APIs.

export type EmoteDef = {
	id: string,
	label: string,
	duration: number,
	key: string,
}

local EMOTES: { EmoteDef } = {
	{ id = "saluer", label = "Saluer", duration = 2, key = "1" },
	{ id = "coeur", label = "Cœur", duration = 2, key = "2" },
	{ id = "danser", label = "Danser", duration = 3, key = "3" },
	{ id = "rire", label = "Rire", duration = 2, key = "4" },
}

local BY_ID: { [string]: EmoteDef } = {}
for _, def in EMOTES do
	BY_ID[def.id] = def
end

local SocialRules: any = {}

SocialRules.EMOTES = EMOTES
SocialRules.BY_ID = BY_ID
SocialRules.EMOTE_RADIUS = 60
SocialRules.EMOTE_COOLDOWN_SECONDS = 1
SocialRules.HEART_DAILY_LIMIT = 1

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function SocialRules.getEmote(id: any): EmoteDef?
	if type(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

function SocialRules.emoteIndex(id: any): number?
	for index, def in EMOTES do
		if def.id == id then
			return index
		end
	end
	return nil
end

-- Pure UTC day key (YYYY-MM-DD) from a Unix timestamp, without os.date or DateTime so it
-- behaves identically on Roblox and under Lune.
function SocialRules.dayKey(now: any): string
	local timestamp = if isFinite(now) then math.floor(now) else 0
	local days = math.floor(timestamp / 86400)
	local z = days + 719468
	local era = math.floor(z / 146097)
	local doe = z - era * 146097
	local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
	local y = yoe + era * 400
	local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
	local mp = math.floor((5 * doy + 2) / 153)
	local d = doy - math.floor((153 * mp + 2) / 5) + 1
	local m = mp + if mp < 10 then 3 else -9
	if m <= 2 then
		y += 1
	end
	return string.format("%04d-%02d-%02d", y, m, d)
end

function SocialRules.ensureSocial(profile: any): any
	if type(profile) ~= "table" then
		return { heartDay = "", heartTargets = {}, heartsReceived = 0 }
	end
	local social = profile.social
	if type(social) ~= "table" then
		social = { heartDay = "", heartTargets = {}, heartsReceived = 0 }
		profile.social = social
	end
	if type(social.heartDay) ~= "string" then
		social.heartDay = ""
	end
	if type(social.heartTargets) ~= "table" then
		social.heartTargets = {}
	end
	if not isFinite(social.heartsReceived) or social.heartsReceived < 0 then
		social.heartsReceived = 0
	end
	social.heartsReceived = math.floor(social.heartsReceived)
	return social
end

function SocialRules.heartsReceived(profile: any): number
	if type(profile) ~= "table" or type(profile.social) ~= "table" then
		return 0
	end
	local value = profile.social.heartsReceived
	if isFinite(value) and value > 0 then
		return math.floor(value)
	end
	return 0
end

-- Returns true when the player may send a heart to this train owner today.
function SocialRules.canHeart(profile: any, targetKey: any, now: any): (boolean, string?)
	if type(targetKey) ~= "string" or targetKey == "" then
		return false, "invalid_target"
	end
	local social = SocialRules.ensureSocial(profile)
	local today = SocialRules.dayKey(now)
	if social.heartDay ~= today then
		social.heartDay = today
		social.heartTargets = {}
	end
	if social.heartTargets[targetKey] == true then
		return false, "already_sent"
	end
	return true, nil
end

function SocialRules.recordHeart(profile: any, targetKey: string, now: any): boolean
	local allowed = SocialRules.canHeart(profile, targetKey, now)
	if not allowed then
		return false
	end
	local social = SocialRules.ensureSocial(profile)
	social.heartTargets[targetKey] = true
	return true
end

function SocialRules.addHeartReceived(profile: any): number
	local social = SocialRules.ensureSocial(profile)
	social.heartsReceived += 1
	return social.heartsReceived
end

return table.freeze(SocialRules)
