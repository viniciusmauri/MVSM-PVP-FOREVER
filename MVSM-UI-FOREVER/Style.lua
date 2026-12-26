-- Identidade visual de toda a interface (ideia das Global Settings do EllesmereUI): fonte, textura das
-- barras, cor de destaque, molduras escuras e estilos prontos. Tudo volta ao do jogo pela opção "do jogo".
local _, ns = ...

local M = {}
ns.modules.style = M

-- fontes que já vêm com o jogo
M.FONTS = {
	{ 0, "do jogo" }, { "Fonts\\FRIZQT__.TTF", "Friz Quadrata" }, { "Fonts\\ARIALN.TTF", "Arial Narrow" },
	{ "Fonts\\MORPHEUS.TTF", "Morpheus" }, { "Fonts\\skurri.TTF", "Skurri" },
}
M.FONT_OBJECTS = { "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontNormalHuge", "GameFontHighlight",
	"GameFontHighlightSmall", "GameFontDisable", "GameFontDisableSmall", "NumberFontNormal", "NumberFontNormalSmall",
	"ChatFontNormal", "GameTooltipHeaderText", "GameTooltipText", "GameTooltipTextSmall", "SystemFont_Shadow_Med1",
	"GameFontHighlightMedium" }
local BUTTONS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
	"MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button", "PetActionButton", "StanceButton" }

-- nome e o que cada estilo pronto grava
M.PRESETS = {
	{ "game", "Do jogo", { styleFont = 0, styleTexture = 0, styleDark = 0 } },
	{ "flat", "Plano e escuro", { styleFont = "Fonts\\ARIALN.TTF", styleTexture = 2, styleDark = 60 } },
	{ "black", "Quase preto", { styleFont = "Fonts\\FRIZQT__.TTF", styleTexture = 2, styleDark = 85 } },
}

local originals = {} -- fonte original de cada objeto
local darkened = setmetatable({}, { __mode = "k" })

--- Cor de destaque da janela e da barra: a da classe ou a escolhida.
function M.Accent()
	if ns.db.styleAccent == "custom" then
		local c = ns.db.styleColor
		return { r = c[1], g = c[2], b = c[3] }
	end
	local _, class = UnitClass("player")
	return C_ClassColor.GetClassColor(class)
end

--- Cor de destaque clareada, para texto sobre o fundo escuro.
function M.Light()
	local c = M.Accent()
	return c.r * 0.6 + 0.4, c.g * 0.6 + 0.4, c.b * 0.6 + 0.4
end

--- Título das janelas do addon na cor da classe, no lugar do dourado do jogo.
function ns.ClassText(text)
	text:SetTextColor(M.Light())
	return text
end

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BORDER = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }

local PLAIN = "Interface\\AddOns\\MVSM-UI-FOREVER\\Fonts\\PTSansNarrow-Bold.ttf"

--- Fonte dos textos do addon: a escolhida na Identidade visual ou uma sem serifa que vem com ele.
function ns.Font(text, size)
	local path = ns.db.styleFont
	if path == 0 then path = PLAIN end
	local _, current, flags = text:GetFont()
	size = size or current or 12
	text:SetFont(ns.modules.themes.Heading(size) or path, size, flags or "")
	return text
end

local EDGES = { none = "", thin = "OUTLINE", thick = "THICKOUTLINE" }
local ASIA = { koKR = true, zhCN = true, zhTW = true } -- a nossa fonte não tem estas letras

--- Letras escritas em cima das barras dos frames: fonte, contorno e sombra são os de Frames > Letras.
function ns.FrameFont(text, size)
	local db, edge = ns.db, EDGES[ns.db.frameEdge] or EDGES.thin
	local plain = ASIA[GetLocale()] and STANDARD_TEXT_FONT or PLAIN
	local path = db.frameFont ~= 0 and db.frameFont or plain
	if not pcall(text.SetFont, text, path, size, edge) then text:SetFont(plain, size, edge) end -- a de outro addon pode ter saído
	local far = db.frameShadow and 1 or 0
	text:SetShadowOffset(far, -far)
	text:SetShadowColor(0, 0, 0, 1)
	return text
