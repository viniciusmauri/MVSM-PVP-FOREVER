-- Ideia do TomTom: /way com coordenadas, lista de locais salvos e seta com a distância.
-- O pino no mapa e o marcador no mundo são os do próprio jogo; a seta segue esse pino e, sem pino, a missão marcada
-- (a do Guia ou a que você clicou). Há uma seta só: com o pacote Waypoint ligado, vale a dele, que segue os mesmos destinos.
local _, ns = ...

local M = {}
ns.modules.way = M

local arrow, coords, target
local companion -- WaypointUI carregado: ele desenha o marcador e é dono do /way
local testUntil, lastTick = 0, 0

--- Ângulo da seta (radianos, anti-horário) e distância. Mundo: x cresce para o norte, y para o oeste.
function M.Vector(player, goal, facing)
	local north, west = goal.x - player.x, goal.y - player.y
	return math.atan2(west, north) - facing, math.sqrt(north * north + west * west)
end

--- Cria a seta uma vez. Dá para arrastar.
local function CreateArrow()
	if arrow then return end
	arrow = CreateFrame("Frame", "MVSMPVPArrow", UIParent)
	arrow:SetSize(56, 56)
	local pos = ns.db.arrowPos or { "TOP", 0, -140 }
	arrow:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
	arrow:SetMovable(true)
	arrow:EnableMouse(true)
	arrow:RegisterForDrag("LeftButton")
	arrow:SetScript("OnDragStart", arrow.StartMoving)
	arrow:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, _, x, y = self:GetPoint()
		ns.db.arrowPos = { point, x, y }
	end)
	arrow.texture = arrow:CreateTexture(nil, "ARTWORK")
	arrow.texture:SetAllPoints()
	arrow.texture:SetTexture("Interface\\Minimap\\MinimapArrow")
	arrow.text = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	arrow.text:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
	arrow:Hide()
end

--- Posição no mundo de um ponto de mapa; nil dentro de instância.
local function World(mapID, position)
	if not mapID or not position then return end
	return C_Map.GetWorldPosFromMapPos(mapID, position)
end

--- Move a seta e as coordenadas.
local function Update()
	if not target and not ns.db.wayCoords then
		if coords then coords:Hide() end
		if arrow and GetTime() >= testUntil then arrow:Hide() end
		return
	end
	local mapID = C_Map.GetBestMapForUnit("player")
	local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
	if coords then
		coords:SetShown(position ~= nil and ns.db.wayCoords)
		if position then
			local x, y = position:GetXY()
			coords.text:SetFormattedText("%.1f, %.1f", x * 100, y * 100)
		end
	end
	if not arrow or GetTime() < testUntil then return end
	local facing = GetPlayerFacing()
	if companion or not (target and ns.db.wayArrow and position and facing) then
		arrow:Hide()
		return
	end
	local here, player = World(mapID, position)
	local there, goal = World(target.uiMapID, target.position)
	if not player or not goal or here ~= there then
		arrow:Hide()
		return
	end
	local angle, distance = M.Vector(player, goal, facing)
	arrow.texture:SetRotation(angle)
	arrow.text:SetText(distance < 5 and ns.T("Chegou") or ("%d m"):format(distance * 0.9144))
	arrow:Show()
end

--- Onde fica a missão marcada no jogo: o próximo ponto do caminho, o lugar dela no mapa ou quem a oferece.
local function QuestPoint()
	local mapID = C_Map.GetBestMapForUnit("player")
	local kind, offer = C_SuperTrack.GetSuperTrackedMapPin()
	if kind == Enum.SuperTrackingMapPinType.QuestOffer then
		local zone = ns.modules.guide.Zone()
		for _, line in ipairs(zone and C_QuestLine.GetAvailableQuestLines(zone.mapID) or {}) do
			if line.questID == offer then return zone.mapID, line.x, line.y end
		end
		return
	end
	local questID = C_SuperTrack.GetSuperTrackedQuestID()
	if not questID or questID == 0 then return end
	local map, x, y = C_QuestLog.GetNextWaypoint(questID)
	if map then return map, x, y end
	if not mapID then return end
	x, y = C_TaskQuest.GetQuestLocation(questID, mapID)
	if x then return mapID, x, y end
	for _, quest in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
		if quest.questID == questID then return mapID, quest.x, quest.y end
	end
end

--- Lê o destino: o pino do jogo (pode ter sido posto pelo mapa) ou a missão marcada.
local function ReadPin()
	target = C_Map.GetUserWaypoint()
	if companion or target and not C_SuperTrack.IsSuperTrackingQuest() and not C_SuperTrack.IsSuperTrackingMapPin() then return end
	local map, x, y = QuestPoint()
	if map then target = { uiMapID = map, position = CreateVector2D(x, y) } end
