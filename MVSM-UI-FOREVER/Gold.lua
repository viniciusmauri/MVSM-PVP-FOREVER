-- Farm de gold: sessão com gold por hora, pontos de coleta no mapa e rota entre eles.
-- Os preços vêm do TSM ou do Auctionator, se estiverem ligados; sem eles, do último preço visto na aba
-- Leilões e, por fim, do vendedor.
-- Não compra, não vende e não anuncia nada.
local _, ns = ...

local M = {}
ns.modules.gold = M

local HERB, ORE = 9, 7 -- subclasses de material de profissão
local COLOR = { [HERB] = { 0.3, 0.9, 0.3 }, [ORE] = { 1, 0.65, 0.2 } }
local session, window, ticker
local money, repairing = 0, false
local windows = {} -- janelas abertas em que o ouro muda sem ser farm

--- Preço de um item em cobre.
function M.Price(link)
	local _, _, _, _, _, _, _, _, _, _, vendor, _, _, bind = C_Item.GetItemInfo(link)
	if bind == Enum.ItemBind.OnAcquire then return vendor or 0 end -- vinculado: não vai a leilão
	if TSM_API and TSM_API.ToItemString then
		local ok, price = pcall(function() return TSM_API.GetCustomPriceValue("DBMarket", TSM_API.ToItemString(link)) end)
		if ok and price then return price end
	end
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if api and api.GetAuctionPriceByItemLink then
		local ok, price = pcall(api.GetAuctionPriceByItemLink, "MVSM UI", link)
		if ok and price then return price end
	end
	-- último preço que a aba Leilões do addon viu neste reino
	return ns.prices.Seen((C_Item.GetItemInfoInstant(link))) or vendor or 0
end

--- De onde os preços estão vindo, para a janela.
function M.Source()
	if TSM_API then return "TSM" end
	if Auctionator then return "Auctionator" end
	return ns.T("Leilões do MVSM UI e vendedor")
end

--- Transforma um texto do jogo ("Você saqueou: %sx%d.") em padrão de busca.
function M.Pattern(text)
	text = text:gsub("|4.-;", "%%s"):gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0")
	return "^" .. text:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)") .. "$"
end

local patterns