end

local shades = setmetatable({}, { __mode = "k" })

--- Véu escuro entre a barra e as letras. Só em barras do addon.
function ns.FrameShade(bar)
	local shade = shades[bar]
	if not shade then
		shade = bar:CreateTexture(nil, "ARTWORK", nil, 6)
		shade:SetAllPoints()
		shades[bar] = shade
	end
	shade:SetColorTexture(0, 0, 0, ns.db.frameShade / 100)
end

--- Caixa lisa com filete claro e discreto de 1 pixel; os números recuam a caixa dentro do componente.
local function Box(frame, x1, y1, x2, y2, r, g, b, alpha)
	local back = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
	back:SetPoint("TOPLEFT", x1, y1)
	back:SetPoint("BOTTOMRIGHT", x2, y2)
	local look = ns.modules.themes.Get()
	if look then
		ns.modules.themes.Fill(back, r or 0.11, g or 0.11, b or 0.12, alpha or 1)
	else
		back:SetColorTexture(r or 0.11, g or 0.11, b or 0.12, alpha or 1)
	end
	local parts = { back }
	for i, side in ipairs(BORDER) do
		local line = frame:CreateTexture(nil, "BORDER")
		line:SetPoint(side[1], back, side[1])
		line:SetPoint(side[2], back, side[2])
		if look then line:SetColorTexture(look.ink[1], look.ink[2], look.ink[3], 1) else line:SetColorTexture(1, 1, 1, 0.09) end
		local size = look and look.weight[i] or 1
		if i <= 2 then PixelUtil.SetHeight(line, size) else PixelUtil.SetWidth(line, size) end
		parts[i + 1] = line
	end
	return parts
end

--- Alfa em vez de apagar a textura: o modelo do jogo a repõe a cada clique.
local function Clear(part)
	if type(part) == "table" then part:SetAlpha(0) end
end

--- Realce do mouse: um degrau de cinza. A cor de destaque fica para o que está escolhido ou ligado.
local function Hover(frame, x1, y1, x2, y2)
	local glow = frame:CreateTexture(nil, "HIGHLIGHT")
	glow:SetPoint("TOPLEFT", x1, y1)
	glow:SetPoint("BOTTOMRIGHT", x2, y2)
	local look = ns.modules.themes.Get()
	if look then glow:SetColorTexture(unpack(look.hover)) else glow:SetColorTexture(1, 1, 1, 0.08) end
	return glow
end

local SKIN = {
	button = function(w)
		Clear(w.Left) Clear(w.Middle) Clear(w.Right) Clear(w:GetHighlightTexture())
		Box(w, 0, 0, 0, 0)
		Hover(w, 1, -1, -1, 1)
		w:SetNormalFontObject("GameFontHighlight")
	end,
	close = function(w)
		Clear(w:GetNormalTexture()) Clear(w:GetPushedTexture()) Clear(w:GetHighlightTexture()) Clear(w:GetDisabledTexture())
		Box(w, 3, -3, -3, 3)
		Hover(w, 4, -4, -4, 4)
		local x = w:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		x:SetPoint("CENTER")
		x:SetText("X")
	end,
	-- ligado verde, desligado vermelho
	check = function(w)
		Clear(w:GetNormalTexture()) Clear(w:GetPushedTexture()) Clear(w:GetHighlightTexture())
		Box(w, 5, -5, -5, 5, 0.45, 0.16, 0.14)
		w:SetCheckedTexture(WHITE)
		local mark = w:GetCheckedTexture()
		mark:ClearAllPoints()
		mark:SetPoint("TOPLEFT", 6, -6)
		mark:SetPoint("BOTTOMRIGHT", -6, 6)
		mark:SetVertexColor(0.36, 0.68, 0.34)
		Hover(w, 5, -5, -5, 5)
	end,
	inset = function(w)
		Clear(w.NineSlice) Clear(w.Bg)
		ns.modules.backdrop.Cover(Box(w, 0, 0, 0, 0, 0.06, 0.06, 0.065)[1])
	end,
	input = function(w)
		Clear(w.Left) Clear(w.Middle) Clear(w.Right)
		Box(w, -6, 1, 1, -1)
	end,
	dropdown = function(w)
		Clear(w.Background)
		Box(w, 0, 0, 0, 0)
		Hover(w, 1, -1, -1, 1)
	end,
	scroll = function(w)
		local bar = w.ScrollBar
		if type(bar) ~= "table" then return end
		Clear(bar.ScrollUpButton) Clear(bar.ScrollDownButton)
		if bar.ThumbTexture then
			bar.ThumbTexture:SetColorTexture(1, 1, 1, 0.3)
			bar.ThumbTexture:SetSize(6, 32)
		end
	end,
}

