-- Rota do guia: em que ordem fazer as missões, o que vem depois na história e para que zona ir. O jogo dá a posição de
-- cada missão, a lista de missões de cada história, a XP e o nível das zonas; a rota é calculada daí, na hora.
local _, ns = ...

local M = ns.modules.guide

local FAR, GROUP, TRIVIAL = 1e5, 2e5, 4e5 -- empurram para o fim da lista: outro continente, em grupo, sem XP
local WORK = 250 -- o tempo de fazer um objetivo, em jardas que se andaria nele

--- Ponto do mapa em jardas do mundo: { continente, x, y }.
function M.World(mapID, x, y)
	if not (mapID and x and y) then return end
	local place, spot = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
	if not (place and spot) then return end
	local wx, wy = spot:GetXY()
	return { place, wx, wy }
end

--- Onde o personagem está; nil dentro de instância e onde o jogo não diz.
function M.Here()
	local mapID = C_Map.GetBestMapForUnit("player")
	local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
	if not position then return end
	return M.World(mapID, position:GetXY())
end

--- Jardas entre dois pontos; nil se um deles falta ou está em outro continente.
function M.Yards(a, b)
	if not (a and b) or a[1] ~= b[1] then return end
	return math.sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

local asked = {}

--- XP da missão. O jogo só a sabe depois de carregar a recompensa: pede uma vez e responde nil até lá.
function M.XP(questID)
	if GameRulesUtil.IsPlayerAtEffectiveMaxLevel() then return end
	local xp = GetQuestLogRewardXP(questID)
	if xp and xp > 0 then return xp end
	if not asked[questID] then
		asked[questID] = true
		C_TaskQuest.RequestPreloadRewardData(questID)
	end
end

--- Peso de um passo: jardas até ele mais o trabalho que falta, com desconto para entrega, para muita XP e, se escolhido,
--- para a campanha. mean = XP média da lista.
function M.Weight(step, yards, mean)
	local weight = (yards or step.yards or FAR) + ((step.offer or step.ready) and 0 or WORK * (1 - (step.part or 0)))
	if step.xp and mean then weight = weight / math.sqrt(math.max(0.5, math.min(2, step.xp / mean))) end
	if step.ready then weight = weight * 0.7 end
	if step.story and ns.db.guideStory then weight = weight * 0.4 end
	if step.daily then weight = weight * 2 end
	if step.group then weight = weight + GROUP end
	if step.trivial then weight = weight + TRIVIAL end
	return weight
end

