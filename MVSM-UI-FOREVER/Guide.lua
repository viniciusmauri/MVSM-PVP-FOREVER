-- Guia de level, profissão e farm. Não traz roteiro pronto de nenhum site: o próximo passo é calculado na
-- hora com o que o próprio jogo informa (missões, história da zona, receitas), então vale em qualquer patch.
-- A ordem do caminho está na GuideRoute.lua, e a janela, na GuideUI.lua.
local _, ns = ...

local M = {}
ns.modules.guide = M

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

--- Quanto dos objetivos já foi feito, de 0 a 1.
local function Part(questID)
	local sum, count = 0, 0
	for _, goal in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
		local top = goal.numRequired or 0
		count = count + 1
		sum = sum + (goal.finished and 1 or top > 0 and math.min(1, (goal.numFulfilled or 0) / top) or 0)
	end
	return count > 0 and sum / count or 0
end

--- Missões do registro, já com a distância e o lugar do próximo ponto delas.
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
				at = M.World(C_QuestLog.GetNextWaypoint(id)), part = Part(id), xp = M.XP(id),
				text = ready and ns.T("Entregar") or Objective(id) or ns.T("Fazer o objetivo") }
		end
	end
end

--- Missões que a zona oferece e ainda não foram aceitas: as das histórias e as avulsas que o jogo mostra no mapa.
local function FromZone(out, zone, here)
	local seen = {}
	local function Add(step, x, y)
		if seen[step.id] then return end
		seen[step.id] = true
		step.offer, step.zone, step.text = true, zone.name, ns.T("Pegar a missão")
		step.at = M.World(zone.mapID, x, y)
		step.yards = M.Yards(here, step.at)
		step.xp = M.XP(step.id)
		out[#out + 1] = step
	end
	for _, line in ipairs(C_QuestLine.GetAvailableQuestLines(zone.mapID) or {}) do
		if M.Offered(line, zone.mapID) then
			Add({ id = line.questID, name = line.questName or "?", line = line.questLineID, lineName = line.questLineName,
				story = line.isCampaign or false, daily = line.isDaily or false, often = line.isDaily and "daily" or nil }, line.x, line.y)
		end
	end
	for _, info in ipairs(C_TaskQuest.GetQuestsOnMap(zone.mapID) or {}) do
		local id = info.questID
		if info.isQuestStart and not (info.inProgress or C_QuestLog.IsOnQuest(id) or C_QuestLog.IsWorldQuest(id) or C_QuestLog.IsQuestTrivial(id)) then
			Add({ id = id, name = C_TaskQuest.GetQuestInfoByQuestID(id) or "?", story = false, daily = info.isDaily or false,
				often = info.isDaily and "daily" or nil }, info.x, info.y)
		end
	end
end

--- Passos de level em ordem de caminho: o primeiro é o próximo. Sem nada a fazer aqui, o último leva a outra zona.
function M.Level()
	local out = {}
	if IsInInstance() then return out end
	local here, zone = M.Here(), M.Zone()
	FromLog(out)
	if zone then FromZone(out, zone, here) end
	out = M.Order(out, here)
	for _, step in ipairs(out) do
		if not (step.group or step.trivial) then return out end
	end
	local onward = M.Onward()
	if onward then table.insert(out, 1, onward) end
	return out
end

--- Capítulos da história da zona: nome, feitos e total; nil quando a zona não tem história.
function M.Story()
	local zone = M.Zone()
	if not zone then return end
	local done, total, storyMap = M.StoryOf(zone.mapID)
	if not done then return end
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
local held -- a pessoa marcou outra coisa: o guia espera

function M.Following()
	return following
end

local function Tracked(step)
	if step.go then return C_SuperTrack.IsSuperTrackingUserWaypoint() end
	if step.offer then
		local kind, id = C_SuperTrack.GetSuperTrackedMapPin()
		return kind == Enum.SuperTrackingMapPinType.QuestOffer and id == step.id
	end
	return C_SuperTrack.GetSuperTrackedQuestID() == step.id
end

--- Aponta o marcador do próprio jogo para o passo.
function M.Follow(step)
	following, held = step, nil
	if not step then return end
	if step.go then
		if step.go.x then M.Pin({ map = step.go.map, x = step.go.x, y = step.go.y }) end
	elseif step.offer then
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

--- Escolhe de novo daqui a pouco: o registro e as ofertas da zona mudam um instante depois do aviso.
local function Soon(delay, keep)
	C_Timer.After(delay, function()
		if held or IsInInstance() or following and not keep then return end
		M.Next()
		if M.Refresh then M.Refresh() end
	end)
end

--- Missão entregue, abandonada ou aceita: passa ao passo seguinte. Só age no que o guia estava seguindo.
local function OnQuest(event, questID)
	if held == questID and event ~= "QUEST_ACCEPTED" then held = nil end
	if not following or following.id ~= questID then return end
	if event == "QUEST_ACCEPTED" then
		if following.offer then M.Follow({ id = questID }) end
		return
	end
	if following.offer then return end
	following = nil
	if ns.db.guideAuto then Soon(1.5) end
end

--- Objetivos prontos: a entrega pode ser o próximo passo, ou haver outro mais perto no caminho.
local function OnProgress(questID)
	if not (following and following.id == questID and ns.db.guideAuto) or following.ready then return end
	C_Timer.After(0.5, function()
		if following and following.id == questID and C_QuestLog.ReadyForTurnIn(questID) then Soon(0, true) end
	end)
end

--- Zona nova: quem ia para ela chegou, e as missões de lá demoram um pouco a vir.
local function OnZone()
	local zone = M.Zone()
	if not (following and following.go and zone and zone.mapID == following.go.map) then return end
	following = nil
	if M.AskZone then M.AskZone() end
	if ns.db.guideAuto then Soon(3) end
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
			local quest = C_SuperTrack.GetSuperTrackedQuestID()
			held = quest and quest > 0 and quest or true
			if M.Refresh then M.Refresh() end
		end
	end)
end

--- Começa a guiar, se nada estiver sendo seguido. A marca que a pessoa pôs numa missão ainda aberta vale mais.
function M.Start()
	if following or not ns.db.guideAuto or IsInInstance() then return end
	if held and held ~= true and C_QuestLog.IsOnQuest(held) then return end
	held = nil
	M.Next()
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
	for _, event in ipairs({ "PLAYER_XP_UPDATE", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_ACCEPTED", "SUPER_TRACKING_CHANGED", "PLAYER_REGEN_ENABLED",
		"QUEST_WATCH_UPDATE", "ZONE_CHANGED_NEW_AREA" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event, questID)
		if event == "PLAYER_XP_UPDATE" then
			OnXP()
		elseif event == "SUPER_TRACKING_CHANGED" then
			OnTrack()
		elseif event == "PLAYER_REGEN_ENABLED" then
			OnPicked()
		elseif event == "QUEST_WATCH_UPDATE" then
			OnProgress(questID)
		elseif event == "ZONE_CHANGED_NEW_AREA" then
			OnZone()
		else
			OnQuest(event, questID)
			if event == "QUEST_ACCEPTED" then
				-- o registro muda um instante depois
				C_Timer.After(0.5, function()
					if not Picked(questID) then return end
					M.Start()
					waiting = true
					OnPicked()
				end)
			end
		end
	end)
end