--- Tira a arte clássica de um componente do jogo e devolve o próprio componente.
function ns.Flat(widget, kind)
	SKIN[kind](widget)
	M.done[widget] = true
	return widget
end

-- a Windows.lua usa as mesmas peças e pula o que já foi alisado aqui
M.done = setmetatable({}, { __mode = "k" })
M.Box, M.Hover = Box, Hover

local function Fonts()
	local path = ns.db.styleFont
	for _, name in ipairs(M.FONT_OBJECTS) do
		local font = _G[name]
		if font and font.GetFont then
			if path ~= 0 then
				originals[name] = originals[name] or { font:GetFont() }
				font:SetFont(path, originals[name][2], originals[name][3])
			elseif originals[name] then
				font:SetFont(originals[name][1], originals[name][2], originals[name][3])
			end
		end
	end
end

local function Shade(texture)
	if not texture then return end
	if ns.db.styleDark > 0 then
		local shade = 1 - ns.db.styleDark / 100
		texture:SetDesaturated(true)
		texture:SetVertexColor(shade, shade, shade)
		darkened[texture] = true
	elseif darkened[texture] then
		texture:SetDesaturated(false)
		texture:SetVertexColor(1, 1, 1)
		darkened[texture] = nil
	end
end

--- Escurece as bordas das barras de ação e a arte do minimapa.
local function Art()
	-- com o visual moderno das barras não há borda para escurecer, e pintar a devolveria
	for _, prefix in ipairs(ns.Enabled("bars") and ns.db.barSkin and {} or BUTTONS) do
		for i = 1, 12 do
			local button = _G[prefix .. i]
			if button then Shade(button.NormalTexture or (button.GetNormalTexture and button:GetNormalTexture())) end
		end
	end
	Shade(MinimapCompassTexture)
end

--- Reaplica fonte e arte.
function M.Refresh()
	if not M.running then return end
	Fonts()
	Art()
end

--- Redesenha todas as barras: textura, cor e moldura são uma escolha só para o addon inteiro.
function M.Bars()
	ns.modules.backdrop.Refresh() -- o fundo das janelas pode acompanhar a textura das barras
	ns.modules.healframes.Layout()
	ns.modules.gameframes.Refresh()
	ns.modules.plates.Refresh()
	ns.modules.meter.Refresh()
	ns.modules.resource.Refresh()
end

--- Grava um estilo pronto e aplica.
function M.Preset(key)
	for _, preset in ipairs(M.PRESETS) do
		if preset[1] == key then
			for option, value in pairs(preset[3]) do ns.db[option] = value end
		end
	end
	M.Refresh()
	M.Bars()
end

-- Interface moderna (ideia do W2UI, desenho próprio): fundo escuro e liso com borda fina. Só mexe em textura e transparência; desligar volta ao do jogo depois de recarregar.
M.WINDOWS = { "CharacterFrame", "LFGParentFrame", "CollectionsJournal", "FriendsFrame", "PlayerSpellsFrame", "MerchantFrame" }
-- a tela do personagem do Forever tem duas metades: modelo e atributos. A dos atributos leva a cor de menu lateral
M.COLUMNS = { { "CharacterFrameRightPaneHost", true, 5, 0, 0, 0 } }
-- quadros da tela do personagem com arte solta, sem nome: some só o desenho, nunca o conteúdo
M.PANES = { "CharacterFrameLeftPaneHost", "CharacterFrameRightPaneHost", "PaperDollFrame.TopBackgroundStripHost" }
M.MICRO = { "CharacterMicroButton", "ProfessionMicroButton", "PlayerSpellsMicroButton", "AchievementMicroButton",
	"QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton", "CollectionsMicroButton",
	"EJMicroButton", "HelpMicroButton", "StoreMicroButton", "MainMenuMicroButton" }
