local SocialRules = require("../../src/shared/Game/SocialRules")

return function(t)
	t:test("four relayed emotes with labels, duration and 60-stud radius", function()
		t:equal(#SocialRules.EMOTES, 4)
		t:equal(SocialRules.EMOTE_RADIUS, 60)
		t:equal(SocialRules.EMOTE_COOLDOWN_SECONDS, 1)
		local expected = {
			{ id = "saluer", label = "Saluer", duration = 2 },
			{ id = "coeur", label = "Cœur", duration = 2 },
			{ id = "danser", label = "Danser", duration = 3 },
			{ id = "rire", label = "Rire", duration = 2 },
		}
		for index, def in expected do
			local emote = SocialRules.getEmote(def.id)
			t:isTrue(emote ~= nil, "emote " .. def.id)
			t:equal(emote.label, def.label)
			t:equal(emote.duration, def.duration)
			t:equal(SocialRules.emoteIndex(def.id), index)
		end
		t:equal(SocialRules.getEmote("inconnu"), nil)
		t:equal(SocialRules.getEmote(nil), nil)
		t:equal(SocialRules.emoteIndex("inconnu"), nil)
	end)

	t:test("UTC day keys are pure and change at midnight UTC", function()
		t:equal(SocialRules.dayKey(0), "1970-01-01")
		t:equal(SocialRules.dayKey(86399), "1970-01-01")
		t:equal(SocialRules.dayKey(86400), "1970-01-02")
		t:equal(SocialRules.dayKey(1700006400), "2023-11-15")
		t:equal(SocialRules.dayKey(1700092800), "2023-11-16")
	end)

	t:test("hearts: 1 per player, per train and per UTC day; cosmetic counter only", function()
		local now = 1700006400
		local sender = {}
		local ok, reason = SocialRules.canHeart(sender, "", now)
		t:isFalse(ok)
		t:equal(reason, "invalid_target")
		ok, reason = SocialRules.canHeart(sender, "Player_2", now)
		t:isTrue(ok)
		t:equal(reason, nil)
		t:isTrue(SocialRules.recordHeart(sender, "Player_2", now))
		ok, reason = SocialRules.canHeart(sender, "Player_2", now)
		t:isFalse(ok)
		t:equal(reason, "already_sent")
		t:isFalse(SocialRules.recordHeart(sender, "Player_2", now))

		-- Another train owner can still receive a heart from the same player the same day.
		ok = SocialRules.canHeart(sender, "Player_3", now + 3600)
		t:isTrue(ok)
		-- A new UTC day resets the per-train quota.
		t:isTrue(SocialRules.recordHeart(sender, "Player_2", now + 86400))
		t:isFalse(SocialRules.canHeart(sender, "Player_2", now + 86400))

		-- Other players keep their own quota.
		local other = {}
		t:isTrue(SocialRules.canHeart(other, "Player_2", now))
		t:isTrue(SocialRules.recordHeart(other, "Player_2", now))

		-- heartsReceived is a monotonic cosmetic counter on the owner profile.
		local owner = {}
		t:equal(SocialRules.heartsReceived(owner), 0)
		t:equal(SocialRules.addHeartReceived(owner), 1)
		t:equal(SocialRules.addHeartReceived(owner), 2)
		t:equal(SocialRules.heartsReceived(owner), 2)
	end)

	t:test("ensureSocial repairs missing or malformed social data", function()
		local profile = { social = { heartDay = 7, heartTargets = "bad", heartsReceived = -4 } }
		local social = SocialRules.ensureSocial(profile)
		t:equal(social.heartDay, "")
		t:deepEqual(social.heartTargets, {})
		t:equal(social.heartsReceived, 0)
		t:equal(SocialRules.heartsReceived(profile), 0)

		local legacy =
			{ social = { heartDay = "2023-11-15", heartTargets = { Player_2 = true }, heartsReceived = 5.9 } }
		t:equal(SocialRules.heartsReceived(legacy), 5)
		local canSend = SocialRules.canHeart(legacy, "Player_2", 1700092800)
		t:isTrue(canSend, "new day clears old targets even on legacy shape")
		t:deepEqual(legacy.social.heartTargets, {})
	end)
end
