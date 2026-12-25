-- Reputação e diárias (/mvsm rep): quanto falta em cada facção e as missões diárias e semanais em aberto.
-- As missões vêm da mesma leitura do Guia.
local _, ns = ...

local M = {}
ns.modules.reputation = M

local window
local PVP_RANK = Constants.MajorFactionsConsts.PVP_RANK_POINTS_FACTION_ID

local function Number(value)
	return BreakUpLargeNumbers(math.floor(value + 0.5))
end

--- Situação de uma facção: nível atual, quanto tem, de quanto precisa. done: não sobe mais. ready: baú para pegar.
function M.Read(faction)
	local id = faction.factionID
	local out = { id = id, name = faction.name }
	if id == PVP_RANK then
		local rank = C_MajorFactions.GetMajorFactionProgressionInfo(id)
		if not rank then return end
		out.level = ns.T("Posto %d de %d"):format(rank.renownLevel, rank.maxLevel)
		out.done, out.now, out.top = rank.renownLevel >= rank.maxLevel, rank.renownReputationEarned, rank.renownLevelThreshold
		return out
	end
	if C_Reputation.IsFactionParagonForCurrentPlayer(id) then
		local value, threshold, _, pending, low = C_Reputation.GetFactionParagonInfo(id)
		if value and threshold and threshold > 0 and not low then
			out.level, out.ready, out.now, out.top = ns.T("Além do máximo"), pending, value % threshold, threshold
			return out
		end
	end
	if C_Reputation.IsMajorFaction(id) then
		local major = C_MajorFactions.GetMajorFactionData(id)
		if not major then return end
		out.name, out.major = major.name, true
		if not major.isUnlocked then
			out.level, out.closed = ns.T("Ainda não liberada"), true
			return out
		end
		out.level = ns.T("Renome %d de %d"):format(major.renownLevel, major.maxLevel)
		out.done = C_MajorFactions.HasMaximumRenown(id)
		out.now, out.top = major.renownReputationEarned, major.renownLevelThreshold
		return out
	end
	local friend = C_GossipInfo.GetFriendshipReputation(id)
	if friend and friend.friendshipFactionID > 0 then
		out.level, out.done = friend.reaction, friend.nextThreshold == nil
		out.now, out.top = friend.standing - friend.reactionThreshold, (friend.nextThreshold or friend.maxRep) - friend.reactionThreshold
		return out
	end
	out.level = _G["FACTION_STANDING_LABEL" .. faction.reaction] or ""
	out.done = faction.reaction >= MAX_REPUTATION_REACTION
	out.now, out.top = faction.currentStanding - faction.currentReactionThreshold, faction.nextReactionThreshold - faction.currentReactionThreshold
	return out
end

--- Ordem: baú para pegar, quem está mais perto do próximo nível, as fechadas e, no fim, as completas.
local function Rank(entry)
	if entry.ready then return -2 end
	if entry.done then return 3 end
	if entry.closed then return 2 end
	return entry.top > 0 and 1 - entry.now / entry.top or 1
end