local PARTS = { "NineSlice", "Bg", "TitleBg", "InsetBg", "TopTileStreaks", "PortraitContainer", "TopLeftCorner",
	"TopRightCorner", "BotLeftCorner", "BotRightCorner", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder", "InsetBorderTopLeft", "InsetBorderTopRight", "InsetBorderBottomLeft", "InsetBorderBottomRight",
	"InsetBorderTop", "InsetBorderBottom", "InsetBorderLeft", "InsetBorderRight" }
-- arte solta da tela do personagem, fora do modelo de janela
M.ART = {
	-- tela do personagem: fundo da raça e da classe, moldura dos atributos
	"CharacterModelFrameBackgroundTopLeft", "CharacterModelFrameBackgroundTopRight", "CharacterModelFrameBackgroundBotLeft",
	"CharacterModelFrameBackgroundBotRight", "CharacterStatsPaneScrollBox.ClassBackground", "CharacterStatsPaneScrollBox.Border",
	"CharacterStatsPanePetScrollBox.Border",
	"InspectModelFrameBackgroundTopLeft", "InspectModelFrameBackgroundTopRight", "InspectModelFrameBackgroundBotLeft",
	"InspectModelFrameBackgroundBotRight" }
M.SHADES = { "CharacterModelScene.BackgroundOverlay", "InspectModelFrameBackgroundOverlay" } -- véu preto atrás do modelo
local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs",
	"Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged" }
local CATEGORIES = { "ItemLevelCategory", "AttributesCategory", "EnhancementsCategory" }

local themed = setmetatable({}, { __mode = "k" })

local function Hide(part)
	if type(part) == "table" then part:SetAlpha(0) end
end

--- Acha "Janela.Parte.Textura" entre os globais.
local function Find(path)
	local object = _G
	for key in path:gmatch("[^.]+") do
		object = object[key]
		if not object then return end
	end
	return object
end

--- Apaga o fundo e a moldura de um recuo interno sem esconder o que está dentro dele.
local function Flatten(inset)
	if not inset then return end
	Hide(inset.Bg)
	Hide(inset.NineSlice)
end

--- Cor de fundo das janelas no tema em uso.
function M.Base()
	local look = ns.modules.themes.Get()
	if look then return look.base[1], look.base[2], look.base[3] end
	return 0.06, 0.06, 0.065
end

local microBack -- fundo do menu do jogo