--- Item e quantidade de uma linha de saque do próprio jogador.
function M.Loot(text)
	if not patterns then
		patterns = {}
		for _, name in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF" }) do
			if _G[name] then patterns[#patterns + 1] = M.Pattern(_G[name]) end
		end
	end
	for _, pattern in ipairs(patterns) do
		local link, count = text:match(pattern)
		if link then return link, tonumber(count) or 1 end
	end
end

--- Segundos de farm, sem as pausas.
function M.Elapsed()
	if not session then return 0 end
	return session.time + (session.since and GetTime() - session.since or 0)
end

--- Itens da sessão atual, por chave.
function M.SessionItems()
	return session and session.items or {}
end

--- Totais da sessão: gold, valor do saque, reparo, líquido e por hora.
function M.Totals()
	if not session then return 0, 0, 0, 0, 0 end
	local net = session.gold + session.loot - session.repair
	local elapsed = M.Elapsed()
	return session.gold, session.loot, session.repair, net, elapsed >= 60 and net / elapsed * 3600 or 0
end

local function Short(copper)
	local sign = copper < 0 and "-" or ""
	return sign .. BreakUpLargeNumbers(math.floor(math.abs(copper) / 10000)) .. "g"
end

--- Redesenha a janela da sessão.
local function Draw()
	if not window or not window:IsShown() then return end
	local gold, loot, repair, net, hour = M.Totals()
	local elapsed = math.floor(M.Elapsed())
	window.title:SetText(("%s  %d:%02d:%02d"):format(ns.T("Farm"), elapsed / 3600, elapsed / 60 % 60, elapsed % 60))
	window.text:SetText(("%s\n%s\n%s\n%s"):format(Short(gold), Short(loot), Short(repair), Short(net)))
	window.hour:SetText(hour > 0 and Short(hour) .. ns.T(" por hora") or ns.T("calculando..."))
	window.pause:SetText(session and session.since and ns.T("Pausar") or ns.T("Continuar"))
end

--- O relógio roda só com a janela aberta e a sessão andando.
local function Clock()
	local run = window and window:IsShown() and session and session.since
	if run and not ticker then
		ticker = C_Timer.NewTicker(1, Draw)
	elseif not run and ticker then
		ticker:Cancel()
		ticker = nil
	end
	Draw()
end

--- Começa do zero.
function M.Start()
	M.Stop()
	session = { time = 0, since = GetTime(), gold = 0, loot = 0, repair = 0, items = {}, zone = GetZoneText() }
	Clock()
	M.DrawItems()
end

function M.Pause()
	if not session then return M.Start() end
	if session.since then
		session.time, session.since = M.Elapsed(), nil
	else
		session.since = GetTime()
	end
	Clock()
end

--- Encerra e guarda no histórico as sessões de pelo menos um minuto.
function M.Stop()
	if not session then return end
	local elapsed = M.Elapsed()
	local _, _, _, net, hour = M.Totals()
	if elapsed >= 60 then
		table.insert(ns.db.goldLog, 1, { zone = session.zone, time = math.floor(elapsed), net = net, hour = math.floor(hour), date = date("%d/%m %H:%M") })
		ns.db.goldLog[21] = nil
	end
	session = nil
	Clock()
end

--- Histórico em texto, para a aba.
function M.History()
	local lines = {}
	for _, entry in ipairs(ns.db.goldLog) do
		lines[#lines + 1] = ("%s  %s  %d min  %s  (%s%s)"):format(entry.date, entry.zone or "", entry.time / 60, Short(entry.net), Short(entry.hour), ns.T(" por hora"))
	end
	return #lines > 0 and table.concat(lines, "\n") or ns.T("Nenhuma sessão guardada ainda.")
end

local function Create()
	window = CreateFrame("Frame", "MVSMPVPGold", UIParent)
	window:SetSize(210, 150)
	ns.Skin(window)
	window.title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	window.title:SetPoint("TOPLEFT", 10, -10)
	ns.ClassText(ns.Font(window.title, 14))
	local labels = window:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	labels:SetPoint("TOPLEFT", 10, -32)
	labels:SetJustifyH("LEFT")
	labels:SetText(ns.T("Ouro\nSaque\nReparo\nLíquido"))
	ns.Font(labels, 13)
	window.text = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	window.text:SetPoint("TOPRIGHT", -10, -32)
	window.text:SetJustifyH("RIGHT")
	ns.Font(window.text, 13)
	window.hour = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	window.hour:SetPoint("BOTTOM", 0, 36)
	ns.Font(window.hour, 15)
	local function Button(x, width, onClick)
		local button = ns.Flat(CreateFrame("Button", nil, window, "UIPanelButtonTemplate"), "button")
		button:SetSize(width, 22)
		button:SetPoint("BOTTOMLEFT", x, 8)
		button:SetScript("OnClick", onClick)
		return button
	end
	window.pause = Button(8, 80, M.Pause)
	Button(92, 60, M.Start):SetText(ns.T("Zerar"))
	Button(156, 46, function() M.Toggle() end):SetText("X")
	local items = Button(0, 56, M.ToggleItems)
	items:SetText(ns.T("Itens"))
	items:ClearAllPoints()
	items:SetPoint("TOPRIGHT", -8, -6)
	window:Hide()
	ns.modules.own.Add(window, { lock = { -70, -7 }, x = "goldX", y = "goldY", start = { -420, 180 }, half = 75,
		after = function() M.PlaceItems(window) end })
end

function M.Move()
	if window then ns.modules.own.Place(window) end
end

--- Abre ou fecha a janela; abrir sem sessão começa uma.
function M.Toggle()
	if not window then Create() end
	window:SetShown(not window:IsShown())
	if window:IsShown() and not session then M.Start() else Clock() end
	M.DrawItems()
end

local function OnMoney()
	local now = GetMoney()
	local change = now - money
	money = now
	if not session or not session.since then
		repairing = false
		return
	end
	if repairing and change < 0 then
		session.repair = session.repair - change
		repairing = false
	elseif change > 0 and not next(windows) then
		session.gold = session.gold + change
	end
	Draw()
end

local function OnLoot(text)
	if not session or not session.since or issecretvalue(text) then return end
	local link, count = M.Loot(text)
	if not link then return end
	local value = M.Price(link) * count
	session.loot = session.loot + value
	M.AddItem(session.items, link, count, value)
	Draw()
	M.DrawItems()
end

-- Pontos de coleta -------------------------------------------------------------------------------

--- Guarda um ponto, a não ser que já exista um do mesmo tipo encostado nele. O item serve ao guia de farm.
function M.AddNode(map, x, y, kind, item)
	local nodes = ns.db.goldNodes[map] or {}
	ns.db.goldNodes[map] = nodes
	for _, node in ipairs(nodes) do
		if node[3] == kind and (node[1] - x) ^ 2 + (node[2] - y) ^ 2 < 0.004 ^ 2 then
			node[4] = item or node[4]
			return false
		end
	end
	nodes[#nodes + 1] = { x, y, kind, item }
	if #nodes > 500 then table.remove(nodes, 1) end
	return true
end

--- Vê se o saque aberto é de uma planta ou minério (objeto do mundo, não criatura).
local function OnNode()
	if not ns.db.goldMap or IsInInstance() then return end
	for slot = 1, GetNumLootItems() do
		local guid = GetLootSourceInfo(slot)
		local link = GetLootSlotLink(slot)
		if guid and link and not issecretvalue(guid) and not issecretvalue(link) and guid:find("^GameObject") then
			local item, _, _, _, _, class, kind = C_Item.GetItemInfoInstant(link)
			if class == Enum.ItemClass.Tradegoods and COLOR[kind] then
				local map = C_Map.GetBestMapForUnit("player")
				local position = map and C_Map.GetPlayerMapPosition(map, "player")
				if not position then return end
				local x, y = position:GetXY()
				if M.AddNode(map, x, y, kind, item) then
					M.DrawMap()
					M.MiniRefresh()
				end
				return
			end
		end
	end
end

--- Rota fechada: vai sempre ao mais perto e depois desfaz os cruzamentos.
function M.Route(nodes, ratio)
	local function Far(a, b) return math.sqrt((a[1] - b[1]) ^ 2 + ((a[2] - b[2]) * ratio) ^ 2) end
	local left, route = {}, {}
	for i, node in ipairs(nodes) do left[i] = node end
	if #left == 0 then return route end
	route[1] = table.remove(left, 1)
	while #left > 0 do
		local best, index = math.huge, 1
		for i, node in ipairs(left) do
			local distance = Far(route[#route], node)
			if distance < best then best, index = distance, i end
		end
		route[#route + 1] = table.remove(left, index)
	end
	local count, better, rounds = #route, true, 0
	while better and rounds < 30 do
		better, rounds = false, rounds + 1
		for i = 1, count - 2 do
			for j = i + 2, count do
				local after = route[j % count + 1]
				if after ~= route[i] and Far(route[i], route[j]) + Far(route[i + 1], after)
					< Far(route[i], route[i + 1]) + Far(route[j], after) - 1e-9 then
					local a, b = i + 1, j
					while a < b do
						route[a], route[b] = route[b], route[a]
						a, b = a + 1, b - 1
					end
					better = true
				end
			end
		end
	end
	return route
end

local overlay
local dots, lines, routes = {}, {}, {}

--- Desenha os pontos e a rota do mapa aberto.
function M.DrawMap()
	if not overlay or not WorldMapFrame:IsShown() then return end
	local map = WorldMapFrame:GetMapID()
	local nodes = ns.db.goldMap and map and ns.db.goldNodes[map] or {}
	local width, height = overlay:GetSize()
	local size = 10 / math.max(0.1, WorldMapFrame:GetCanvasScale())
	for i, node in ipairs(nodes) do
		dots[i] = dots[i] or overlay:CreateTexture(nil, "OVERLAY")
		local color = COLOR[node[3]] or COLOR[ORE]
		dots[i]:SetTexture("Interface\\COMMON\\Indicator-Gray")
		dots[i]:SetVertexColor(color[1], color[2], color[3])
		dots[i]:SetSize(size, size)
		dots[i]:ClearAllPoints()
		dots[i]:SetPoint("CENTER", overlay, "TOPLEFT", node[1] * width, -node[2] * height)
		dots[i]:Show()
	end
	for i = #nodes + 1, #dots do dots[i]:Hide() end
	local route = map and routes[map] or {}
	local used = #route >= 3 and #nodes > 0 and #route or 0
	for i = 1, used do
		local from, to = route[i], route[i % #route + 1]
		lines[i] = lines[i] or overlay:CreateLine(nil, "ARTWORK")
		lines[i]:SetColorTexture(1, 0.85, 0.3, 0.7)
		lines[i]:SetThickness(size / 4)
		lines[i]:SetStartPoint("TOPLEFT", overlay, from[1] * width, -from[2] * height)
		lines[i]:SetEndPoint("TOPLEFT", overlay, to[1] * width, -to[2] * height)
		lines[i]:Show()
	end
	for i = used + 1, #lines do lines[i]:Hide() end
end

--- Traça a rota da zona atual com os pontos já gravados.
function M.MakeRoute()
	local map = C_Map.GetBestMapForUnit("player")
	local nodes = map and ns.db.goldNodes[map]
	if not nodes or #nodes < 3 then
		ns.Print(ns.T("colete em pelo menos 3 lugares desta zona para traçar a rota."))
		return
	end
	local width, height = C_Map.GetMapWorldSize(map)
	routes[map] = M.Route(nodes, width and width > 0 and height / width or 2 / 3)
	ns.Print(ns.T("rota traçada com %d pontos. Abra o mapa para ver."):format(#nodes))
	M.DrawMap()
end

--- Apaga os pontos da zona atual.
function M.Clear()
	local map = C_Map.GetBestMapForUnit("player")
	if not map then return end
	ns.db.goldNodes[map], routes[map] = nil, nil
	M.DrawMap()
	M.MiniRefresh()
end

--- Camada própria sobre o mapa do jogo, sem mexer nos pinos dele.
local function Map()
	if overlay or not (WorldMapFrame and WorldMapFrame.GetCanvas) then return end
	local canvas = WorldMapFrame:GetCanvas()
	overlay = CreateFrame("Frame", nil, canvas)
	overlay:SetAllPoints(canvas)
	overlay:SetFrameLevel(canvas:GetFrameLevel() + 200)
	hooksecurefunc(WorldMapFrame, "OnMapChanged", M.DrawMap)
	hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", M.DrawMap)
	WorldMapFrame:HookScript("OnShow", M.DrawMap)
end

-- janelas em que o ouro entra ou sai sem ser farm
local OPEN = { MERCHANT_SHOW = "merchant", MAIL_SHOW = "mail", AUCTION_HOUSE_SHOW = "auction", TRADE_SHOW = "trade",
	BANKFRAME_OPENED = "bank", GUILDBANKFRAME_OPENED = "guild" }
local CLOSED = { MERCHANT_CLOSED = "merchant", MAIL_CLOSED = "mail", AUCTION_HOUSE_CLOSED = "auction", TRADE_CLOSED = "trade",
	BANKFRAME_CLOSED = "bank", GUILDBANKFRAME_CLOSED = "guild" }

function M.Init()
	if not ns.Enabled("gold") then return end
	money = GetMoney()
	Map()
	M.MiniInit()
	hooksecurefunc("RepairAllItems", function(guild)
		if not guild then repairing = true end
	end)
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_MONEY", "CHAT_MSG_LOOT", "LOOT_READY", "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD" }) do events:RegisterEvent(event) end
	for event in pairs(OPEN) do pcall(events.RegisterEvent, events, event) end
	for event in pairs(CLOSED) do pcall(events.RegisterEvent, events, event) end
	events:SetScript("OnEvent", function(_, event, text)
		if OPEN[event] then
			windows[OPEN[event]] = true
		elseif CLOSED[event] then
			local name = CLOSED[event]
			C_Timer.After(0.5, function() windows[name] = nil end) -- o ouro da troca chega depois de fechar
		elseif event == "PLAYER_MONEY" then
			OnMoney()
		elseif event == "CHAT_MSG_LOOT" then
			OnLoot(text)
		elseif event == "LOOT_READY" then
			OnNode()
		elseif event == "PLAYER_LOGOUT" then
			M.Stop()
		else
			money = GetMoney()
			Map()
		end
	end)
end
