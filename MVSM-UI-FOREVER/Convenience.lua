-- Conveniências do dia a dia: vende o lixo, repara, saque rápido, quests e recusa de duelos.
-- Tudo por evento, sem nada rodando em segundo plano. Segurar Shift pula a automação daquela vez.
local _, ns = ...

local M = {}
ns.modules.conv = M

local lastLoot = 0

--- Vende o lixo com a função do próprio jogo.
local function SellJunk()
	if not (ns.db.convJunk and C_MerchantFrame.IsSellAllJunkEnabled()) then return end
	local count = C_MerchantFrame.GetNumJunkItems()
	if count > 0 then
		C_MerchantFrame.SellAllJunkItems()
		ns.Print(ns.T("lixo vendido: %d itens."):format(count))
	end
end

--- Repara com o próprio ouro.
local function RepairOwn()
	local cost, can = GetRepairAllCost()
	if not can or cost <= 0 then return end
	if GetMoney() < cost then
		ns.Print(ns.T("ouro insuficiente para reparar (%s)."):format(GetMoneyString(cost)))
		return
	end
	RepairAllItems()
	ns.Print(ns.T("reparado por %s."):format(GetMoneyString(cost)))
end

--- Repara tudo; com o banco da guilda, confere depois se sobrou algo e completa com o próprio ouro.
local function Repair()
	if not ns.db.convRepair or not CanMerchantRepair() then return end
	local cost, can = GetRepairAllCost()
	if not can or cost <= 0 then return end
	if ns.db.convGuild and CanGuildBankRepair() then
		local limit = GetGuildBankWithdrawMoney()
		if limit == -1 or limit >= cost then
			RepairAllItems(true)
			C_Timer.After(0.7, function()
				if not (MerchantFrame and MerchantFrame:IsShown()) then return end
				local left = GetRepairAllCost()
				if left > 0 then RepairOwn() else ns.Print(ns.T("reparado pela guilda.")) end
			end)
			return
		end
	end
	RepairOwn()
end

--- Pega todo o saque de uma vez quando o saque automático vale.
local function FastLoot()
	if not ns.db.convLoot or GetTime() - lastLoot < 0.3 then return end
	if C_CVar.GetCVarBool("autoLootDefault") == IsModifiedClick("AUTOLOOTTOGGLE") then return end
	lastLoot = GetTime()
	for slot = GetNumLootItems(), 1, -1 do LootSlot(slot) end
end

--- Escolhe a quest na conversa: primeiro as prontas para entregar, depois as novas.
local function Gossip()
	for _, quest in ipairs(C_GossipInfo.GetActiveQuests()) do
		if quest.isComplete then return C_GossipInfo.SelectActiveQuest(quest.questID) end
	end
	for _, quest in ipairs(C_GossipInfo.GetAvailableQuests()) do
		if not (quest.isTrivial or quest.isIgnored or quest.repeatable) then
			return C_GossipInfo.SelectAvailableQuest(quest.questID)
		end
	end
end

--- O mesmo para a lista antiga de quests de um NPC.
local function Greeting()
	for i = 1, GetNumActiveQuests() do
		local _, complete = GetActiveTitle(i)
		if complete then return SelectActiveQuest(i) end
	end
	for i = 1, GetNumAvailableQuests() do
		local trivial, _, repeatable = GetAvailableQuestInfo(i)
		if not trivial and not repeatable then return SelectAvailableQuest(i) end
	end
end

--- Uma quest que pede ouro ou material de profissão fica para o jogador decidir.
local function Costs()
	if GetQuestMoneyToGet() > 0 then return true end
	for i = 1, GetNumQuestItems() do
		local link = GetQuestItemLink("required", i)
		if not link then return true end
		local _, _, _, _, _, class = C_Item.GetItemInfoInstant(link)
		if class == Enum.ItemClass.Tradegoods then return true end
	end
end

local HANDLERS = {
	MERCHANT_SHOW = function()
		if IsShiftKeyDown() then return end
		SellJunk()
		Repair()
	end,
	LOOT_READY = FastLoot,
	GOSSIP_SHOW = Gossip,
	QUEST_GREETING = Greeting,
	QUEST_DETAIL = function()
		if QuestFlagsPVP() then return end -- aceitar ligaria o PvP
		if QuestGetAutoAccept() then AcknowledgeAutoAcceptQuest() else AcceptQuest() end
	end,
	QUEST_PROGRESS = function()
		if IsQuestCompletable() and not Costs() then CompleteQuest() end
	end,
	QUEST_COMPLETE = function()
		local choices = GetNumQuestChoices()
		if choices <= 1 then GetQuestReward(choices) end
	end,
	DUEL_REQUESTED = function()
		if not ns.db.convDuel then return end
		CancelDuel()
		StaticPopup_Hide("DUEL_REQUESTED")
	end,
	PET_BATTLE_PVP_DUEL_REQUESTED = function()
		if not ns.db.convDuel then return end
		C_PetBattles.CancelPVPDuel()
		StaticPopup_Hide("PET_BATTLE_PVP_DUEL_REQUESTED")
	end,
	PLAYER_DEAD = function()
		local _, instance = IsInInstance()
		if not ns.db.convRelease or instance ~= "pvp" then return end
		if HasNoReleaseAura and HasNoReleaseAura() then return end
		local options = C_DeathInfo.GetSelfResurrectOptions()
		if options and #options > 0 then return end
		RepopMe()
	end,
}
local QUESTS = { GOSSIP_SHOW = true, QUEST_GREETING = true, QUEST_DETAIL = true, QUEST_PROGRESS = true, QUEST_COMPLETE = true }

function M.Init()
	if not ns.Enabled("conv") then return end
	local events = CreateFrame("Frame")
	for event in pairs(HANDLERS) do events:RegisterEvent(event) end
	events:SetScript("OnEvent", function(_, event)
		if QUESTS[event] and (not ns.db.convQuest or IsShiftKeyDown()) then return end
		HANDLERS[event]()
	end)
end
