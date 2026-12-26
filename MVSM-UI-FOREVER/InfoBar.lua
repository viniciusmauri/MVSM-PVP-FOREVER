-- Barra de informações no topo ou no rodapé (ideia do Titan Panel): ouro, sussurros, bolsas, durabilidade, local,
-- desempenho, experiência e relógio. Clique num item para abrir a tela do jogo ligada a ele.
local _, ns = ...

local M = {}
ns.modules.infobar = M

local HONOR = 1792 -- identificador da moeda no jogo
local bar
local buttons = {}

--- Espaços livres e totais nas bolsas.
local function Slots()
	local free, total = 0, 0
	for bag = 0, 4 do
		total = total + C_Container.GetContainerNumSlots(bag)
		free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
	end
	return free, total
end

--- Ícone e quantidade de uma moeda do jogo; vazio se ela não existir.
local function Currency(id)
	local info = C_CurrencyInfo.GetCurrencyInfo(id)
	if not info then return "" end
	return ("|T%s:14|t %s"):format(info.iconFileID, BreakUpLargeNumbers(info.quantity)), info
end

local function CurrencyTooltip(id)
	return function(tooltip)
		local _, info = Currency(id)
		if not info then return end
		tooltip:AddLine(info.name)
		if info.maxQuantity and info.maxQuantity > 0 then
			local earned = info.useTotalEarnedForMaxQty and info.totalEarned or info.quantity
			tooltip:AddDoubleLine(ns.T("Limite"), ("%d / %d"):format(earned, info.maxQuantity), 1, 1, 1, 1, 1, 1)
		end
		if id == HONOR then tooltip:AddDoubleLine(ns.T("Nível de honra"), UnitHonorLevel("player"), 1, 1, 1, 1, 1, 1) end
	end
end

-- telas abertas pelo botão do próprio jogo (ver ns.Press); as moedas são a aba ao lado na mesma janela
local CHARACTER, BACKPACK = "CharacterMicroButton", "MainMenuBarBackpackButton"

