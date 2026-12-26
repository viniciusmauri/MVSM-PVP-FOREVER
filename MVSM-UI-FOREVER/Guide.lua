-- Guia de level, profissão e farm. Não traz roteiro pronto de nenhum site: o próximo passo é calculado na
-- hora com o que o próprio jogo informa (missões, história da zona, receitas), então vale em qualquer patch.
-- Aqui ficam só as contas; a janela está na GuideUI.lua.
local _, ns = ...

local M = {}
ns.modules.guide = M

local FAR, GROUP, TRIVIAL = 1e5, 2e5, 4e5 -- empurram para o fim da lista: outro continente, em grupo, sem XP

-- Level ------------------------------------------------------------------------------------------

--- Zona do personagem: caverna, casa ou andar sobem até ela.
function M.Zone()
	local mapID = C_Map.GetBestMapForUnit("player")
	local info = mapID and C_Map.GetMapInfo(mapID)
	while info and info.mapType > Enum.UIMapType.Zone and info.parentMapID > 0 do info = C_Map.GetMapInfo(info.parentMapID) end
	return info
end

local GROUP_TAGS = { "Group", "PvP", "Raid", "Dungeon", "Heroic", "Raid10", "Raid25", "Scenario", "Delve" }
local groupTags
local OFTEN = { [Enum.QuestFrequency.Daily] = "daily", [Enum.QuestFrequency.Weekly] = "weekly" }

--- Missão que não se faz andando pelo mundo sozinho.
local function NeedsGroup(questID)
	if not groupTags then
		groupTags = {}
		for _, name in ipairs(GROUP_TAGS) do groupTags[Enum.QuestTag[name]] = true end
	end
	local tag = C_QuestLog.GetQuestTagInfo(questID)
	return tag and groupTags[tag.tagID] or false
end

--- O que falta fazer numa missão, em uma linha.
local function Objective(questID)
	for _, goal in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
		if not goal.finished and goal.text and goal.text ~= "" then return goal.text end
	end
end

--- Missões do registro, já com a distância até o próximo ponto delas.
local function FromLog(out)
	local header
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and info.isHeader then
			header = info.title
		elseif info and not (info.isHidden or info.isTask or info.isBounty or C_QuestLog.IsWorldQuest(info.questID) or C_QuestLog.IsFailed(info.questID)) then
			local id = info.questID
			local square, near = C_QuestLog.GetDistanceSqToQuest(id)
			local ready = C_QuestLog.ReadyForTurnIn(id) or false
			out[#out + 1] = { id = id, name = info.title, zone = header or "", ready = ready, story = (info.campaignID or 0) > 0,
				often = OFTEN[info.frequency], group = NeedsGroup(id), trivial = C_QuestLog.IsQuestTrivial(id), yards = near and square and math.sqrt(square) or nil,
				text = ready and ns.T("Entregar") or Objective(id) or ns.T("Fazer o objetivo") }
		end
	end
end

--- Missões que a zona oferece e ainda não foram aceitas.
local function FromZone(out, zone)
	local mapID = C_Map.GetBestMapForUnit("player")
	local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
	local here, player
	if position then here, player = C_Map.GetWorldPosFromMapPos(mapID, position) end
	for _, line in ipairs(C_QuestLine.GetAvailableQuestLines(zone.mapID) or {}) do
		if not (line.isHidden or line.inProgress or C_QuestLog.IsOnQuest(line.questID)) then
			local there, goal = C_Map.GetWorldPosFromMapPos(zone.mapID, CreateVector2D(line.x, line.y))
			local yards
			if player and goal and here == there then
				local x1, y1 = player:GetXY()
				local x2, y2 = goal:GetXY()
				yards = math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
			end
			out[#out + 1] = { id = line.questID, offer = true, name = line.questName or "?", zone = zone.name, yards = yards,
				story = line.isCampaign or false, daily = line.isDaily or false, often = line.isDaily and "daily" or nil, text = ns.T("Pegar a missão") }
		end
	end
end

--- Peso de um passo: jardas até ele, com desconto para entrega e, se escolhido, para a campanha.
function M.Weight(step)
	local weight = step.yards or FAR
	if step.ready then weight = weight * 0.7 end
	if step.story and ns.db.guideStory then weight = weight * 0.4 end
	if step.daily then weight = weight * 2 end
	if step.group then weight = weight + GROUP end
	if step.trivial then weight = weight + TRIVIAL end
	return weight
end