end

--- Põe o pino do jogo num local salvo.
function M.Go(index)
	local point = ns.db.waypoints[index]
	if not point then return end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(point.map, point.x, point.y))
	C_SuperTrack.SetSuperTrackedUserWaypoint(true)
	ReadPin()
end

--- Salva um local (x e y de 0 a 100, no mapa atual) e passa a apontar para ele.
function M.Add(x, y, name)
	local mapID = C_Map.GetBestMapForUnit("player")
	if not mapID or not C_Map.CanSetUserWaypointOnMap(mapID) then
		ns.Print(ns.T("este mapa não aceita marcador."))
		return
	end
	if x < 0 or x > 100 or y < 0 or y > 100 then
		ns.Print(ns.T("coordenadas vão de 0 a 100."))
		return
	end
	if name == "" then name = ("%.1f, %.1f"):format(x, y) end
	table.insert(ns.db.waypoints, 1, { map = mapID, x = x / 100, y = y / 100, name = name })
	ns.db.waypoints[9] = nil
	M.Go(1)
end

--- Salva o lugar onde o personagem está.
function M.Here()
	local mapID = C_Map.GetBestMapForUnit("player")
	local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
	if not position then
		ns.Print(ns.T("o jogo não informa a sua posição aqui."))
		return
	end
	local x, y = position:GetXY()
	M.Add(x * 100, y * 100, "")
end

--- Tira o pino do mapa e a seta.
function M.Clear()
	C_Map.ClearUserWaypoint()
	ReadPin()
end

--- Apaga um local da lista.
function M.Remove(index)
	table.remove(ns.db.waypoints, index)
end

--- Trata "x y nome" ou "clear"; serve ao /way, ao /mvsm way e à caixa da janela.
function M.Command(input)
	local text = strtrim(input or "")
	if text:lower() == "clear" or text:lower() == "limpar" then return M.Clear() end
	local x, y, name = text:match("^(%d+[%.,]?%d*)%s+(%d+[%.,]?%d*)%s*(.*)$")
	if not x then
		ns.Print(ns.T("uso: /way 45.2 60.1 nome, ou /way clear"))
		return
	end
	M.Add(tonumber((x:gsub(",", "."))), tonumber((y:gsub(",", "."))), name)
end

--- Mostra a seta girando por alguns segundos, mesmo sem destino.
function M.Test()
	CreateArrow()
	testUntil = GetTime() + 4
	arrow:SetFrameStrata("FULLSCREEN_DIALOG")
	arrow.text:SetText(ns.T("Seta de teste"))
	arrow:SetScript("OnUpdate", function()
		arrow.texture:SetRotation((GetTime() * 2) % (2 * math.pi))
		if GetTime() >= testUntil then
			arrow:SetScript("OnUpdate", nil)
			arrow:SetFrameStrata("MEDIUM")
			arrow:Hide()
		end
	end)
	arrow:Show()
end

--- Registra o /way (se ninguém o tiver), a seta e as coordenadas.
function M.Init()
	if not ns.Enabled("way") then return end
	companion = C_AddOns.IsAddOnLoaded("MVSM-UI_Waypoint") or C_AddOns.IsAddOnLoaded("WaypointUI")
	SLASH_MVSMWAY1 = "/mvway"
	if not (companion or (hash_SlashCmdList and hash_SlashCmdList["/WAY"])) then SLASH_MVSMWAY2 = "/way" end
	SlashCmdList.MVSMWAY = M.Command
	CreateArrow()
	coords = CreateFrame("Frame", "MVSMPVPCoords", UIParent)
	coords:SetSize(100, 16)
	local pos = ns.db.coordsPos or { "TOP", 0, -24 }
	coords:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
	coords.text = coords:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	coords.text:SetPoint("CENTER")
	coords:Hide()
	local events = CreateFrame("Frame")
	events:RegisterEvent("USER_WAYPOINT_UPDATED")
	if not companion then
		for _, event in ipairs({ "SUPER_TRACKING_CHANGED", "SUPER_TRACKING_PATH_UPDATED", "ZONE_CHANGED_NEW_AREA", "QUEST_LOG_UPDATE" }) do
			events:RegisterEvent(event)
		end
	end
	local waiting -- os avisos de missão chegam em rajada: uma leitura só por vez
	events:SetScript("OnEvent", function(_, event)
		if event == "USER_WAYPOINT_UPDATED" then return ReadPin() end
		if waiting then return end
		waiting = true
		C_Timer.After(0.5, function()
			waiting = nil
			ReadPin()
		end)
	end)
	ReadPin()
	C_Timer.NewTicker(0.1, Update)
end