--- Moedas marcadas pelo jogador em "Mostrar na mochila", na janela de moedas do jogo.
local function Tracked()
	local parts = {}
	for i = 1, 10 do
		local info = C_CurrencyInfo.GetBackpackCurrencyInfo(i)
		if not info then break end
		if info.currencyTypesID ~= HONOR then
			parts[#parts + 1] = ("|T%s:14|t %s"):format(info.iconFileID, BreakUpLargeNumbers(info.quantity))
		end
	end
	return table.concat(parts, "  ")
end

-- Sussurros --------------------------------------------------------------------------------------------

--- Balão apagado sem nada novo; rosa, a cor do sussurro, com o número de mensagens não lidas.
local function Whispers()
	if not ns.Enabled("chat") then return "" end
	local count = ns.modules.chat.Unread()
	if count == 0 then return "|TInterface\\ChatFrame\\UI-ChatWhisperIcon:14:14:0:0:16:16:0:16:0:16:110:110:110|t" end
	return ("|TInterface\\ChatFrame\\UI-ChatWhisperIcon:14|t |cffff80ff%d|r"):format(count)
end

local function WhisperTooltip(tooltip)
	local count, who = ns.modules.chat.Unread()
	tooltip:AddLine(ns.T("Mensagens"))
	if count == 0 then return tooltip:AddLine(ns.T("Nenhuma mensagem nova."), 1, 1, 1) end
	for i = 1, math.min(#who, 8) do tooltip:AddDoubleLine(who[i][1], who[i][2], 1, 1, 1, 1, 0.5, 1) end
	local hidden = ns.modules.chat.hidden
	if hidden > 0 then tooltip:AddDoubleLine(ns.T("Escondidas pelo jogo, leia no chat"), hidden, 1, 1, 1, 1, 0.5, 1) end
end

-- chave, nome na janela, texto, clique, linhas do tooltip
M.ITEMS = {
	{ "gold", "Ouro", function() return GetMoneyString(GetMoney()) end,
		function() ns.modules.bagwindow.Toggle() end,
		function(tooltip)
			local total = 0
			for name, data in pairs(ns.db.inventory) do
				total = total + (data.money or 0)
				tooltip:AddDoubleLine(ns.Short(name), GetMoneyString(data.money or 0), 1, 1, 1, 1, 1, 1)
			end
			tooltip:AddDoubleLine(ns.T("Total"), GetMoneyString(total))
		end },
	{ "whispers", "Mensagens novas", Whispers, function() ns.modules.chat.OpenUnread() end, WhisperTooltip },
	{ "honor", "Honor", function() return (Currency(HONOR)) end, CHARACTER, CurrencyTooltip(HONOR) },
	{ "currencies", "Moedas marcadas na mochila", Tracked, CHARACTER },
	{ "bags", "Espaço nas bolsas", function()
		local free, total = Slots()
		return ("%s: %d/%d"):format(ns.T("Bolsas"), free, total)
	end, BACKPACK },
	{ "durability", "Durabilidade e reparo", function()
		local percent = ns.modules.character.Repair()
		return ("%s: %d%%"):format(ns.T("Durabilidade"), percent)
	end, CHARACTER,
		function(tooltip)
			local _, cost = ns.modules.character.Repair()
			tooltip:AddDoubleLine(ns.T("Custo de reparo"), GetMoneyString(cost), 1, 1, 1, 1, 1, 1)
		end },
	{ "location", "Local e coordenadas", function()
		local map = C_Map.GetBestMapForUnit("player")
		local position = map and C_Map.GetPlayerMapPosition(map, "player") -- nil em instâncias
		if not position then return GetZoneText() end
		local x, y = position:GetXY()
		return ("%s %.1f, %.1f"):format(GetZoneText(), x * 100, y * 100)
	end, function() ToggleWorldMap() end },
	{ "performance", "FPS e latência", function()
		local _, _, home, world = GetNetStats()
		return ("%d fps  %d/%d ms"):format(GetFramerate(), home, world)
	end },
	{ "xp", "Experiência", function()
		local maximum = UnitXPMax("player")
		if maximum == 0 or UnitLevel("player") >= GetMaxLevelForPlayerExpansion() then return "" end
		return ("XP %d%% (+%d%%)"):format(UnitXP("player") / maximum * 100, (GetXPExhaustion() or 0) / maximum * 100)
	end },
	{ "clock", "Relógio", function() return date("%H:%M") end, function() ToggleCalendar() end },
}

--- Atualiza os textos e coloca os itens em fila, a partir da esquerda ou no meio da barra.
--- Quanto a barra do topo recua para não cobrir o nome da área e o relógio do minimapa.
local function MinimapGap()
	local map = MinimapCluster
	if ns.db.infoBottom or not (map and map:IsShown()) then return 0 end
	local left, top = map:GetLeft(), map:GetTop()
	if not left or not top then return 0 end
	local scale = map:GetEffectiveScale() / UIParent:GetEffectiveScale()
	-- só quando o minimapa está no canto de cima à direita
	if top * scale < UIParent:GetHeight() - 20 or left * scale < UIParent:GetWidth() / 2 then return 0 end
	return UIParent:GetWidth() - left * scale
end

function M.Refresh()
	if not bar then return end
	local db = ns.db
	bar:ClearAllPoints()
	local edge = db.infoBottom and "BOTTOM" or "TOP"
	bar:SetPoint(edge .. "LEFT")
	bar:SetPoint(edge .. "RIGHT", -MinimapGap(), 0)
	bar:SetShown(db.infobar)
	local shown, total = {}, -14 -- o último item não tem espaço depois
	for i, item in ipairs(M.ITEMS) do
		local button = buttons[i]
		local ok, text = pcall(item[3])
		text = ok and not db.infoHidden[item[1]] and text or ""
		button.text:SetText(text)
		button:SetShown(text ~= "")
		if text ~= "" then
			local width = button.text:GetStringWidth() + 6
			button:SetWidth(width)
			shown[#shown + 1] = { button, width }
			total = total + width + 14
		end
	end
	local x = db.infoCenter and math.max(0, (bar:GetWidth() - total) / 2) or 12
	for _, entry in ipairs(shown) do
		entry[1]:SetPoint("LEFT", bar, "LEFT", x, 0)
		x = x + entry[2] + 14
	end
end

--- Cria a barra e a atualiza uma vez por segundo.
function M.Init()
	if not ns.Enabled("infobar") then return end
	bar = CreateFrame("Frame", "MVSMPVPInfoBar", UIParent)
	bar:SetHeight(20)
	bar:SetFrameStrata("MEDIUM")
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0.03, 0.03, 0.04, 0.85)
	for i, item in ipairs(M.ITEMS) do
		local button = CreateFrame("Button", nil, bar)
		button:SetHeight(20)
		button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		button.text:SetPoint("LEFT")
		if type(item[4]) == "function" then
			button:SetScript("OnClick", function()
				if not InCombatLockdown() then item[4]() end
			end)
		end
		local enter, leave
		if item[5] then
			enter = function(self)
				ns.Tip:SetOwner(self, ns.db.infoBottom and "ANCHOR_TOP" or "ANCHOR_BOTTOM")
				item[5](ns.Tip)
				ns.Tip:Show()
			end
			leave = function() ns.Tip:Hide() end
			button:SetScript("OnEnter", enter)
			button:SetScript("OnLeave", leave)
		end
		if type(item[4]) == "string" then ns.Press(button, item[4], enter, leave) end
		buttons[i] = button
	end
	C_Timer.NewTicker(1, M.Refresh)
	M.Refresh()
end
