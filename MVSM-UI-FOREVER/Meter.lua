-- Medidor de dano: a janela é a do próprio jogo, com barras lisas, cabeçalho limpo e a cor de destaque do MVSM UI.
-- Os números continuam sendo do jogo: em combate são secretos e aqui ninguém os lê. Só aparência: texturas, cores
-- e fontes. Largura, altura, cor por classe e transparência seguem o Modo de Edição.
local _, ns = ...

local M = {}
ns.modules.meter = M
local style = ns.modules.style

local WHITE = "Interface\\Buttons\\WHITE8X8"
local RESET = "damageMeterResetOnNewInstance"
local hooked = setmetatable({}, { __mode = "k" })
local dressed = setmetatable({}, { __mode = "k" }) -- janelas com o cabeçalho já refeito

local function Gray(texture)
	if texture then texture:SetDesaturated(true) end
end

--- Fundo da linha. O jogo repõe a arte dele sempre que muda o estilo ou o tipo de dado.
local function Back(entry)
	if not ns.db.meterFlat then return end
	local back = entry:GetBackground()
	back:SetColorTexture(1, 1, 1, 0.06)
	back:ClearAllPoints()
	back:SetAllPoints(entry:GetStatusBar())
	entry:GetBackgroundEdge():SetColorTexture(0, 0, 0, 0) -- pela cor: a transparência o jogo repõe
end

--- Textura e fonte de uma linha.
local function Entry(entry)
	local path = ns.modules.media.Path(ns.db.styleTexture) or ns.db.meterFlat and WHITE
	if path then
		entry:GetStatusBar():SetStatusBarTexture(path)
		local color = entry.statusBarColor
		if color and not issecretvalue(color) then entry:GetStatusBarTexture():SetVertexColor(color:GetRGB()) end
	end
	ns.Font(entry:GetName())
	ns.Font(entry:GetValue())
	Back(entry)
	if not hooked[entry] then
		hooked[entry] = true
		hooksecurefunc(entry, "UpdateStyle", Back)
	end
end

local function Fresh(entry)
	if not hooked[entry] then Entry(entry) end
end

--- Botão de minimizar: um traço, ou um mais com a janela recolhida.
local function Minimize(window)
	local button = window:GetMinimizeButton()
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do button[get](button):SetAlpha(0) end
	style.Box(button, 0, 0, 0, 0)
	style.Hover(button, 1, -1, -1, 1)
	local sign = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	sign:SetPoint("CENTER")
	local function Sign() sign:SetText(window:IsMinimized() and "+" or "-") end
	hooksecurefunc(window, "SetMinimized", Sign)
	Sign()
end

--- Peças do cabeçalho, uma vez por janela.
local function Header(window)
	local c = style.Accent()
	local line = window:CreateTexture(nil, "BORDER")
	line:SetPoint("BOTTOMLEFT", window:GetHeader())
	line:SetPoint("BOTTOMRIGHT", window:GetHeader())
	line:SetColorTexture(c.r, c.g, c.b, 1)
	PixelUtil.SetHeight(line, 1)
	Minimize(window)
	ns.Flat(window:GetSessionDropdown(), "dropdown")
	Gray(window:GetSettingsDropdown():GetIcon())
	Gray(window:GetDamageMeterTypeDropdown().Arrow)
	window:GetDamageMeterTypeName():SetTextColor(style.Light())
	window:GetSessionTimerFontString():SetTextColor(0.7, 0.7, 0.7)
	window:GetSessionName():SetTextColor(1, 1, 1)
	style.Box(window:GetMinimizeContainer(), 0, 0, 0, 0, 0, 0, 0, 0) -- só o contorno; o fundo é o do jogo, com a transparência dele
end

--- Janela com as magias de quem foi clicado.
local function Details(source)
	source:GetBackground():SetAlpha(0)
	style.Box(source, 10, -6, -10, 8, 0.06, 0.06, 0.065, 0.95)
	ns.Flat(source:GetCloseButton(), "close")
	hooksecurefunc(source:GetScrollBox(), "Update", function() source:ForEachEntryFrame(Fresh) end)
end

--- Cabeçalho, fundo e linhas de uma janela.
local function Window(window)
	local source = window:GetSourceWindow()
	if ns.db.meterFlat then
		window:GetHeader():SetColorTexture(0.06, 0.06, 0.065, 0.95)
		window:GetBackground():SetColorTexture(0.06, 0.06, 0.065, 1)
		if not dressed[window] then
			dressed[window] = true
			Header(window)
			Details(source)
			for _, part in ipairs({ window, source }) do
				ns.modules.windows.ScrollBar(part:GetScrollBar())
				local corner = part:GetResizeButton()
				Gray(corner:GetNormalTexture())
				Gray(corner:GetHighlightTexture())
				Gray(corner:GetPushedTexture())
			end
		end
	end
	for _, text in ipairs({ window:GetDamageMeterTypeName(), window:GetSessionName(), window:GetSessionTimerFontString(),
		window:GetNotActiveFontString() }) do ns.Font(text) end
	if not hooked[window] then
		hooked[window] = true
		hooksecurefunc(window, "SetupEntry", function(_, entry) Fresh(entry) end)
	end
	window:ForEachEntryFrame(Entry)
	source:ForEachEntryFrame(Entry)
	Entry(window:GetLocalPlayerEntry())
end

function M.Refresh()
	if not M.running or not DamageMeter or not DamageMeter.windowDataList then return end
	DamageMeter:ForEachSessionWindow(Window)
end

--- Zerar ao entrar em cada instância é uma opção do jogo; aqui é só o botão.
function M.Reset(value)
	if C_CVar.GetCVar(RESET) == nil then return end
	if value ~= nil then ns.modules.plates.SetCVar(RESET, value and 1 or 0) end
	return C_CVar.GetCVarBool(RESET)
end

--- Diz se o medidor do jogo está ligado: sem ele não há janela para vestir.
function M.IsOn()
	return C_CVar.GetCVarBool("damageMeterEnabled") or false
end

--- Liga o medidor do jogo, se estiver desligado.
function M.Show()
	if not M.IsOn() then ns.modules.plates.SetCVar("damageMeterEnabled", 1) end
	M.Refresh()
end

function M.Init()
	if not ns.Enabled("meter") or not DamageMeter then return end
	M.running = true
	hooksecurefunc(DamageMeter, "SetupSessionWindow", function(_, _, data)
		if data and data.sessionWindow then Window(data.sessionWindow) end
	end)
	M.Refresh()
end
