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
	"ChatFontNormal", "GameTooltipHeaderText", "GameTooltipText", "GameTooltipTextSmall", "SystemFont_Shadow_Med1" }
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

--- Botão do jogo (vermelho) pintado com a cor da classe.
function ns.ClassButton(button)
	local c = M.Accent()
	for _, key in ipairs({ "Left", "Middle", "Right" }) do
		local part = button[key]
		if type(part) == "table" and part.SetDesaturated then
			part:SetDesaturated(true)
			part:SetVertexColor(c.r * 0.75, c.g * 0.75, c.b * 0.75)
		end
	end
	return button
end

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
	for _, prefix in ipairs(BUTTONS) do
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
	ns.modules.frames.Layout()
	ns.modules.gameframes.Refresh()
	ns.modules.plates.Refresh()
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

-- Interface moderna (ideia do W2UI, desenho próprio): fundo escuro e liso com filete na cor de
-- destaque. Só mexe em textura e transparência; desligar volta ao do jogo depois de recarregar.
M.WINDOWS = { "CharacterFrame", "PVEFrame", "CollectionsJournal", "FriendsFrame", "PlayerSpellsFrame", "MerchantFrame" }
M.INSETS = { "CharacterFrameInset", "CharacterFrameInsetRight", "PVEFrameLeftInset", "HonorFrame", "ConquestFrame",
	"PVPQueueFrame.HonorInset" }
M.MICRO = { "CharacterMicroButton", "ProfessionMicroButton", "PlayerSpellsMicroButton", "AchievementMicroButton",
	"QuestLogMicroButton", "HousingMicroButton", "GuildMicroButton", "LFDMicroButton", "CollectionsMicroButton",
	"EJMicroButton", "HelpMicroButton", "StoreMicroButton", "MainMenuMicroButton" }
local PARTS = { "NineSlice", "Bg", "TitleBg", "InsetBg", "TopTileStreaks", "PortraitContainer", "TopLeftCorner",
	"TopRightCorner", "BotLeftCorner", "BotRightCorner", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder", "InsetBorderTopLeft", "InsetBorderTopRight", "InsetBorderBottomLeft", "InsetBorderBottomRight",
	"InsetBorderTop", "InsetBorderBottom", "InsetBorderLeft", "InsetBorderRight" }
-- arte própria das telas de Grupo e PvP, fora do modelo de janela
M.ART = { "PVEFrameBlueBg", "PVEFrameTLCorner", "PVEFrameTRCorner", "PVEFrameBRCorner", "PVEFrameBLCorner", "PVEFrameLLVert",
	"PVEFrameRLVert", "PVEFrameBottomLine", "PVEFrameTopLine", "PVEFrameTopFiligree", "PVEFrameBottomFiligree",
	"HonorFrame.BonusFrame.WorldBattlesTexture", "ConquestFrame.RatedBGTexture", "PVPQueueFrame.HonorInset.Background",
	-- tela do personagem: cantos e bordas em volta do modelo, fundo da raça e da classe
	"PaperDollInnerBorderTopLeft", "PaperDollInnerBorderTopRight", "PaperDollInnerBorderBottomLeft",
	"PaperDollInnerBorderBottomRight", "PaperDollInnerBorderLeft", "PaperDollInnerBorderRight", "PaperDollInnerBorderTop",
	"PaperDollInnerBorderBottom", "PaperDollInnerBorderBottom2", "CharacterModelFrameBackgroundTopLeft",
	"CharacterModelFrameBackgroundTopRight", "CharacterModelFrameBackgroundBotLeft",
	"CharacterModelFrameBackgroundBotRight", "CharacterStatsPane.ClassBackground" }
local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs",
	"Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand" }
local CATEGORIES = { "ItemLevelCategory", "AttributesCategory", "EnhancementsCategory" }

local themed = setmetatable({}, { __mode = "k" })

local function Hide(part)
	if part then part:SetAlpha(0) end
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

--- Veste uma janela: apaga a arte do jogo e desenha o fundo liso com o filete em cima.
function M.Theme(frame)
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
			if i <= 2 then line:SetHeight(i == 1 and 2 or 1) else line:SetWidth(1) end
			t.lines[i] = line
		end
		themed[frame] = t
	end
	local c = M.Accent()
	t.back:SetColorTexture(0.04, 0.047, 0.065, ns.db.modernAlpha / 100)
	for i, line in ipairs(t.lines) do line:SetColorTexture(c.r, c.g, c.b, i == 1 and 1 or 0.35) end
	for _, key in ipairs(PARTS) do Hide(frame[key]) end
	Flatten(frame.Inset)
end

--- Deixa os botões do menu do jogo em uma cor só.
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
	if MicroMenu then M.Theme(MicroMenu) end
end

local titleLines = setmetatable({}, { __mode = "k" })

--- Faixa clara no lugar da arte de uma linha de atributo (o jogo já alterna quais linhas a mostram).
local function Stripe(row)
	if not (row and row.Background) then return end
	row.Background:SetColorTexture(1, 1, 1, 0.2)
	row.Background:SetSize(187, 15)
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
	local pane = CharacterStatsPane
	if not pane then return end
	local c = M.Accent()
	for _, key in ipairs(CATEGORIES) do
		local category = pane[key]
		if category then
			Hide(category.Background)
			category.Title:SetTextColor(c.r, c.g, c.b)
			local line = titleLines[category]
			if not line then
				line = category:CreateTexture(nil, "ARTWORK")
				line:SetPoint("BOTTOMLEFT", 16, 6)
				line:SetPoint("BOTTOMRIGHT", -16, 6)
				line:SetHeight(1)
				titleLines[category] = line
			end
			line:SetColorTexture(c.r, c.g, c.b, 0.6)
		end
	end
	Stripe(pane.ItemLevelFrame)
	if pane.statsFramePool then
		for row in pane.statsFramePool:EnumerateActive() do Stripe(row) end
	end
end

--- Aplica a interface moderna ao que já existe; janelas carregadas depois entram pelo ADDON_LOADED.
function M.Modern()
	if not ns.Enabled("modern") then return end
	for frame in pairs(themed) do M.Theme(frame) end -- cor e fundo novos nas janelas já vestidas
	if ns.db.modernWindows then
		for _, name in ipairs(M.WINDOWS) do
			if _G[name] then M.Theme(_G[name]) end
		end
		for _, name in ipairs(M.INSETS) do
			local frame = Find(name)
			if frame then
				Flatten(frame)
				Flatten(frame.Inset)
			end
		end
		for _, path in ipairs(M.ART) do Hide(Find(path)) end
		Character()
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
		-- as linhas de atributo são recriadas a cada atualização do jogo
		if PaperDollFrame_UpdateStats then
			hooksecurefunc("PaperDollFrame_UpdateStats", function()
				if ns.db.modernWindows then Character() end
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
