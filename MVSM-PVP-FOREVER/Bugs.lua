-- Coletor e janela de erros de Lua (ideia do !BugGrabber e do BugSack): guarda o erro com a pilha, avisa
-- no chat e com som, pinta o ícone de vermelho e mostra os erros por sessão, com busca e texto copiável.
local _, ns = ...

local M = {}
ns.modules.bugs = M

local MAX, PER_SECOND = 200, 10
local waiting = {} -- erros pegos antes de o SavedVariables carregar
local second, inSecond = 0, 0
local ready, window, button
local tab, index = "all", 1

local function Safe(value, fallback)
	if issecretvalue(value) then return fallback end
	return value and tostring(value) or ""
end

--- Guarda um erro; repetido na mesma sessão só soma o contador.
function M.Store(message, stack, locals)
	local now = math.floor(GetTime())
	if now ~= second then second, inSecond = now, 0 end
	inSecond = inSecond + 1
	if inSecond > PER_SECOND then return end -- uma enxurrada travaria o jogo
	local bug = { message = Safe(message, "erro com valor secreto"), stack = Safe(stack, ""), locals = Safe(locals, ""),
		time = time(), count = 1 }
	if not ready then
		waiting[#waiting + 1] = bug
		return
	end
	M.Add(bug)
end

function M.Add(bug)
	bug.session = ns.db.bugSession
	local bugs = ns.db.bugLog
	for _, other in ipairs(bugs) do
		if other.session == bug.session and other.message == bug.message then
			other.count = other.count + 1
			M.Update()
			return
		end
	end
	bugs[#bugs + 1] = bug
	while #bugs > MAX do table.remove(bugs, 1) end
	if ns.db.bugChat then
		ns.Print(("%s |cffffff00/mvsm bugs|r"):format(ns.T("há um erro novo de addon. Veja com")))
	end
	if ns.db.bugSound then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
	M.Update()
	if ns.db.bugPopup and not InCombatLockdown() then M.Open() end
end

--- Erros da aba escolhida que batem com a busca.
function M.List(which, term)
	local list, current = {}, ns.db.bugSession
	term = (term or ""):lower()
	for _, bug in ipairs(ns.db.bugLog) do
		if (which == "all" or (which == "current" and bug.session == current) or (which == "last" and bug.session == current - 1))
			and (term == "" or (bug.message .. bug.stack):lower():find(term, 1, true)) then
			list[#list + 1] = bug
		end
	end
	return list
end

--- Texto completo de um erro, com as cores de leitura.
function M.Format(bug)
	return ("|cffffffff%dx|r %s\n\n|cffffff00%s|r\n%s\n\n|cffffff00%s|r\n%s"):format(bug.count, bug.message,
		ns.T("Pilha:"), bug.stack, ns.T("Variáveis:"), bug.locals)
end

local function Show()
	local list = M.List(tab, window.search:GetText())
	index = math.min(math.max(index, 1), math.max(#list, 1))
	local bug = list[index]
	window.count:SetText(("%d/%d"):format(bug and index or 0, #list))
	window.session:SetText(bug and ("%s  %s %d"):format(date("%d/%m %H:%M:%S", bug.time), ns.T("sessão"), bug.session) or "")
	window.text:SetText(bug and M.Format(bug) or ns.T("Nenhum erro. Que bom!"))
	window.previous:SetEnabled(index > 1)
	window.next:SetEnabled(index < #list)
end

--- Atualiza o ícone do minimapa e a janela aberta.
function M.Update()
	if button then
		local count = #M.List("current")
		button.icon:SetVertexColor(count > 0 and 1 or 0.3, count > 0 and 0.2 or 0.9, 0.3)
		button.count:SetText(count > 0 and count or "")
	end
	if window and window:IsShown() then Show() end
end

local function Button(label, width, onClick)
	local made = ns.ClassButton(CreateFrame("Button", nil, window, "UIPanelButtonTemplate"))
	made:SetSize(width, 24)
	made:SetText(ns.T(label))
	made:SetScript("OnClick", onClick)
	return made
end

local function Check(label, key, x)
	local check = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
	check:SetPoint("BOTTOMLEFT", x, 36)
	check:SetSize(24, 24)
	check:SetChecked(ns.db[key])
	check:SetScript("OnClick", function(self) ns.db[key] = self:GetChecked() and true or false end)
	local text = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("LEFT", check, "RIGHT", 2, 0)
	text:SetText(ns.T(label))
end

local function Build()
	window = CreateFrame("Frame", "MVSMPVPBugs", UIParent, "BasicFrameTemplateWithInset")
	window:SetSize(640, 460)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:SetClampedToScreen(true)
	window:SetMovable(true)
	window:EnableMouse(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	if ns.Enabled("modern") then ns.modules.style.Theme(window) end
	local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	ns.ClassText(title)
	title:SetPoint("TOP", 0, -5)
	title:SetText(ns.T("Erros de addons"))
	window.session = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	window.session:SetPoint("TOPLEFT", 14, -34)
	window.count = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	window.count:SetPoint("TOPRIGHT", -200, -34)
	window.search = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
	window.search:SetSize(170, 20)
	window.search:SetPoint("TOPRIGHT", -12, -30)
	window.search:SetAutoFocus(false)
	window.search:SetScript("OnTextChanged", function() index = 1 Show() end)
	window.search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 14, -58)
	scroll:SetPoint("BOTTOMRIGHT", -32, 66)
	window.text = CreateFrame("EditBox", nil, scroll)
	window.text:SetMultiLine(true) -- Ctrl+A e Ctrl+C copiam
	window.text:SetAutoFocus(false)
	window.text:SetFontObject("GameFontHighlightSmall")
	window.text:SetWidth(590)
	window.text:SetScript("OnEscapePressed", window.text.ClearFocus)
	scroll:SetScrollChild(window.text)
	Check("Som", "bugSound", 10)
	Check("Aviso no chat", "bugChat", 110)
	Check("Abrir sozinha", "bugPopup", 250)
	window.previous = Button("Anterior", 90, function() index = index - 1 Show() end)
	window.previous:SetPoint("BOTTOMRIGHT", -112, 36)
	window.next = Button("Próximo", 90, function() index = index + 1 Show() end)
	window.next:SetPoint("BOTTOMRIGHT", -14, 36)
	for i, entry in ipairs({ { "all", "Todos os erros" }, { "current", "Sessão atual" }, { "last", "Sessão anterior" } }) do
		Button(entry[2], 140, function() tab, index = entry[1], math.huge Show() end):SetPoint("BOTTOMLEFT", 10 + (i - 1) * 144, 8)
	end
	Button("Apagar tudo", 120, function()
		ns.db.bugLog = {}
		M.Update()
	end):SetPoint("BOTTOMRIGHT", -14, 8)
	table.insert(UISpecialFrames, "MVSMPVPBugs")
	window:Hide()
end

--- Abre a janela no erro mais novo.
function M.Open()
	if not ready then return end
	if not window then Build() end
	index = #M.List(tab)
	window:Show()
	Show()
end

function M.Toggle()
	if window and window:IsShown() then window:Hide() else M.Open() end
end

local catcher = CreateFrame("Frame")
catcher:SetScript("OnEvent", function(_, event, first, second_, third, fourth)
	if event == "SCRIPT_ERROR" then
		M.Store(second_, third, fourth)
	else -- ação bloqueada ou proibida
		M.Store(("%s: %s %s"):format(event, Safe(first, "?"), Safe(second_, "?")), debugstack and debugstack(3), "")
	end
end)
-- o !BugGrabber já cuida disso quando está ativo
if not C_AddOns.IsAddOnLoaded("!BugGrabber") then
	if C_ScriptErrors then
		catcher:RegisterEvent("SCRIPT_ERROR")
	else
		local previous = geterrorhandler()
		seterrorhandler(function(message)
			M.Store(message, debugstack(3), debuglocals(3))
			return previous(message)
		end)
	end
	catcher:RegisterEvent("ADDON_ACTION_BLOCKED")
	catcher:RegisterEvent("ADDON_ACTION_FORBIDDEN")
end

--- Passa os erros do login para o histórico, cala a janela do jogo e cria o ícone.
function M.Init()
	if not ns.Enabled("bugs") then
		catcher:UnregisterAllEvents()
		return
	end
	ns.db.bugSession = ns.db.bugSession + 1
	ready = true
	if ScriptErrorsFrame then ScriptErrorsFrame:Hide() end
	if ScriptErrorsEventFrame then ScriptErrorsEventFrame:UnregisterAllEvents() end
	button = CreateFrame("Button", "MVSMPVPBugIcon", Minimap)
	button:SetSize(24, 24)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:SetPoint("CENTER", Minimap, "BOTTOMLEFT", 6, 6)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints()
	button.icon:SetTexture("Interface\\HelpFrame\\HelpIcon-Bug")
	button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	button.count:SetPoint("BOTTOMRIGHT")
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", function(_, click)
		if click == "RightButton" then ns.modules.options.Open("bugs") else M.Toggle() end
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine(ns.T("Erros de addons"))
		GameTooltip:AddLine(("%d %s"):format(#M.List("current"), ns.T("nesta sessão")), 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	for _, bug in ipairs(waiting) do M.Add(bug) end
	waiting = {}
	M.Update()
end