--- Passos de level em ordem: o primeiro é o próximo.
function M.Level()
	local out = {}
	if IsInInstance() then return out end
	FromLog(out)
	local zone = M.Zone()
	if zone then FromZone(out, zone) end
	for _, step in ipairs(out) do step.weight = M.Weight(step) end
	table.sort(out, function(a, b)
		if a.weight ~= b.weight then return a.weight < b.weight end
		return a.id < b.id
	end)
	return out
end

--- Capítulos da história da zona: nome, feitos e total; nil quando a zona não tem história.
function M.Story()
	local zone = M.Zone()
	local achievement, storyMap = nil, nil
	if zone then achievement, storyMap = C_QuestLog.GetZoneStoryInfo(zone.mapID) end
	if not achievement then return end
	local total, done = GetAchievementNumCriteria(achievement), 0
	for i = 1, total do
		if select(3, GetAchievementCriteriaInfo(achievement, i)) then done = done + 1 end
	end
	local info = storyMap and C_Map.GetMapInfo(storyMap) or zone
	return info.name, done, total
end

--- Põe o marcador do jogo num ponto; a seta do addon segue esse marcador.
function M.Pin(place)
	if not C_Map.CanSetUserWaypointOnMap(place.map) then return ns.Print(ns.T("este mapa não aceita marcador.")) end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(place.map, place.x, place.y))
	C_SuperTrack.SetSuperTrackedUserWaypoint(true)
end

local xp = { gained = 0 }

--- Soma a XP ganha, passando de nível ou não.
local function OnXP()
	local now, top = UnitXP("player"), UnitXPMax("player")
	if xp.last then
		local gain = now - xp.last
		if gain < 0 then gain = xp.top - xp.last + now end
		if gain > 0 then
			xp.since = xp.since or GetTime()
			xp.gained = xp.gained + gain
		end
	end
	xp.last, xp.top = now, top
end

--- Porcentagem do nível e, com 5 minutos de jogo, os segundos até o próximo no ritmo de agora.
function M.Pace()
	local now, top = UnitXP("player"), UnitXPMax("player")
	local elapsed = xp.since and GetTime() - xp.since or 0
	local left = elapsed >= 300 and xp.gained > 0 and (top - now) / xp.gained * elapsed or nil
	return top > 0 and now / top * 100 or 0, left
end

-- Seguir -----------------------------------------------------------------------------------------

local following

function M.Following()
	return following
end

local function Tracked(step)
	if step.offer then
		local kind, id = C_SuperTrack.GetSuperTrackedMapPin()
		return kind == Enum.SuperTrackingMapPinType.QuestOffer and id == step.id
	end
	return C_SuperTrack.GetSuperTrackedQuestID() == step.id
end

--- Aponta o marcador do próprio jogo para o passo.
function M.Follow(step)
	following = step
	if not step then return end
	if step.offer then
		C_SuperTrack.SetSuperTrackedMapPin(Enum.SuperTrackingMapPinType.QuestOffer, step.id)
	else
		C_SuperTrack.SetSuperTrackedQuestID(step.id)
	end
end

--- Segue o primeiro passo que dá para fazer sozinho; devolve false se não há nenhum.
function M.Next()
	for _, step in ipairs(M.Level()) do
		if not (step.group or step.trivial) then
			M.Follow(step)
			return true
		end
	end
	following = nil
	return false
end

--- Missão entregue, abandonada ou aceita: passa ao passo seguinte. Só age no que o guia estava seguindo.
local function OnQuest(event, questID)
	if not following or following.id ~= questID then return end
	if event == "QUEST_ACCEPTED" then
		if following.offer then M.Follow({ id = questID }) end
		return
	end
	if following.offer then return end
	following = nil
	if not ns.db.guideAuto then return end
	-- o registro e as ofertas da zona mudam um instante depois; se outro passo foi escolhido, vale ele
	C_Timer.After(1.5, function()
		if not following and not IsInInstance() then
			M.Next()
			if M.Refresh then M.Refresh() end
		end
	end)
end

--- Missão que a pessoa pegou de um NPC ou item. As que o jogo dá sozinho ao entrar numa área não contam.
local function Picked(questID)
	local index = C_QuestLog.GetLogIndexForQuestID(questID)
	local info = index and C_QuestLog.GetInfo(index)
	return info and not (info.isHidden or info.isTask or info.isBounty or C_QuestLog.IsWorldQuest(questID))
end

local waiting -- há missão nova esperando o combate acabar

--- Missão aceita: abre o guia, se a pessoa quiser. Em combate fica para depois; em instância o guia não tem o que mostrar.
local function OnPicked()
	if not (waiting and ns.db.guideOpen) or IsInInstance() then
		waiting = nil
	elseif not InCombatLockdown() then
		waiting = nil
		M.Open()
	end