--- As facções que a tela de reputação do jogo mostra. O posto de PvP também é uma, mesmo fora da lista.
function M.Factions()
	local out, seen = {}, {}
	local function Add(faction)
		if not faction or not faction.factionID or faction.factionID == 0 or seen[faction.factionID] then return end
		seen[faction.factionID] = true
		local entry = M.Read(faction)
		if not entry or entry.done and not ns.db.repDone then return end
		entry.rank = Rank(entry)
		out[#out + 1] = entry
	end
	Add({ factionID = PVP_RANK, name = ns.T("Posto de PvP") })
	for i = 1, C_Reputation.GetNumFactions() do
		local faction = C_Reputation.GetFactionDataByIndex(i)
		if faction and (not faction.isHeader or faction.isHeaderWithRep) then Add(faction) end
	end
	table.sort(out, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.name < b.name
	end)
	return out
end

--- Reputação que a missão dá, como "+250 Facção".
local function Reward(id)
	local reward = (C_QuestLog.GetQuestLogMajorFactionReputationRewards(id) or {})[1]
	local major = reward and C_MajorFactions.GetMajorFactionData(reward.factionID)
	return major and ("+%s %s"):format(Number(reward.rewardAmount), major.name)
end

--- Diárias e semanais: as que você tem e as que a zona oferece.
function M.Repeats()
	local out = {}
	for _, step in ipairs(ns.modules.guide.Level()) do
		if step.often then
			step.reward = not step.offer and Reward(step.id) or nil
			out[#out + 1] = step
		end
	end
	return out
end

--- Tempo curto: "2 d 4 h", "5 h 10" ou "12 min".
local function Time(seconds)
	if seconds >= 86400 then return ("%d d %d h"):format(seconds / 86400, seconds / 3600 % 24) end
	if seconds >= 3600 then return ("%d h %02d"):format(seconds / 3600, seconds / 60 % 60) end
	return ("%d min"):format(seconds / 60)
end

local function PaintFaction(row, entry)
	local c = ns.modules.style.Accent()
	local share = entry.done and 1 or entry.top and entry.top > 0 and math.min(1, entry.now / entry.top) or 0
	row.bar:SetShown(share > 0)
	row.bar:SetWidth(math.max(1, row:GetWidth() * share))
	row.bar:SetColorTexture(c.r, c.g, c.b, 0.25)
	row.name:SetText(entry.name)
	row.sub:SetText(entry.level)
	if entry.ready then
		row.right:SetText(ns.T("Baú pronto"))
		row.under:SetText("")
	elseif entry.done or entry.closed then
		row.right:SetText(entry.done and ns.T("Completa") or "")
		row.under:SetText("")
	else
		row.right:SetText(ns.T("faltam %s"):format(Number(entry.top - entry.now)))
		row.under:SetText(("%s / %s"):format(Number(entry.now), Number(entry.top)))
	end
end

local function PaintQuest(row, step)
	row.bar:Hide()
	row.name:SetText(step.name)
	row.sub:SetText(((step.text or ""):gsub("%s+", " ")))
	row.right:SetText(ns.T(step.often == "weekly" and "Semanal" or "Diária"))
	row.under:SetText(step.offer and ns.T("a pegar") or step.reward or "")
end

local function Tip(_, entry)
	GameTooltip:SetText(entry.name)
	if entry.often then
		GameTooltip:AddLine(entry.text, 1, 1, 1, true)
		if entry.reward then GameTooltip:AddLine(entry.reward, 1, 1, 1) end
		GameTooltip:AddLine(ns.T("Clique: seguir no marcador do jogo."), 0.6, 0.6, 0.6, true)
	else
		GameTooltip:AddLine(entry.level, 1, 1, 1)
		GameTooltip:AddLine(ns.T("Clique: mostrar na barra de reputação do jogo."), 0.6, 0.6, 0.6, true)
	end
end

local function Create()
	window = ns.ListWindow("MVSMPVPReputation", {
		title = "Reputação e diárias", key = "repTab", rows = 10, seconds = 30, home = { "CENTER", 0, 60 },
		tabs = { { "factions", "Reputação" }, { "quests", "Diárias" } },
		events = { "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "MAJOR_FACTION_UNLOCKED", "QUEST_LOG_UPDATE", "QUESTLINE_UPDATE" },
		OnShow = function() ns.modules.guide.AskZone() end,
		Setup = function(row)
			row.icon:Hide()
			for text, y in pairs({ [row.name] = "TOPLEFT", [row.sub] = "BOTTOMLEFT" }) do
				text:ClearAllPoints()
				text:SetPoint(y, 8, y == "TOPLEFT" and -3 or 4)
				text:SetWidth(218)
			end
			row.right:SetWidth(112)
			row.under:SetWidth(112)
			row:SetScript("OnClick", function(self)
				local entry = self.item
				if not entry then return end
				if entry.often then ns.modules.guide.Follow(entry) else C_Reputation.SetWatchedFactionByID(entry.id) end
			end)
		end,
		Read = function(tab)
			if tab == "quests" then
				return M.Repeats(), "Nenhuma diária ou semanal no registro nem oferecida nesta zona.", ns.T("Diárias voltam em %s, semanais em %s"):format(
					Time(C_DateAndTime.GetSecondsUntilDailyReset()), Time(C_DateAndTime.GetSecondsUntilWeeklyReset()))
			end
			return M.Factions(), "Nada em aberto. As completas aparecem se você ligar a opção."
		end,
		Paint = function(row, entry) (entry.often and PaintQuest or PaintFaction)(row, entry) end,
		Tip = Tip,
	})
end

function M.Refresh()
	if window then window.Refresh() end
end

--- Abre ou fecha a janela.
function M.Toggle()
	if not window then Create() end
	window:SetShown(not window:IsShown())
end
