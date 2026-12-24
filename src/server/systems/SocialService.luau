--!strict
-- Social system (phase 7, GDD part 2 § 6.10): 4 relayed emotes within 60 studs (EmotePlayed),
-- 1 heart per player, per train and per UTC day on the owner's Wagon Exposition (cosmetic
-- counter + owner notification) and friend invitations through SocialService:PromptGameInvite.
-- Remotes: EmotePlay (C→S), EmotePlayed (S→C), HeartExposition (C→S), InviteRequest (C→S).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local SocialRules = require(ReplicatedStorage.Shared.Game.SocialRules)
local TrainService = require(script.Parent.TrainService)
local Validators = require(script.Parent.Parent.Security.Validators)

export type SocialApi = {
	getHeartsReceived: (self: SocialApi, player: Player) -> number,
}

local SocialService: Lifecycle.System = {
	name = "SocialService",
}

SocialService.init = function(context)
	local guard: any = context.guard
	local logger: any = context.logger.child("Social")
	local connections: { RBXScriptConnection } = {}
	local lastEmoteAt: { [Player]: number } = {}

	local api: SocialApi
	api = {
		getHeartsReceived = function(_self: SocialApi, player: Player): number
			local runtime: any = context.trainRuntime
			if runtime == nil then
				return 0
			end
			local profile = runtime:getProfile(TrainService.playerKey(player))
			return SocialRules.heartsReceived(profile)
		end,
	}

	local emotePlayedEvent: RemoteEvent = guard:createEvent("EmotePlayed")

	local function notify(player: Player, text: string, kind: string?)
		guard:notify(player, { text = text, kind = kind or "info" })
	end

	local function getRoot(player: Player): BasePart?
		return Validators.getRoot(player)
	end

	guard:createEvent("EmotePlay", function(player: Player, emoteId: any)
		local def = SocialRules.getEmote(emoteId)
		if def == nil then
			logger.warn("Rejected unknown emote", { player = player.Name })
			return
		end
		local now = os.clock()
		local last = lastEmoteAt[player]
		if last ~= nil and now - last < SocialRules.EMOTE_COOLDOWN_SECONDS then
			return
		end
		lastEmoteAt[player] = now
		local root = getRoot(player)
		if root == nil then
			return
		end
		local emitted = 0
		for _, target in Players:GetPlayers() do
			local targetRoot = getRoot(target)
			if targetRoot ~= nil then
				local distance = (targetRoot.Position - root.Position).Magnitude
				if target == player or distance <= SocialRules.EMOTE_RADIUS then
					emotePlayedEvent:FireClient(target, {
						emoteId = def.id,
						emote = def.id,
						label = def.label,
						playerName = player.Name,
						userId = player.UserId,
						duration = def.duration,
					})
					emitted += 1
				end
			end
		end
		logger.info("Emote played", { player = player.Name, emote = def.id, relayed = emitted })
	end)

	local function activeTrainHasExposition(): boolean
		local train: any = context.train
		if train == nil then
			return false
		end
		if type(train.plan) == "table" then
			for _, entry in train.plan do
				if type(entry) == "table" and entry.wagonId == "exposition" then
					return true
				end
			end
		end
		if type(train.cars) == "table" then
			for _, car in train.cars do
				if car:GetAttribute("WagonId") == "exposition" then
					return true
				end
			end
		end
		return false
	end

	guard:createEvent("HeartExposition", function(player: Player)
		local boarding: any = context.boarding
		local expedition: any = context.expedition
		if boarding == nil or expedition == nil then
			notify(player, "Wagon Exposition indisponible.", "warn")
			return
		end
		local phase: string = expedition:getPhase()
		local chief: Player? = boarding:getChief()
		local chiefKey: string? = boarding:getChiefKey()
		if phase == "Station" or chief == nil or chiefKey == nil then
			notify(player, "Aucun convoi actif : le Wagon Exposition n'est accessible qu'en convoi.", "warn")
			return
		end
		if player == chief then
			notify(player, "Tu ne peux pas envoyer un coup de cœur à ton propre train.", "warn")
			return
		end
		if not boarding:isMember(player) then
			notify(player, "Tu ne fais pas partie de ce convoi.", "warn")
			return
		end
		if not activeTrainHasExposition() then
			notify(player, "Ce train n'a pas de Wagon Exposition.", "warn")
			return
		end
		local runtime: any = context.trainRuntime
		if runtime == nil then
			notify(player, "Profil indisponible.", "warn")
			return
		end
		local now = os.time()
		local senderProfile = runtime:getProfile(TrainService.playerKey(player))
		if senderProfile == nil then
			notify(player, "Profil indisponible.", "warn")
			return
		end
		local allowed, reason = SocialRules.canHeart(senderProfile, chiefKey, now)
		if not allowed then
			if reason == "already_sent" then
				notify(player, "Coup de cœur déjà envoyé à ce train aujourd'hui.", "warn")
			else
				notify(player, "Coup de cœur impossible.", "warn")
			end
			return
		end
		local recorded = false
		runtime:updateProfile(TrainService.playerKey(player), function(profile)
			recorded = SocialRules.recordHeart(profile, chiefKey, now)
		end)
		if not recorded then
			notify(player, "Coup de cœur impossible.", "warn")
			return
		end
		local total = 0
		runtime:updateProfile(chiefKey, function(profile)
			total = SocialRules.addHeartReceived(profile)
		end)
		notify(player, string.format("Coup de cœur envoyé au Wagon Exposition de %s !", chief.Name), "gain")
		notify(
			chief,
			string.format("Coup de cœur de %s sur ton Wagon Exposition ! (total : %d)", player.Name, total),
			"gain"
		)
		boarding:count("hearts")
		logger.info("Heart sent", { from = player.Name, to = chief.Name, total = total })
	end)

	guard:createEvent("InviteRequest", function(player: Player)
		local ok = pcall(function()
			local socialService = game:GetService("SocialService")
			socialService:PromptGameInvite(player)
		end)
		if ok then
			notify(player, "Invitation envoyée ! Tes amis peuvent rejoindre le serveur.", "info")
			logger.info("Game invite prompted", { player = player.Name })
		else
			notify(player, "Invitation indisponible pour le moment.", "warn")
			logger.warn("Game invite unavailable", { player = player.Name })
		end
	end)

	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			lastEmoteAt[player] = nil
		end)
	)

	context.social = api
	context.socialRuntime = { connections = connections }
	logger.info("Social system initialized", { emotes = #SocialRules.EMOTES, emoteRadius = SocialRules.EMOTE_RADIUS })
end

SocialService.stop = function(context)
	local runtime: { connections: { RBXScriptConnection } }? = context.socialRuntime
	if runtime ~= nil then
		for _, connection in runtime.connections do
			connection:Disconnect()
		end
		table.clear(runtime.connections)
	end
	context.socialRuntime = nil
	context.social = nil
end

return SocialService
