-- Painel de personagens: uma linha por personagem com nível, nível de item, posto de PvP, Honor e ouro.
-- Cada personagem grava os próprios dados quando está logado; os outros aparecem como estavam na última vez.
local _, ns = ...

local M = {}
ns.modules.weekly = M

local HONOR = 1792
local ROWS, LINE, WIDTH = 14, 22, 640
-- título, posição e largura
M.COLUMNS = { { "Personagem", 10, 130 }, { "Nível", 144, 44 }, { "iLvl", 192, 44 }, { "Posto de PvP", 240, 160 },
	{ "Pontos do posto", 404, 96 }, { "Honor", 504, 50 }, { "Ouro", 558, 74 } }
local window, offset = nil, 0
local queued = false

local function Plain(value)
	if issecretvalue(value) then return nil end
	return value
end

--- Nome do posto, como na aba de PvP do personagem.
local function Title(rank)
	if rank <= 0 then return PVP_RANK_0_NAME end
	local side = UnitFactionGroup("player") == "Alliance" and 1 or 0
	return GetText(("PVP_RANK_%d_%d"):format(Enum.PvPRanks.Rank_1 + rank - 1, side), UnitSex("player")) or ""
end

--- Grava o personagem logado. Dado que o jogo ainda não carregou não apaga o que já estava guardado.
local function Save()
	local char = ns.Char()
	local week = char.week or {}
	char.week = week
	week.seen = time()
	local _, equipped = GetAverageItemLevel()
	week.char, week.level = UnitLevel("player"), Plain(equipped) or week.level
	week.money = GetMoney()
	local honor = C_CurrencyInfo.GetCurrencyInfo(HONOR)
	week.honor = honor and Plain(honor.quantity) or week.honor
	local pvp = C_MajorFactions.GetMajorFactionProgressionInfo(Constants.MajorFactionsConsts.PVP_RANK_POINTS_FACTION_ID)
	if pvp then
		week.rank, week.title = pvp.renownLevel, Title(pvp.renownLevel)
		week.points, week.next, week.top = pvp.renownReputationEarned, pvp.renownLevelThreshold, pvp.currentWeekProgressiveMaxLevel
	end
	M.Draw()
end

--- Junta os avisos do jogo em uma gravação só; em combate ou dentro da partida, fica para depois.
local function Queue()
	if queued then return end
	queued = true
	C_Timer.After(1, function()
		queued = false
		local _, kind = IsInInstance()
		if InCombatLockdown() or kind == "pvp" then return end
		Save()
	end)
end