--- Veste uma janela: apaga a arte do jogo e desenha o fundo liso com o filete em cima.
function M.Theme(frame, over)
	local t = themed[frame]
	if not t then
		t = { back = frame:CreateTexture(nil, "BACKGROUND", nil, -8), lines = {} }
		t.back:SetAllPoints()
		t.back.ignoreInLayout = true -- o menu do jogo calcula o tamanho pelas regiões
		for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
			{ "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
			local line = frame:CreateTexture(nil, "BORDER")
			line.ignoreInLayout = true
			line:SetPoint(side[1])
			line:SetPoint(side[2])
			if i <= 2 then line:SetHeight(1) else line:SetWidth(1) end
			t.lines[i] = line
		end
		t.over = over -- moldura acima do conteúdo: só o contorno
		themed[frame] = t
	end
	local r, g, b = M.Base()
	t.back:SetColorTexture(r, g, b, t.over and 0 or ns.db.modernAlpha / 100)
	for _, line in ipairs(t.lines) do line:SetColorTexture(0, 0, 0, 1) end
	if ns.modules.themes.Get() then ns.modules.themes.Window(frame, t, M.Accent()) end
	if not t.over and frame ~= microBack then ns.modules.backdrop.Add(frame, t.back) end
	for _, key in ipairs(PARTS) do Hide(frame[key]) end
	Flatten(frame.Inset)
end

--- Deixa os botões do menu do jogo em uma cor só. O fundo é um quadro à parte: qualquer textura nossa dentro do
--- MicroMenu contamina o Layout dele, e em combate o jogo bloqueia o MicroMenuContainer:SetSize().
local function Micro()
	for _, name in ipairs(M.MICRO) do
		local button = _G[name]
		if button then
			for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
				local texture = button[get] and button[get](button)
				if texture then
					texture:SetDesaturated(true)
					texture:SetVertexColor(0.82, 0.86, 0.95)
				end
			end
		end
	end
	if not MicroMenu then return end
	if not microBack then
		microBack = CreateFrame("Frame", nil, UIParent)
		microBack:SetAllPoints(MicroMenu)
		local function Follow()
			microBack:SetFrameStrata(MicroMenu:GetFrameStrata())
			microBack:SetFrameLevel(math.max(MicroMenu:GetFrameLevel() - 1, 0))
			microBack:SetShown(MicroMenu:IsVisible())
		end
		MicroMenu:HookScript("OnShow", Follow)
		MicroMenu:HookScript("OnHide", Follow)
		Follow()
	end
	M.Theme(microBack)
end

local titleLines = setmetatable({}, { __mode = "k" })
local Bare

--- Cada atributo no seu bloco, no lugar da faixa que o jogo põe linha sim, linha não.
local function Stripe(row)
	if not row then return end
	if row.Background then row.Background:SetColorTexture(0, 0, 0, 0) end
	ns.modules.lines.Add(row, nil, 0, 0, 0, 0)
end

--- Título de um grupo de atributos: sem a placa do jogo, na cor de destaque e com um filete embaixo.
local function Category(category)
	Hide(category.Background)
	ns.modules.backdrop.Title(category.Title)
	local line = titleLines[category]
	if not line then
		line = category:CreateTexture(nil, "ARTWORK")
		line:SetPoint("BOTTOMLEFT", 16, 6)
		line:SetPoint("BOTTOMRIGHT", -16, 6)
		line:SetHeight(1)
		titleLines[category] = line
	end
	local c = M.Accent()
	line:SetColorTexture(c.r, c.g, c.b, 0.6)
end

local bare = setmetatable({}, { __mode = "k" })

--- Apaga as texturas do próprio jogo num quadro e no divisor dentro dele. Roda antes de desenharmos ali, uma vez só.
function Bare(pane)
	if bare[pane] then return end
	bare[pane] = true
	for _, frame in ipairs({ pane, pane:GetChildren() }) do
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:GetObjectType() == "Texture" then Hide(region) end
		end
	end
end

local lists = setmetatable({}, { __mode = "k" })

--- Lista rolável de atributos do Forever, a do personagem e a do ajudante. O jogo reaproveita as linhas ao rolar.
local function StatList(pane)
	local box = pane and pane.ScrollBox
	if not (box and box.ForEachFrame) then return end
	local function Rows()
		if not box:GetView() then return end
		box:ForEachFrame(function(row)
			if row.Title then Category(row) else Stripe(row) end
		end)
	end
	if not lists[box] then
		lists[box] = true
		hooksecurefunc(box, "Update", Rows)
	end
	Rows()
end

--- Veste a própria tela de personagem do jogo: peças sem moldura, títulos na cor de destaque.
local function Character()
	for _, name in ipairs(SLOTS) do
		local button = _G["Character" .. name .. "Slot"]
		if button then
			for _, region in ipairs({ button:GetRegions() }) do
				if region:GetObjectType() == "Texture" and region:GetDrawLayer() == "BACKGROUND" then Hide(region) end
			end
		end
	end
	StatList(CharacterStatsPaneScrollBox)
	StatList(CharacterStatsPanePetScrollBox)
	local pane = CharacterStatsPane -- a versão sem rolagem
	if not pane then return end
	for _, key in ipairs(CATEGORIES) do
		if pane[key] then Category(pane[key]) end
	end
	Stripe(pane.ItemLevelFrame)
	if pane.statsFramePool then
		for row in pane.statsFramePool:EnumerateActive() do Stripe(row) end
	end
end

local dressed = setmetatable({}, { __mode = "k" })
local escBack

--- Menu do Esc: fundo e botões lisos no lugar da moldura e do vermelho. O clique continua sendo o do jogo.
local function EscMenu(menu)
	if not escBack then
		-- quadro próprio: o cálculo de tamanho do jogo leria as marcas do M.Theme e ficaria contaminado
		escBack = CreateFrame("Frame", nil, menu)
		escBack:SetAllPoints()
		escBack:SetFrameLevel(menu:GetFrameLevel())
		Hide(menu.Border)
		for _, key in ipairs({ "LeftBG", "CenterBG", "RightBG" }) do Hide(menu.Header[key]) end
	end
	M.Theme(escBack)
	local function Dress(button, r, g, b)
		if dressed[button] then return end -- o jogo reaproveita os botões a cada abertura
		dressed[button] = true
		Clear(button.Left) Clear(button.Center) Clear(button.Right) Clear(button:GetHighlightTexture())
		Box(button, 0, -2, 0, 2, r, g, b)
		Hover(button, 1, -3, -1, 3)
	end
	for button in menu.buttonPool:EnumerateActive() do Dress(button) end
	if MVSMPVPGameMenuButton then
		local c = M.Accent()
		Dress(MVSMPVPGameMenuButton, c.r * 0.35, c.g * 0.35, c.b * 0.35)
	end
end

--- Grupo de janelas desligado nas opções.
local function Off(name)
	return ns.modules.windows.Off(name)
end

--- Aplica a interface moderna ao que já existe; janelas carregadas depois entram pelo ADDON_LOADED.
function M.Modern()
	ns.modules.backdrop.Refresh() -- a textura de fundo acompanha a cor de destaque
	ns.modules.borders.Refresh() -- e a moldura também
	if not ns.Enabled("modern") then return end
	for frame in pairs(themed) do M.Theme(frame) end -- cor e fundo novos nas janelas já vestidas
	if ns.db.modernWindows then
		for _, name in ipairs(M.WINDOWS) do
			if _G[name] and not Off(name) then M.Theme(_G[name]) end
		end
		for _, path in ipairs(M.PANES) do
			local pane = not Off(path) and Find(path)
			if pane then Bare(pane) end
		end
		for _, entry in ipairs(M.COLUMNS) do
			if _G[entry[1]] and not Off(entry[1]) then ns.modules.lines.Column(_G[entry[1]], unpack(entry, 2)) end
		end
		for _, path in ipairs(M.ART) do
			if not Off(path) then Hide(Find(path)) end
		end
		for _, path in ipairs(M.SHADES) do
			-- cor, e não alfa: o jogo repõe o alfa a cada abertura
			local shade = not Off(path) and Find(path)
			if shade then shade:SetColorTexture(0, 0, 0, 0) end
		end
		if not Off("CharacterFrame") then Character() end
	end
	if ns.db.modernMicro then Micro() end
end

--- Aplica o que foi salvo; sem escolha nenhuma, não muda nada.
function M.Init()
	if ns.Enabled("modern") then
		local loader = CreateFrame("Frame")
		loader:RegisterEvent("PLAYER_ENTERING_WORLD")
		loader:RegisterEvent("ADDON_LOADED")
		loader:SetScript("OnEvent", M.Modern)
		M.Modern()
		if ns.db.modernMenu and GameMenuFrame then GameMenuFrame:HookScript("OnShow", EscMenu) end
		-- as linhas de atributo são recriadas a cada atualização do jogo
		if PaperDollFrame_UpdateStats then
			hooksecurefunc("PaperDollFrame_UpdateStats", function()
				if ns.db.modernWindows and not Off("CharacterFrame") then Character() end
			end)
		end
	end
	if not ns.Enabled("style") then return end
	M.running = true
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", M.Refresh)
	M.Refresh()
end