end

--- Seguir outra coisa no jogo encerra o guia, para ele não brigar com a escolha.
local function OnTrack()
	local step = following
	if not step then return end
	C_Timer.After(2, function()
		if following == step and not Tracked(step) then
			following = nil
			if M.Refresh then M.Refresh() end
		end
	end)
end

-- Profissões -------------------------------------------------------------------------------------

M.plans = {} -- linha da profissão -> última leitura desta sessão

--- Profissões do personagem: { name, icon, skill, max, line }.
function M.Professions()
	local out = {}
	local first, second, archaeology, fishing, cooking = GetProfessions()
	for _, index in pairs({ first or false, second or false, cooking or false, fishing or false, archaeology or false }) do
		if index then
			local name, icon, skill, top, _, _, line = GetProfessionInfo(index)
			out[#out + 1] = { name = name, icon = icon, skill = skill, max = top, line = line }
		end
	end
	return out
end

--- Junta os reagentes obrigatórios: { ids, need, have, name }. As qualidades do mesmo reagente contam juntas.
function M.Reagents(recipeID)
	local out = {}
	for _, slot in ipairs(C_TradeSkillUI.GetRecipeSchematic(recipeID, false).reagentSlotSchematics) do
		if slot.required and slot.reagentType == Enum.CraftingReagentType.Basic then
			local ids, have = {}, 0
			for _, reagent in ipairs(slot.reagents) do
				if reagent.itemID then
					ids[#ids + 1] = reagent.itemID
					have = have + C_Item.GetItemCount(reagent.itemID, true, false, true, true)
				end
			end
			if ids[1] then out[#out + 1] = { ids = ids, need = slot.quantityRequired, have = have, name = C_Item.GetItemNameByID(ids[1]) or "..." } end
		end
	end
	return out
end

-- fabricações por ponto: laranja sempre sobe; amarela e verde são estimativa, o jogo não informa a chance
local TRIES

local function Craft(info)
	local tries = info.relativeDifficulty and TRIES[info.relativeDifficulty] or 4
	local step = { kind = "craft", id = info.recipeID, name = info.name, icon = info.icon, difficulty = info.relativeDifficulty or 0,
		first = info.firstCraft or false, tries = tries, ready = C_TradeSkillUI.GetCraftableCount(info.recipeID) or 0 }
	local schematic = C_TradeSkillUI.GetRecipeSchematic(info.recipeID, false)
	local cost, _, missing = ns.modules.auctioncraft.Sum(schematic)
	step.cost, step.priced = cost, missing == 0
	step.rank = step.first and 1 or step.priced and 2 or 3
	return step
end

--- Lê a profissão aberta na janela do jogo. nil se não há uma aberta ou se ela é de outra pessoa.
function M.ReadProfession()
	local child, base = C_TradeSkillUI.GetChildProfessionInfo(), C_TradeSkillUI.GetBaseProfessionInfo()
	if not (child and base) or (child.professionID or 0) == 0 or (base.professionID or 0) == 0 then return end
	if C_TradeSkillUI.IsNPCCrafting() or C_TradeSkillUI.IsTradeSkillLinked() or C_TradeSkillUI.IsTradeSkillGuild() or C_TradeSkillUI.IsTradeSkillGuildMember() then return end
	TRIES = TRIES or { [Enum.TradeskillRelativeDifficulty.Optimal] = 1, [Enum.TradeskillRelativeDifficulty.Medium] = 2, [Enum.TradeskillRelativeDifficulty.Easy] = 4 }
	local capped = child.skillLevel >= child.maxSkillLevel
	local steps = {}
	for _, id in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
		local info = C_TradeSkillUI.IsRecipeInSkillLine(id, child.professionID) and C_TradeSkillUI.GetRecipeInfo(id)
		if info and not (info.isRecraft or info.isDummyRecipe or info.isSalvageRecipe) then
			local raises = not capped and info.canSkillUp and info.relativeDifficulty ~= Enum.TradeskillRelativeDifficulty.Trivial
			if not info.learned then
				-- níveis altos de uma receita que já se tem não são "aprender"
				if not info.previousRecipeID then
					steps[#steps + 1] = { kind = "learn", rank = 5, id = id, name = info.name, icon = info.icon, source = C_TradeSkillUI.GetRecipeSourceText(id) }
				end
			elseif info.isGatheringRecipe then
				if raises then
					steps[#steps + 1] = { kind = "gather", rank = 4, id = id, name = info.name, icon = info.icon, difficulty = info.relativeDifficulty or 0,
						source = C_TradeSkillUI.GetRecipeDescription(id, {}) }
				end
			elseif not info.disabled and (raises or info.firstCraft) then
				steps[#steps + 1] = Craft(info)
			end
		end
	end
	table.sort(steps, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if a.kind == "craft" then
			local x, y = a.cost * a.tries, b.cost * b.tries
			if a.priced and b.priced and x ~= y then return x < y end
			if a.tries ~= b.tries then return a.tries < b.tries end
		end
		if a.name ~= b.name then return a.name < b.name end
		return a.id < b.id
	end)
	local points = C_ProfSpecs.SkillLineHasSpecialization(child.professionID) and C_ProfSpecs.GetCurrencyInfoForSkillLine(child.professionID)
	local currency = C_TradeSkillUI.GetConcentrationCurrencyID(child.professionID)
	local focus = currency and currency ~= 0 and C_CurrencyInfo.GetCurrencyInfo(currency)
	local plan = { line = base.professionID, name = child.professionName, skill = child.skillLevel, max = child.maxSkillLevel, steps = steps,
		points = points and points.numAvailable or 0, focus = focus and focus.quantity, focusMax = focus and focus.maxQuantity }
	M.plans[plan.line] = plan
	return plan
end

-- Farm -------------------------------------------------------------------------------------------

--- Zona em que o material mais foi coletado, com um ponto dela (o mais perto, se for a zona atual).
function M.Where(ids)
	local wanted = {}
	for _, id in ipairs(ids) do wanted[id] = true end
	local best
	for mapID, nodes in pairs(ns.db.goldNodes) do
		local spots = {}
		for _, node in ipairs(nodes) do
			if wanted[node[4]] then spots[#spots + 1] = node end
		end
		if #spots > 0 and (not best or #spots > best.count or #spots == best.count and mapID < best.map) then
			best = { map = mapID, count = #spots, spots = spots }
		end
	end
	if not best then return end
	local spot = best.spots[1]
	if best.map == C_Map.GetBestMapForUnit("player") then
		local position = C_Map.GetPlayerMapPosition(best.map, "player")
		if position then
			local x, y = position:GetXY()
			local width, height = C_Map.GetMapWorldSize(best.map)
			local ratio = width and width > 0 and height / width or 2 / 3
			local closest = math.huge
			for _, node in ipairs(best.spots) do
				local far = (node[1] - x) ^ 2 + ((node[2] - y) * ratio) ^ 2
				if far < closest then closest, spot = far, node end
			end
		end
	end
	local info = C_Map.GetMapInfo(best.map)
	return { map = best.map, count = best.count, x = spot[1], y = spot[2], zone = info and info.name or "" }
end

--- Materiais das receitas que o jogo está acompanhando, somados; o que falta vem primeiro.
function M.Farm()
	local out, byItem = {}, {}
	for _, recipeID in ipairs(C_TradeSkillUI.GetRecipesTracked(false) or {}) do
		for _, reagent in ipairs(M.Reagents(recipeID)) do
			local entry = byItem[reagent.ids[1]]
			if entry then
				entry.need = entry.need + reagent.need
			else
				byItem[reagent.ids[1]] = reagent
				out[#out + 1] = reagent
			end
		end
	end
	for _, entry in ipairs(out) do
		entry.missing = math.max(0, entry.need - entry.have)
		entry.icon = C_Item.GetItemIconByID(entry.ids[1])
		entry.where = M.Where(entry.ids)
		for _, id in ipairs(entry.ids) do
			local price = ns.prices.Seen(id)
			if price and (not entry.price or price < entry.price) then entry.price = price end
		end
	end
	table.sort(out, function(a, b)
		if (a.missing > 0) ~= (b.missing > 0) then return a.missing > 0 end
		if a.name ~= b.name then return a.name < b.name end
		return a.ids[1] < b.ids[1]
	end)
	return out
end

function M.Init()
	if not ns.Enabled("guide") then return end
	OnXP()
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_XP_UPDATE", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_ACCEPTED", "SUPER_TRACKING_CHANGED", "PLAYER_REGEN_ENABLED" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event, questID)
		if event == "PLAYER_XP_UPDATE" then
			OnXP()
		elseif event == "SUPER_TRACKING_CHANGED" then
			OnTrack()
		elseif event == "PLAYER_REGEN_ENABLED" then
			OnPicked()
		else
			OnQuest(event, questID)
			if event == "QUEST_ACCEPTED" and ns.db.guideOpen then
				-- o registro muda um instante depois
				C_Timer.After(0.5, function()
					if not Picked(questID) then return end
					waiting = true
					OnPicked()
				end)
			end
		end
	end)
end