--- Personagens gravados: o logado em cima, depois por posto e nível.
function M.List()
	local list, me = {}, ns.Me()
	for name, char in pairs(ns.db.chars) do
		if char.week then list[#list + 1] = { name = name, char = char, rank = char.week.rank or 0, level = char.week.char or 0, me = name == me } end
	end
	table.sort(list, function(a, b)
		if a.me ~= b.me then return a.me end
		if a.rank ~= b.rank then return a.rank > b.rank end
		if a.level ~= b.level then return a.level > b.level end
		return a.name < b.name
	end)
	return list
end

--- Tira um personagem do painel; ele volta quando logar.
function M.Forget(name)
	if name == ns.Me() then return end
	ns.db.chars[name].week = nil
	M.Draw()
end

local function Tooltip(row)
	local entry = row.entry
	if not entry or not entry.char.week then return end -- linha de um personagem já removido
	local week = entry.char.week
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(ns.Short(entry.name))
	GameTooltip:AddDoubleLine(ns.T("Visto em"), date("%d/%m %H:%M", week.seen), 1, 1, 1, 1, 1, 1)
	if week.top then GameTooltip:AddDoubleLine(ns.T("Posto máximo na semana em que foi visto"), week.top, 1, 1, 1, 1, 1, 1) end
	if not entry.me then GameTooltip:AddLine(ns.T("Clique direito: tirar do painel"), 0.6, 0.6, 0.6) end
	GameTooltip:Show()
end

--- Redesenha o painel aberto.
function M.Draw()
	if not window or not window:IsShown() then return end
	local list = M.List()
	offset = math.max(0, math.min(offset, #list - ROWS))
	for i, row in ipairs(window.rows) do
		local entry = list[i + offset]
		row.entry = entry
		row:SetShown(entry ~= nil)
		if entry then
			local week, cells = entry.char.week, row.cells
			local color = C_ClassColor.GetClassColor(entry.char.class or "PRIEST")
			local short = ns.Short(entry.name)
			cells[1]:SetText((color and color:WrapTextInColorCode(short) or short) .. (entry.me and " *" or ""))
			cells[2]:SetText(week.char or "-")
			cells[3]:SetText(week.level and ("%d"):format(week.level) or "-")
			cells[4]:SetText(week.rank and week.rank > 0 and ("%d  |cff999999%s|r"):format(week.rank, week.title) or "-")
			cells[5]:SetText(week.points and ("%d / %d"):format(week.points, week.next) or "-")
			cells[6]:SetText(week.honor and BreakUpLargeNumbers(week.honor) or "-")
			cells[7]:SetText(("%s g"):format(BreakUpLargeNumbers(math.floor((week.money or 0) / 10000))))
		end
	end
	window.empty:SetShown(#list == 0)
	local shown = math.max(1, math.min(ROWS, #list))
	window.foot:SetText(#list > ROWS and ns.T("%d a %d de %d. Role para ver mais."):format(offset + 1, offset + shown, #list)
		or ns.T("Cada personagem precisa logar uma vez."))
	window:SetHeight(84 + shown * LINE)
end

local function Label(parent, font, size, x, y, width)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint("TOPLEFT", x, y)
	text:SetJustifyH("LEFT")
	if width then
		text:SetWidth(width)
		text:SetWordWrap(false)
	end
	return ns.Font(text, size)
end

local function Create()
	window = CreateFrame("Frame", "MVSMPVPWeekly", UIParent)
	window:SetSize(WIDTH, 120)
	window:SetFrameStrata("HIGH")
	ns.Skin(window)
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta
		M.Draw()
	end)
	local title = Label(window, "GameFontNormal", 14, 10, -10)
	ns.ClassText(title)
	title:SetText(ns.T("Personagens"))
	local close = ns.Flat(CreateFrame("Button", nil, window, "UIPanelCloseButton"), "close")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() window:Hide() end)
	for _, column in ipairs(M.COLUMNS) do
		Label(window, "GameFontDisable", 11, column[2], -36, column[3]):SetText(ns.T(column[1]))
	end
	window.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, window)
		row:SetSize(WIDTH - 8, LINE)
		row:SetPoint("TOPLEFT", 4, -54 - (i - 1) * LINE)
		row:RegisterForClicks("RightButtonUp")
		ns.modules.lines.Add(row)
		local hover = row:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetTexture("Interface\\Buttons\\WHITE8X8")
		hover:SetVertexColor(1, 1, 1, 0.08)
		row.cells = {}
		for c, column in ipairs(M.COLUMNS) do
			row.cells[c] = Label(row, "GameFontHighlight", 12, column[2] - 4, -5, column[3])
		end
		ns.modules.own.Grip(row, window)
		row:SetScript("OnEnter", Tooltip)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		row:SetScript("OnClick", function(self)
			GameTooltip:Hide()
			if self.entry then M.Forget(self.entry.name) end
		end)
		window.rows[i] = row
	end
	window.empty = Label(window, "GameFontDisable", 12, 10, -59)
	window.empty:SetText(ns.T("Entre em cada personagem uma vez para ele aparecer aqui."))
	window.foot = window:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	window.foot:SetPoint("BOTTOMLEFT", 10, 9)
	ns.Font(window.foot, 11)
	table.insert(UISpecialFrames, "MVSMPVPWeekly") -- fecha com Esc
	window:SetScript("OnShow", M.Draw)
	window:Hide()
	ns.modules.own.Add(window, { lock = { -32, -8 }, x = "weeklyX", y = "weeklyY", start = { 0, 60 }, half = 100 })
end

--- Posição escolhida no Editar UI.
function M.Move()
	if window then ns.modules.own.Place(window) end
end

--- Abre ou fecha o painel.
function M.Toggle()
	if not window then Create() end
	window:SetShown(not window:IsShown())
end

table.insert(ns.modules.unlock.ELEMENTS, { "Personagens", WIDTH, 200, function() return ns.db.weeklyX, ns.db.weeklyY end,
	function(x, y)
		ns.db.weeklyX, ns.db.weeklyY = x, y
		M.Move()
	end, { 0, 60 } })

function M.Init()
	if not ns.Enabled("weekly") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP", "PLAYER_MONEY", "UPDATE_FACTION",
		"MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "CURRENCY_DISPLAY_UPDATE", "PLAYER_AVG_ITEM_LEVEL_UPDATE" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", Queue)
end
