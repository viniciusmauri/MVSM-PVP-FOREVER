-- Janela do guia: abas de level, profissão e farm. Só lê o jogo com ela aberta; as contas estão na Guide.lua.
local _, ns = ...

local M = ns.modules.guide

local ROWS, WIDTH, HEIGHT = 9, 360, 36
local HALF = 150 -- a posição gravada é o centro de uma caixa de 300, a mesma do Editar UI
local TABS = { { "level", "Level" }, { "craft", "Profissão" }, { "farm", "Farm" } }
local TOP = { level = 104, craft = 136, farm = 104 } -- onde a lista começa em cada aba

local window
local offset, list = 0, {}
local line -- profissão escolhida

local function Label(parent, font, size, point, x, y, width, justify)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint(point, x, y)
	text:SetJustifyH(justify or "LEFT")
	text:SetWordWrap(false)
	if width then text:SetWidth(width) end
	return ns.Font(text, size)
end

--- Duração curta: "2 h 05" ou "45 min".
local function Time(seconds)
	if seconds >= 3600 then return ("%d h %02d"):format(seconds / 3600, seconds / 60 % 60) end
	return ("%d min"):format(math.max(1, seconds / 60))
end

local function Yards(step)
	if not step.yards then return ns.T("longe") end
	local meters = step.yards * 0.9144
	return meters >= 1000 and ("%.1f km"):format(meters / 1000) or ("%d m"):format(meters)
end

local function OneLine(text)
	return (text or ""):gsub("|n", " "):gsub("%s+", " ")
end

--- Profissões mexem em telas do jogo, que ele não deixa abrir em combate.
local function Calm()
	if not InCombatLockdown() then return true end
	ns.Print(ns.T("saia do combate para abrir a profissão."))
end

-- Cada aba: ler a lista, pintar uma linha, clicar e explicar no tooltip ---------------------------

local VIEW = {}

VIEW.level = {
	empty = "Nenhuma missão por aqui. Abra o mapa e vá até uma zona com missões.",
	Read = function()
		local percent, left = M.Pace()
		local first
		if GameRulesUtil.IsPlayerAtEffectiveMaxLevel() then
			first = ns.T("Nível máximo")
		else
			first = ns.T("Nível %d, %d%%"):format(UnitLevel("player"), percent) .. (left and "  |cff999999" .. ns.T("próximo em %s"):format(Time(left)) .. "|r" or "")
		end
		local name, done, total = M.Story()
		local second = name and ns.T("História de %s: %d de %d"):format(name, done, total) or ""
		if C_PlayerInfo.CanPlayerEnterChromieTime() and UnitChromieTimeID("player") == 0 then
			second = ns.T("Dica: a Chromie, em Stormwind ou Orgrimmar, deixa escolher a expansão para upar.")
		end
		return M.Level(), first .. "\n" .. second
	end,
	Paint = function(row, step)
		local mine = M.Following()
		row.icon:SetTexture(nil)
		row.icon:SetAtlas(step.offer and "QuestNormal" or step.ready and "UI-QuestIcon-TurnIn-Normal" or "Waypoint-MapPin-Tracked")
		row.name:SetText(step.name)
		row.sub:SetText(step.text)
		row.right:SetText(Yards(step))
		row.under:SetText(step.story and ns.T("Campanha") or step.group and ns.T("Em grupo") or step.trivial and ns.T("Sem XP") or "")
		return mine ~= nil and mine.id == step.id
	end,
	Click = function(step) M.Follow(step) end,
	Tip = function(step)
		ns.Tip:AddLine(step.zone, 0.8, 0.8, 0.8)
		ns.Tip:AddLine(step.text, 1, 1, 1, true)
		return "Clique: o marcador do jogo aponta para lá."
	end,
}

local KIND = { learn = "Aprender", gather = "Coletar" }