--- Põe os passos na ordem de quem anda: o melhor a partir daqui, depois o melhor a partir dele, e assim até o fim.
--- step.leg = jardas desde a parada anterior.
function M.Order(steps, here)
	local sum, count = 0, 0
	for _, step in ipairs(steps) do
		if step.xp then sum, count = sum + step.xp, count + 1 end
	end
	local mean = count > 1 and sum / count or nil
	local out, left = {}, {}
	for i, step in ipairs(steps) do left[i] = step end
	while #left > 0 do
		local best, low, leg
		for i, step in ipairs(left) do
			local yards = M.Yards(here, step.at) or step.yards
			local weight = M.Weight(step, yards, mean)
			if not low or weight < low or weight == low and step.id < left[best].id then best, low, leg = i, weight, yards end
		end
		local step = table.remove(left, best)
		step.leg = leg
		out[#out + 1] = step
		here = step.at or here
	end
	return out
end

-- O que vem depois ---------------------------------------------------------------------------------

--- História a que a missão pertence: { name, done, total, after = { nomes } }; nil se ela é avulsa.
--- A lista do jogo pode trazer versões da outra facção ou de outra classe: nomes repetidos contam uma vez.
function M.Chain(step)
	local line, name = step.line, step.lineName
	if not line then
		local zone = M.Zone()
		local info = C_QuestLine.GetQuestLineInfo(step.id, zone and zone.mapID)
		if not info then return end
		line, name = info.questLineID, info.questLineName
	end
	local names, order, past = {}, {}, false
	local chain = { name = name or "", done = 0, total = 0, after = {} }
	for _, questID in ipairs(C_QuestLine.GetQuestLineQuests(line) or {}) do
		local title = C_QuestLog.GetTitleForQuestID(questID)
		if not title and not asked[-questID] then
			asked[-questID] = true
			C_QuestLog.RequestLoadQuestByID(questID)
		end
		title = title or questID
		local done = C_QuestLog.IsQuestFlaggedCompleted(questID)
		local entry = names[title]
		if not entry then
			entry = { title = title }
			names[title] = entry
			order[#order + 1] = entry
		end
		entry.done = entry.done or done
		entry.mine = entry.mine or questID == step.id
	end
	for _, entry in ipairs(order) do
		chain.total = chain.total + 1
		if entry.done then chain.done = chain.done + 1 end
		if past and not entry.done and type(entry.title) == "string" then chain.after[#chain.after + 1] = entry.title end
		past = past or entry.mine
	end
	return chain.total > 0 and chain or nil
end

-- Zonas ------------------------------------------------------------------------------------------

--- História de uma zona: feitos e total de capítulos; nil quando não há.
function M.StoryOf(mapID)
	local achievement, storyMap = C_QuestLog.GetZoneStoryInfo(mapID)
	if not achievement then return end
	local total, done = GetAchievementNumCriteria(achievement), 0
	for i = 1, total do
		if select(3, GetAchievementCriteriaInfo(achievement, i)) then done = done + 1 end
	end
	return done, total, storyMap
end

--- Oferta que serve ao guia nesta zona. O jogo marca como escondidas as sem XP e as que ele não mostra no mapa.
function M.Offered(line, mapID)
	if line.isHidden or line.inProgress or C_QuestLog.IsOnQuest(line.questID) then return false end
	local start = line.startMapID
	return not start or start == 0 or start == mapID or MapUtil.IsChildMapCached(start, mapID)
end

local function Children()
	local zone = M.Zone()
	local up = zone and C_Map.GetMapInfo(zone.parentMapID)
	while up and up.mapType > Enum.UIMapType.Continent and up.parentMapID > 0 do up = C_Map.GetMapInfo(up.parentMapID) end
	if not up or up.mapType ~= Enum.UIMapType.Continent then return {}, zone end
	return C_Map.GetMapChildrenInfo(up.mapID, Enum.UIMapType.Zone) or {}, zone
end

--- Zonas do continente, da melhor para a pior: no seu nível, com campanha a pegar, com mais missões.
--- fit: 0 = no seu nível, 1 = acima dele, -1 = abaixo.
function M.Zones()
	local list, level = {}, UnitLevel("player")
	local children, zone = Children()
	for _, map in ipairs(children) do
		local low, high = C_Map.GetMapLevels(map.mapID)
		if low == 0 then low = nil end
		if high == 0 then high = nil end
		local entry = { map = map.mapID, name = map.name, low = low, high = high, offers = 0, here = zone and zone.mapID == map.mapID or false }
		entry.fit = low and level < low and 1 or high and level > high and -1 or 0
		entry.done, entry.total = M.StoryOf(map.mapID)
		for _, line in ipairs(C_QuestLine.GetAvailableQuestLines(map.mapID) or {}) do
			if M.Offered(line, map.mapID) then
				entry.offers = entry.offers + 1
				if line.isCampaign and not entry.campaign or not entry.x then entry.x, entry.y = line.x, line.y end
				entry.campaign = entry.campaign or line.isCampaign or false
			end
		end
		-- sem nível nem missão conhecidos, a zona não serve de sugestão: cidade ou lugar que o jogo não descreve
		if low or entry.offers > 0 or entry.total then list[#list + 1] = entry end
	end
	table.sort(list, function(a, b)
		if (a.fit == 0) ~= (b.fit == 0) then return a.fit == 0 end
		if (a.offers > 0) ~= (b.offers > 0) then return a.offers > 0 end
		if ns.db.guideStory and (a.campaign or false) ~= (b.campaign or false) then return a.campaign or false end
		if a.offers ~= b.offers then return a.offers > b.offers end
		if (a.low or 0) ~= (b.low or 0) then return (a.low or 0) > (b.low or 0) end
		return a.map < b.map
	end)
	return list
end

--- A zona para onde ir quando esta acaba, como um passo da lista; nil se o jogo ainda não informou nenhuma.
function M.Onward()
	if GameRulesUtil.IsPlayerAtEffectiveMaxLevel() then return end
	for _, zone in ipairs(M.Zones()) do
		if not zone.here and zone.fit == 0 and zone.offers > 0 then return M.ZoneStep(zone) end
	end
end

function M.ZoneStep(zone)
	return { id = -zone.map, go = zone, offer = true, name = ns.T("Ir para %s"):format(zone.name), zone = zone.name,
		text = ns.T("%d missões para pegar"):format(zone.offers) }
end

local last, running = -math.huge, false

--- Pede ao jogo as missões das outras zonas do continente, uma por vez, no máximo a cada 2 minutos.
function M.AskZones()
	local now = GetTime()
	if running or now - last < 120 then return end
	last = now
	local children = Children()
	if #children == 0 then return end
	local i = 0
	running = true
	local function One()
		i = i + 1
		if not children[i] then
			running = false
			if M.Refresh then M.Refresh() end
			return
		end
		C_QuestLine.RequestQuestLinesForMap(children[i].mapID)
		C_Timer.After(0.25, One)
	end
	One()
end