VIEW.craft = {
	empty = "Clique no ícone de uma profissão para ler as suas receitas.",
	Read = function()
		local plan = M.plans[line]
		if not plan then return {}, "" end
		local parts = { ("%s  %d/%d"):format(plan.name or "", plan.skill, plan.max) }
		if plan.points > 0 then parts[#parts + 1] = ns.T("%d de conhecimento para gastar"):format(plan.points) end
		local second = plan.focus and ns.T("Concentração %d/%d"):format(plan.focus, plan.focusMax or 0) or ""
		return plan.steps, table.concat(parts, "  ·  ") .. "\n" .. second
	end,
	Paint = function(row, step)
		row.icon:SetTexture(step.icon or 134400)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.name:SetText(step.name)
		if step.kind == "craft" then
			row.sub:SetText((step.first and ns.T("Primeira vez") or step.tries == 1 and ns.T("Sobe sempre") or ns.T("Pode subir"))
				.. (step.ready > 0 and ns.T(", dá para fazer %d"):format(step.ready) or ""))
			row.right:SetText(step.cost > 0 and (step.priced and "" or "+") .. ns.modules.gold.Coin(step.cost) or "")
			row.under:SetText(C_TradeSkillUI.IsRecipeTracked(step.id, false) and ns.T("No farm") or "")
		else
			row.sub:SetText(OneLine(step.source))
			row.right:SetText(ns.T(KIND[step.kind]))
			row.under:SetText("")
		end
		return step.kind == "craft" and C_TradeSkillUI.IsRecipeTracked(step.id, false)
	end,
	Click = function(step, mouse)
		if mouse == "RightButton" then
			if step.kind == "gather" then return end
			C_TradeSkillUI.SetRecipeTracked(step.id, not C_TradeSkillUI.IsRecipeTracked(step.id, false), false)
		elseif Calm() then
			C_TradeSkillUI.OpenRecipe(step.id)
		end
	end,
	Tip = function(step)
		if step.source and step.source ~= "" then ns.Tip:AddLine(step.source, 1, 1, 1, true) end
		if step.kind == "craft" then
			for _, reagent in ipairs(M.Reagents(step.id)) do
				local enough = reagent.have >= reagent.need
				ns.Tip:AddLine(("%s  %d/%d"):format(reagent.name, reagent.have, reagent.need), enough and 0.5 or 1, enough and 0.9 or 0.5, 0.4)
			end
			if step.tries > 1 then ns.Tip:AddLine(ns.T("A chance de subir não é informada pelo jogo; a ordem usa uma estimativa."), 0.6, 0.6, 0.6, true) end
			if not step.priced then ns.Tip:AddLine(ns.T("Falta o preço de algum material: faça uma busca completa na casa de leilões."), 0.6, 0.6, 0.6, true) end
		end
		return step.kind == "gather" and "Clique: abrir na profissão." or "Clique: abrir a receita. Direito: pôr ou tirar os materiais da aba Farm."
	end,
}

VIEW.farm = {
	empty = "Clique com o botão direito numa receita da aba Profissão para juntar os materiais aqui.",
	Read = function()
		local items = M.Farm()
		local missing, cost = 0, 0
		for _, item in ipairs(items) do
			if item.missing > 0 then
				missing = missing + 1
				cost = cost + (item.price or 0) * item.missing
			end
		end
		if #items == 0 then return items, "" end
		local first = missing == 0 and ns.T("Você já tem tudo.") or ns.T("Faltam %d de %d materiais"):format(missing, #items)
		return items, first .. "\n" .. (cost > 0 and ns.T("Comprar o que falta: cerca de %s"):format(ns.modules.gold.Coin(cost)) or "")
	end,
	Paint = function(row, item)
		row.icon:SetTexture(item.icon or 134400)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.name:SetText(item.name)
		row.sub:SetText(item.where and ns.T("%s, %d pontos seus"):format(item.where.zone, item.where.count) or ns.T("Sem ponto gravado"))
		row.right:SetText(("%d/%d"):format(item.have, item.need))
		row.under:SetText(item.missing > 0 and item.price and ns.modules.gold.Coin(item.price * item.missing) or "")
		return item.missing == 0
	end,
	Click = function(item)
		if item.where then
			M.Pin(item.where)
		else
			ns.Print(ns.T("colete este material uma vez, com Farm de gold ligado, para o guia guardar o lugar."))
		end
	end,
	Tip = function(item)
		if item.where then
			ns.Tip:AddLine(ns.T("Zona em que você mais coletou: %s"):format(item.where.zone), 1, 1, 1, true)
			return "Clique: marcador no ponto. A rota da zona fica em Farm de gold."
		end
		return "O guia mostra só lugares em que você já coletou."
	end,
}

-- Janela -----------------------------------------------------------------------------------------

local function View()
	return VIEW[ns.db.guideTab] or VIEW.level
end

local function Rows()
	offset = math.max(0, math.min(offset, #list - ROWS))
	local view, c = View(), ns.modules.style.Accent()
	for i, row in ipairs(window.rows) do
		local step = list[offset + i]
		row.step = step
		row:SetShown(step ~= nil)
		if step then
			local mark = view.Paint(row, step)
			row.mark:SetColorTexture(c.r, c.g, c.b, mark and 1 or 0)
		end
	end
	window.count:SetText(#list > ROWS and ("%d-%d / %d"):format(offset + 1, offset + ROWS, #list) or "")
end

--- Ícones das profissões, só na aba delas.
local function Icons()
	local all = ns.db.guideTab == "craft" and M.Professions() or {}
	local c = ns.modules.style.Accent()
	for i, button in ipairs(window.icons) do
		local profession = all[i]
		button.profession = profession
		button:SetShown(profession ~= nil)
		if profession then
			button.icon:SetTexture(profession.icon)
			button.icon:SetDesaturated(line ~= nil and line ~= profession.line)
			button.mark:SetColorTexture(c.r, c.g, c.b, line == profession.line and 1 or 0)
		end
	end
end

--- Relê a aba aberta.
function M.Refresh()
	if not window or not window:IsShown() then return end
	local view, top = View(), TOP[ns.db.guideTab] or TOP.level
	local info
	list, info = view.Read()
	window.info:ClearAllPoints()
	window.info:SetPoint("TOPLEFT", 10, 40 - top)
	window.info:SetText(info)
	window.body:ClearAllPoints()
	window.body:SetPoint("TOPLEFT", 6, -top)
	window.empty:SetText(ns.T(view.empty))
	window.empty:SetShown(#list == 0)
	window.next:SetShown(ns.db.guideTab == "level")
	Icons()
	Rows()
	window:SetHeight(top + math.max(1, math.min(ROWS, #list)) * HEIGHT + (ns.db.guideTab == "level" and 36 or 6))
end

local function Paint()
	local c = ns.modules.style.Accent()
	for i, tab in ipairs(window.tabs) do tab.line:SetColorTexture(c.r, c.g, c.b, TABS[i][1] == ns.db.guideTab and 1 or 0) end
end

local function Switch(name)
	ns.db.guideTab, offset = name, 0
	Paint()
	M.Refresh()
end

--- Abre a profissão na janela do jogo; a leitura vem quando as receitas chegam.
local function Choose(profession)
	line, offset = profession.line, 0
	local open = C_TradeSkillUI.GetBaseProfessionInfo()
	if open and open.professionID == line then
		M.ReadProfession()
	elseif Calm() then
		C_TradeSkillUI.OpenTradeSkill(line)
	end
	M.Refresh()
end

local function Tooltip(row)
	if not row.step then return end
	ns.Tip:SetOwner(row, "ANCHOR_RIGHT")
	ns.Tip:SetText(row.step.name)
	local help = View().Tip(row.step)
	ns.Tip:AddLine(ns.T(help), 0.6, 0.6, 0.6, true)
	ns.Tip:Show()
end

local function Row(i)
	local row = CreateFrame("Button", nil, window.body)
	row:SetSize(WIDTH - 12, HEIGHT - 2)
	row:SetPoint("TOPLEFT", 0, -(i - 1) * HEIGHT)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	ns.modules.lines.Add(row, nil, 0, 0, 0, 0)
	local hover = row:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	hover:SetColorTexture(1, 1, 1, 0.08)
	row.mark = row:CreateTexture(nil, "BORDER")
	row.mark:SetPoint("TOPLEFT")
	row.mark:SetPoint("BOTTOMLEFT")
	row.mark:SetWidth(3)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(24, 24)
	row.icon:SetPoint("LEFT", 8, 0)
	row.name = Label(row, "GameFontHighlight", 13, "TOPLEFT", 40, -3, 222)
	row.sub = Label(row, "GameFontDisable", 11, "BOTTOMLEFT", 40, 4, 222)
	row.right = Label(row, "GameFontHighlight", 12, "TOPRIGHT", -6, -3, 76, "RIGHT")
	row.under = Label(row, "GameFontDisable", 11, "BOTTOMRIGHT", -6, 4, 76, "RIGHT")
	row:SetScript("OnClick", function(self, mouse)
		if not self.step then return end
		View().Click(self.step, mouse)
		M.Refresh()
	end)
	ns.modules.own.Grip(row, window)
	row:SetScript("OnEnter", Tooltip)
	row:SetScript("OnLeave", function() ns.Tip:Hide() end)
	return row
end

local function Icon(i)
	local button = CreateFrame("Button", nil, window)
	button:SetSize(26, 26)
	button:SetPoint("TOPLEFT", 10 + (i - 1) * 34, -64)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints()
	button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.mark = button:CreateTexture(nil, "OVERLAY")
	button.mark:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -1)
	button.mark:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -1)
	button.mark:SetHeight(2)
	button:SetScript("OnClick", function(self) if self.profession then Choose(self.profession) end end)
	button:SetScript("OnEnter", function(self)
		if not self.profession then return end
		ns.Tip:SetOwner(self, "ANCHOR_TOP")
		ns.Tip:SetText(("%s  %d/%d"):format(self.profession.name, self.profession.skill, self.profession.max))
		ns.Tip:Show()
	end)
	button:SetScript("OnLeave", function() ns.Tip:Hide() end)
	return button
end

-- só escutados com a janela aberta
local EVENTS = { "QUEST_LOG_UPDATE", "QUESTLINE_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_XP_UPDATE", "TRADE_SKILL_LIST_UPDATE",
	"TRACKED_RECIPE_UPDATE", "BAG_UPDATE_DELAYED" }

local function Create()
	window = CreateFrame("Frame", "MVSMPVPGuide", UIParent)
	window:SetSize(WIDTH, 200)
	ns.Skin(window)
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta * 3
		Rows()
	end)
	local title = Label(window, "GameFontNormal", 14, "TOPLEFT", 10, -12)
	ns.ClassText(title)
	title:SetText(ns.T("Guia"))
	window.count = Label(window, "GameFontDisable", 12, "TOPRIGHT", -60, -13, nil, "RIGHT")
	local close = ns.Flat(CreateFrame("Button", nil, window, "UIPanelCloseButton"), "close")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() window:Hide() end)
	window.tabs = {}
	for i, entry in ipairs(TABS) do
		local tab = CreateFrame("Button", nil, window)
		tab:SetSize(90, 22)
		tab:SetPoint("TOPLEFT", 10 + (i - 1) * 96, -34)
		Label(tab, "GameFontHighlight", 13, "LEFT", 0, 0):SetText(ns.T(entry[2]))
		tab.line = tab:CreateTexture(nil, "ARTWORK")
		tab.line:SetPoint("BOTTOMLEFT")
		tab.line:SetPoint("BOTTOMRIGHT")
		tab.line:SetHeight(2)
		ns.modules.own.Grip(tab, window)
		tab:SetScript("OnClick", function() Switch(entry[1]) end)
		window.tabs[i] = tab
	end
	window.info = Label(window, "GameFontHighlight", 12, "TOPLEFT", 10, -64, WIDTH - 20)
	window.info:SetSpacing(3)
	window.icons = {}
	for i = 1, 5 do window.icons[i] = Icon(i) end
	window.body = CreateFrame("Frame", nil, window)
	window.body:SetSize(WIDTH - 12, ROWS * HEIGHT)
	window.empty = Label(window.body, "GameFontDisable", 12, "TOPLEFT", 4, -4, WIDTH - 24)
	window.empty:SetWordWrap(true)
	window.rows = {}
	for i = 1, ROWS do window.rows[i] = Row(i) end
	window.next = ns.Flat(CreateFrame("Button", nil, window, "UIPanelButtonTemplate"), "button")
	window.next:SetSize(150, 24)
	window.next:SetPoint("BOTTOMLEFT", 8, 6)
	window.next:SetText(ns.T("Seguir o próximo"))
	window.next:SetScript("OnClick", function()
		if not M.Next() then ns.Print(ns.T("nenhum passo por aqui.")) end
		M.Refresh()
	end)
	Paint()

	-- os avisos chegam em rajada: uma leitura só por vez
	local waiting, recipes
	window:SetScript("OnEvent", function(_, event)
		if event == "TRADE_SKILL_LIST_UPDATE" then recipes = true end
		if event == "ZONE_CHANGED_NEW_AREA" then M.AskZone() end
		if waiting then return end
		waiting = true
		C_Timer.After(0.5, function()
			waiting = nil
			if recipes and window:IsShown() and ns.db.guideTab == "craft" then
				recipes = nil
				local plan = M.ReadProfession()
				if plan then line = plan.line end
			end
			M.Refresh()
		end)
	end)
	window:SetScript("OnShow", function(self)
		for _, event in ipairs(EVENTS) do self:RegisterEvent(event) end
		-- a distância muda andando
		self.ticker = C_Timer.NewTicker(3, function()
			if ns.db.guideTab == "level" and not self:IsMouseOver() then M.Refresh() end
		end)
		M.AskZone()
		M.Refresh()
	end)
	window:SetScript("OnHide", function(self)
		self:UnregisterAllEvents()
		if self.ticker then
			self.ticker:Cancel()
			self.ticker = nil
		end
	end)
	window:Hide()
	ns.modules.own.Add(window, { lock = { -32, -8 }, x = "guideX", y = "guideY", start = { -420, -60 }, half = HALF })
end

--- Pede ao jogo as missões que a zona oferece; a resposta vem no QUESTLINE_UPDATE.
function M.AskZone()
	local zone = M.Zone()
	if zone then C_QuestLine.RequestQuestLinesForMap(zone.mapID) end
end

function M.Move()
	if window then ns.modules.own.Place(window) end
end

--- Abre ou fecha a janela.
function M.Toggle()
	if not window then Create() end
	window:SetShown(not window:IsShown())
end

--- Abre na aba Level, sem fechar se já estiver aberta.
function M.Open()
	if window and window:IsShown() then return M.Refresh() end
	if not window then Create() end
	Switch("level")
	window:Show()
end

table.insert(ns.modules.unlock.ELEMENTS, { "Guia", WIDTH, HALF * 2, function() return ns.db.guideX, ns.db.guideY end,
	function(x, y)
		ns.db.guideX, ns.db.guideY = x, y
		M.Move()
	end, { -420, -60 } })
