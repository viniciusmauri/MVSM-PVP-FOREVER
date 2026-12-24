-- Janela do /mvsm: menu lateral por grupos (layout inspirado no EllesmereUI) e uma página por módulo.
-- Arena de pedra e latão: fundo tingido pela cor da classe, moldura de latão e o losango como marca.
local _, ns = ...

local M = {}
ns.modules.options = M

local WHITE = "Interface\\Buttons\\WHITE8X8"
local ON, OFF = { 0.36, 0.68, 0.34 }, { 0.74, 0.27, 0.22 } -- habilitado e desabilitado
local BRASS, PARCHMENT, FADED = { 0.74, 0.60, 0.34 }, { 0.93, 0.89, 0.80 }, { 0.64, 0.59, 0.50 }
local DIAMOND = "Interface\\AddOns\\MVSM-PVP-FOREVER\\Textures\\losango.tga"
local TITLE_FONT = "Fonts\\MORPHEUS.TTF" -- a fonte dos títulos de missão do próprio jogo
local NEUTRAL = { 0, 0, 0 }
local accent, title = { 1, 1, 1 }, { 1, 1, 1 } -- cor da classe, preenchida ao criar a janela
local TEXT_COLOR = { GameFontHighlight = PARCHMENT, GameFontDisable = FADED, GameFontDisableSmall = FADED,
	GameFontNormal = title, GameFontNormalSmall = title }
local panel
local dots = {}

--- Nada a fazer no login: a janela é montada quando abre pela primeira vez.
function M.Init() end

--- Retângulo de cor sólida.
local function Fill(parent, layer, r, g, b, a)
	local texture = parent:CreateTexture(nil, layer)
	texture:SetTexture(WHITE)
	texture:SetVertexColor(r, g, b, a or 1)
	return texture
end

--- Texto ancorado no canto superior esquerdo.
local function Text(parent, font, x, y, value)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint("TOPLEFT", x, y)
	text:SetJustifyH("LEFT")
	text:SetText(value)
	local color = TEXT_COLOR[font]
	if color then text:SetTextColor(color[1], color[2], color[3]) end
	return text
end

--- Losango, a marca do addon: estado dos módulos, seções e divisórias.
local function Diamond(parent, size, color)
	local mark = parent:CreateTexture(nil, "ARTWORK")
	mark:SetTexture(DIAMOND)
	mark:SetSize(size, size)
	if color then mark:SetVertexColor(color[1], color[2], color[3], 1) end
	return mark
end

--- Contorno de 1 pixel.
local function Edge(parent, r, g, b, a)
	for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
		{ "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local line = Fill(parent, "BORDER", r, g, b, a)
		line:SetPoint(side[1])
		line:SetPoint(side[2])
		if side[1]:sub(1, 3) == side[2]:sub(1, 3) then line:SetHeight(1) else line:SetWidth(1) end
	end
end

--- Botão plano com destaque ao passar o mouse.
local function Button(parent, label, width, onClick)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(width, 24)
	button.bg = Fill(button, "BACKGROUND", 0.06 + BRASS[1] * 0.14, 0.06 + BRASS[2] * 0.14, 0.06 + BRASS[3] * 0.14, 0.9)
	button.bg:SetAllPoints()
	Edge(button, BRASS[1], BRASS[2], BRASS[3], 0.55)
	local hover = Fill(button, "HIGHLIGHT", BRASS[1], BRASS[2], BRASS[3], 0.18)
	hover:SetAllPoints()
	button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	button.text:SetPoint("CENTER")
	button.text:SetText(label)
	button.text:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
	button:SetScript("OnClick", onClick)
	return button
end

--- Pinta o losango da aba do módulo: verde ligado, vermelho desligado.
local function PaintDot(key)
	if not dots[key] then return end
	local color = ns.Enabled(key) and ON or OFF
	dots[key]:SetVertexColor(color[1], color[2], color[3], 1)
end

--- Chave liga/desliga de uma opção, com descrição e ação opcionais.
local function Toggle(parent, key, x, y, label, description, onChange)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(260, 34)
	button:SetPoint("TOPLEFT", x, y)
	local track = Fill(button, "BACKGROUND", 0.3, 0.3, 0.33)
	track:SetSize(34, 16)
	track:SetPoint("LEFT", 0, 0)
	local knob = Fill(button, "ARTWORK", 1, 1, 1)
	knob:SetSize(12, 12)
	local off = ns.Blocked(key)
	local hint = off and ns.T("desligado: %s ativo"):format(off) or description
	Text(button, "GameFontHighlight", 44, hint and -3 or -11, label)
	if hint then
		local small = Text(button, "GameFontDisableSmall", 44, -19, hint)
		if off then small:SetTextColor(1, 0.6, 0.2) end
	end
	local function Paint()
		local on = ns.db[key]
		local color = (on and not off) and ON or OFF
		track:SetVertexColor(color[1], color[2], color[3], 1)
		knob:ClearAllPoints()
		knob:SetPoint("LEFT", track, "LEFT", on and 20 or 2, 0)
		PaintDot(key)
	end
	button:SetScript("OnClick", function()
		ns.db[key] = not ns.db[key]
		Paint()
		if onChange then onChange() end
	end)
	Paint()
end

--- Linha "rótulo  -  valor  +", presa aos limites.
local function Stepper(parent, x, y, label, key, step, low, high, onChange)
	Text(parent, "GameFontHighlight", x, y - 6, label)
	local value = Text(parent, "GameFontNormal", x + 176, y - 6, ns.db[key])
	local function Change(direction)
		ns.db[key] = math.min(high, math.max(low, ns.db[key] + direction * step))
		value:SetText(ns.db[key])
		if onChange then onChange() end
	end
	Button(parent, "-", 24, function() Change(-1) end):SetPoint("TOPLEFT", x + 142, y)
	Button(parent, "+", 24, function() Change(1) end):SetPoint("TOPLEFT", x + 226, y)
end

--- Dropdown do próprio jogo. choices é uma lista de { valor, texto }.
local function Dropdown(parent, x, y, width, choices, get, set)
	local dropdown = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
	dropdown:SetPoint("TOPLEFT", x, y)
	dropdown:SetWidth(width)
	dropdown:SetupMenu(function(_, root)
		if #choices > 12 and root.SetScrollMode then root:SetScrollMode(360) end
		for _, choice in ipairs(choices) do
			root:CreateRadio(choice[2], function() return get() == choice[1] end, function() set(choice[1]) end, choice[1])
		end
	end)
	return dropdown
end

--- Dropdown ligado direto a uma opção salva.
local function Choice(parent, x, y, width, choices, key, onChange)
	return Dropdown(parent, x, y, width, choices, function() return ns.db[key] end, function(value)
		ns.db[key] = value
		if onChange then onChange() end
	end)
end

--- Lista de texturas para dropdown; extra é a opção "do jogo".
local function Textures(extra)
	return ns.modules.media.Textures(extra)
end

--- Título de seção, com o losango na frente.
local function Section(parent, x, y, label)
	Diamond(parent, 9, BRASS):SetPoint("TOPLEFT", x, y - 1)
	Text(parent, "GameFontNormalSmall", x + 14, y, label):SetTextColor(BRASS[1], BRASS[2], BRASS[3])
end

--- Texto explicativo com quebra de linha.
local function Note(parent, x, y, label)
	Text(parent, "GameFontDisable", x, y, label):SetWidth(500)
end

--- Cabeçalho de uma aba de módulo: liga/desliga e botão de teste.
local function Module(page, key, label, description, testLabel, test)
	Toggle(page, key, 0, 0, label, description)
	if test then Button(page, testLabel or ns.T("Testar"), 150, test):SetPoint("TOPRIGHT", 0, -4) end
end

--- Aba geral: idioma.
local function BuildGeneral(page)
	local T = ns.T
	Section(page, 0, 0, T("Idioma"))
	Note(page, 0, -130, T("Para mover os elementos, use Editar UI, no topo da janela. Também por /mvsm unlock."))
	Choice(page, 0, -18, 200, { { "pt", "Português" }, { "en", "English" } }, "lang", function() C_UI.Reload() end)
	Note(page, 0, -60, T("Cada módulo tem a sua aba, com liga/desliga, ajustes e teste. O losango mostra o que está ligado."))
	Note(page, 0, -92, T("Depois de ligar ou desligar um módulo, use Aplicar (recarregar)."))
	Button(page, T("Escolher módulos"), 150, function() ns.modules.install.Open() end):SetPoint("TOPLEFT", 280, -22)
	Toggle(page, "addonlist", 0, -160, T("Lista de addons organizada"), T("Ligados em cima, sem categorias"))
end

--- Aba dos conjuntos de transmog.
local function BuildWardrobe(page)
	local T = ns.T
	Module(page, "wardrobe", T("Conjuntos de transmog"), T("Botão em Coleções e no transmog"), T("Abrir conjuntos"),
		function() ns.modules.wardrobe.Open() end)
	Note(page, 0, -60, T("Lista os conjuntos do jogo por classe, com filtro de PvP, busca, favoritos e lista de coleta."))
end

--- Aba do DR da arena.
local function BuildDR(page)
	local T = ns.T
	local dr = ns.modules.dr
	Module(page, "dr", T("DR da arena"), T("Diminishing returns nas placas"), T("Testar"), dr.Test)
	Section(page, 0, -46, T("Onde mostrar"))
	Toggle(page, "drPlates", 0, -64, T("Nas placas inimigas"), nil, dr.Render)
	Toggle(page, "drTrinket", 270, -64, T("Trinket na placa"), nil, dr.Render)
	Toggle(page, "drTarget", 0, -104, T("Barra do alvo"), nil, dr.Render)
	Toggle(page, "drFocus", 270, -104, T("Barra do foco"), nil, dr.Render)
	Toggle(page, "drSelf", 0, -144, T("Meus DRs"), T("O controle aplicado em você"), dr.Render)
	Section(page, 0, -196, T("Ajustes"))
	local function Row(y, label, key, choices)
		Text(page, "GameFontHighlight", 0, y - 6, label)
		Choice(page, 170, y, 200, choices, key, dr.Render)
	end
	Row(-214, T("Tamanho"), "drSize", { { 20, T("Pequeno") }, { 26, T("Médio") }, { 34, T("Grande") }, { 44, T("Muito grande") } })
	Row(-246, T("Espaço"), "drGap", { { 2, T("Junto") }, { 4, T("Padrão") }, { 10, T("Afastado") } })
	Row(-278, T("Posição na placa"), "drAnchor", { { "top", T("Acima") }, { "bottom", T("Abaixo") }, { "left", T("Esquerda") }, { "right", T("Direita") } })
	Row(-310, T("Direção"), "drVertical", { { false, T("Em linha") }, { true, T("Em coluna") } })
	Toggle(page, "drTimer", 0, -346, T("Número da contagem"), nil, dr.Render)
	Toggle(page, "drStage", 270, -346, T("Marcar ½ e imune"), nil, dr.Render)
	Note(page, 0, -392, T("Os dados vêm dos frames de arena do jogo: deixe-os ligados. As barras de alvo, foco e Meus DRs se movem em Editar UI."))
end

--- Aba dos avisos por voz.
local function BuildVoice(page)
	local T = ns.T
	local voice = ns.modules.voice
	Module(page, "voice", T("Avisos por voz"), T("Fala os buffs dos inimigos"))
	Section(page, 0, -50, T("Ajustes"))
	Toggle(page, "voiceOffensive", 0, -68, T("Ofensivos inimigos"), nil, voice.Refresh)
	Toggle(page, "voiceDefensive", 0, -108, T("Defensivos inimigos"), nil, voice.Refresh)
	Text(page, "GameFontHighlight", 0, -160, T("Idioma da voz"))
	Choice(page, 142, -154, 180, { { "pt", "Português" }, { "en", "English" } }, "voiceLang", function()
		voice.Refresh()
		voice.Sample()
	end)
	Section(page, 0, -200, T("Teste"))
	Button(page, T("Testar ofensivo"), 150, function() voice.Sample("Avatar") end):SetPoint("TOPLEFT", 0, -218)
	Button(page, T("Testar defensivo"), 150, function() voice.Sample("Ice Block") end):SetPoint("TOPLEFT", 160, -218)
end

--- Aba do aviso de healer fora de alcance.
local function BuildHealer(page)
	local T = ns.T
	local healer = ns.modules.healer
	Module(page, "healer", T("Healer fora de alcance"), T("Texto no meio da tela"), nil, function() healer.Test() end)
	Section(page, 0, -50, T("MENSAGEM (vazio = padrão; Enter para salvar)"))
	local box = CreateFrame("EditBox", nil, page)
	box:SetSize(400, 24)
	box:SetPoint("TOPLEFT", 0, -68)
	box:SetFontObject("GameFontHighlight")
	box:SetAutoFocus(false)
	box:SetMaxLetters(60)
	box:SetTextInsets(6, 6, 0, 0)
	Fill(box, "BACKGROUND", 0, 0, 0, 0.45):SetAllPoints()
	box:SetText(ns.db.healerText)
	local function Save()
		ns.db.healerText = strtrim(box:GetText() or "")
		healer.Style()
	end
	box:SetScript("OnTextChanged", Save)
	box:SetScript("OnEnterPressed", function() Save() box:ClearFocus() healer.Test() end)
	box:SetScript("OnEscapePressed", function() box:ClearFocus() end)
	Section(page, 0, -106, T("Aparência"))
	local function Preview() healer.Style() healer.Test() end
	Stepper(page, 0, -124, T("Tamanho da letra"), "healerSize", 4, 12, 72, Preview)
	Stepper(page, 0, -156, T("Altura na tela"), "healerY", 20, -400, 500, Preview)
	local colors = {}
	for i, name in ipairs({ T("Vermelho"), T("Laranja"), T("Amarelo"), T("Verde"), T("Branco") }) do
		colors[i] = { i, name }
	end
	Text(page, "GameFontHighlight", 0, -198, T("Cor da letra"))
	Choice(page, 142, -192, 160, colors, "healerColor", Preview)
end

--- Aba dos frames de arena. Tudo vale na hora, fora de combate.

--- Botão que abre o seletor de cores do jogo para uma opção.
local function ColorButton(page, x, y, label, key, onChange)
	local button, swatch
	local function Set(r, g, b)
		ns.db[key] = { r, g, b }
		swatch:SetVertexColor(r, g, b, 1)
		onChange()
	end
	button = Button(page, label, 200, function()
		local old = ns.db[key]
		ColorPickerFrame:SetupColorPickerAndShow({
			r = old[1], g = old[2], b = old[3], hasOpacity = false,
			swatchFunc = function() Set(ColorPickerFrame:GetColorRGB()) end,
			cancelFunc = function() Set(old[1], old[2], old[3]) end,
		})
	end)
	button:SetPoint("TOPLEFT", x, y)
	swatch = Fill(button, "ARTWORK", ns.db[key][1], ns.db[key][2], ns.db[key][3])
	swatch:SetSize(18, 18)
	swatch:SetPoint("RIGHT", -4, 0)
end

--- Aba dos frames de arena: tamanho, o que mostrar e o texto das barras.
local function BuildFrames(page)
	local T = ns.T
	local frames = ns.modules.frames
	Module(page, "frames", T("Frames de arena"), T("Vida, spec, cast e trinket"), T("Testar / mover"), function() frames.Test() end)
	if SlashCmdList.BattleGroundEnemies then
		Button(page, T("ABRIR BGE"), 130, function() SlashCmdList.BattleGroundEnemies("") end):SetPoint("TOPRIGHT", -156, -4)
	end
	Section(page, 0, -50, T("Tamanho"))
	Text(page, "GameFontHighlight", 0, -74, T("Escala"))
	local scale = Text(page, "GameFontNormal", 176, -74, "")
	local function Scale(direction)
		frames.Resize(direction * 0.1)
		scale:SetText(("%d%%"):format(ns.db.scale * 100 + 0.5))
	end
	Scale(0)
	Button(page, "-", 24, function() Scale(-1) end):SetPoint("TOPLEFT", 142, -68)
	Button(page, "+", 24, function() Scale(1) end):SetPoint("TOPLEFT", 226, -68)
	Stepper(page, 0, -100, T("Largura"), "frameWidth", 10, 140, 340, frames.Layout)
	Stepper(page, 0, -132, T("Altura"), "frameHeight", 2, 30, 70, frames.Layout)
	Stepper(page, 0, -164, T("Espaço entre frames"), "frameGap", 2, 0, 60, frames.Layout)

	Section(page, 300, -50, T("Mostrar"))
	Toggle(page, "showIcon", 300, -68, T("Ícone da spec"), nil, frames.Layout)
	Toggle(page, "showTrinket", 300, -104, T("Trinket"), nil, frames.Layout)
	Toggle(page, "showCast", 300, -140, T("Barra de cast"), nil, frames.Layout)

	Section(page, 0, -196, T("Barras"))
	ColorButton(page, 0, -214, T("Cor do cast"), "castColor", frames.Layout)
	Stepper(page, 0, -250, T("Tamanho da letra"), "fontSize", 1, 8, 24, frames.Layout)
	Stepper(page, 0, -282, T("Fundo (%)"), "backOpacity", 5, 0, 100, frames.Layout)

	Section(page, 300, -176, T("Textos na barra"))
	local CONTENTS = { none = T("Nada"), name = T("Nome"), spec = T("Spec"), percent = T("Vida em %"),
		health = T("Vida"), full = T("Vida / máxima"), number = T("Número (1, 2, 3)") }
	local choices = {}
	for i, content in ipairs(frames.CONTENTS) do choices[i] = { content, CONTENTS[content] } end
	local PLACES = { T("Em cima"), T("Embaixo"), T("Direita"), T("Centro") }
	for i, slot in ipairs(frames.SLOTS) do
		local y = -194 - (i - 1) * 32
		Text(page, "GameFontHighlight", 300, y - 6, PLACES[i])
		Choice(page, 384, y, 150, choices, slot[1], frames.Layout)
	end
	Note(page, 0, -340, T("Textura e cor da vida ficam na aba Identidade visual, e valem para todas as barras."))
end

--- Aba das barras de habilidade.
local function BuildBars(page)
	local T = ns.T
	local bars = ns.modules.bars
	-- verde visível, vermelho invisível
	local MODES = { { "show", "|cff40d060" .. T("Visível") .. "|r" }, { "mouse", T("Só no mouse") },
		{ "hidden", "|cffff5050" .. T("Invisível") .. "|r" } }
	Module(page, "bars", T("Barras de habilidade"), T("Visibilidade e textos"), nil, function() bars.Test() end)
	Section(page, 0, -50, T("Barras"))
	for i, entry in ipairs(bars.LIST) do
		local key = entry[1]
		local y = -68 - (i - 1) * 27
		Text(page, "GameFontHighlight", 0, y - 6, T(entry[3]))
		Dropdown(page, 90, y, 140, MODES, function() return ns.db.barModes[key] or "show" end,
			function(mode) ns.db.barModes[key] = mode end)
	end

	Section(page, 260, -50, T("Ajustes"))
	Text(page, "GameFontHighlight", 260, -74, T("Opacidade"))
	local opacity = Text(page, "GameFontNormal", 436, -74, "")
	local function Opacity(direction)
		ns.db.barAlpha = math.min(1, math.max(0.2, ns.db.barAlpha + direction * 0.1))
		opacity:SetText(("%d%%"):format(ns.db.barAlpha * 100 + 0.5))
	end
	Opacity(0)
	Button(page, "-", 24, function() Opacity(-1) end):SetPoint("TOPLEFT", 402, -68)
	Button(page, "+", 24, function() Opacity(1) end):SetPoint("TOPLEFT", 486, -68)
	Toggle(page, "barCombat", 260, -102, T("Mostrar em combate"), T("Vale para \"Só no mouse\""))
	Toggle(page, "hideHotkeys", 260, -142, T("Esconder teclas"), nil, bars.UpdateTexts)
	Toggle(page, "hideNames", 260, -182, T("Esconder nomes de macro"), nil, bars.UpdateTexts)
	local note = Text(page, "GameFontDisable", 260, -228, T("Posição, tamanho e linhas das barras: Esc > Modo de Edição."))
	note:SetWidth(260)
end

--- Aba das nameplates: ajustes do jogo à esquerda, aparência e amostra à direita.
local function BuildPlates(page)
	local T = ns.T
	local plates = ns.modules.plates
	local sample
	-- amostra: a mesma função que desenha as placas de verdade
	local function Preview()
		sample.bar:SetStatusBarTexture(WHITE)
		sample.bar:SetStatusBarColor(0.8, 0.2, 0.2)
		plates.Style(sample, "target", 1)
		sample.text:SetText(({ percent = "62%", health = "410K", none = "" })[ns.db.plateText])
		plates.Refresh()
	end
	Module(page, "plates", T("Nameplates"), T("Texto, número e alvo"), T("Atualizar amostra"), function() Preview() end)

	Section(page, 0, -44, T("AJUSTES DO JOGO (valem na hora)"))
	local y = -60
	for _, entry in ipairs(plates.TOGGLES) do
		local name, label = entry[1], T(entry[2])
		if C_CVar.GetCVar(name) ~= nil then
			local button
			local function Paint()
				local on = C_CVar.GetCVar(name) == "1"
				button.text:SetText(label)
				local color = on and ON or OFF
				button.bg:SetVertexColor(color[1], color[2], color[3], 0.8)
			end
			button = Button(page, "", 230, function()
				plates.SetCVar(name, C_CVar.GetCVar(name) == "1" and 0 or 1)
				Paint()
			end)
			button:SetPoint("TOPLEFT", 0, y)
			Paint()
			y = y - 26
		end
	end
	for _, entry in ipairs(plates.SCALES) do
		local name = entry[1]
		if C_CVar.GetCVar(name) ~= nil then
			Text(page, "GameFontHighlight", 0, y - 6, T(entry[2]))
			local value = Text(page, "GameFontNormal", 146, y - 6, C_CVar.GetCVar(name))
			local function Change(direction)
				local new = (tonumber(C_CVar.GetCVar(name)) or 1) + direction * 0.1
				plates.SetCVar(name, ("%.1f"):format(math.min(2, math.max(0.5, new))))
				value:SetText(C_CVar.GetCVar(name))
			end
			Button(page, "-", 24, function() Change(-1) end):SetPoint("TOPLEFT", 112, y)
			Button(page, "+", 24, function() Change(1) end):SetPoint("TOPLEFT", 196, y)
			y = y - 26
		end
	end
	Button(page, T("Restaurar ajustes do jogo"), 230, function()
		if InCombatLockdown() then
			ns.Print(ns.T("saia do combate para restaurar."))
			return
		end
		plates.Restore()
		C_UI.Reload()
	end):SetPoint("TOPLEFT", 0, y - 4)

	Section(page, 260, -44, T("Aparência"))
	Text(page, "GameFontHighlight", 260, -94, T("Texto"))
	Choice(page, 350, -88, 170, { { "percent", T("Vida em %") }, { "health", T("Vida") }, { "none", T("Nada") } },
		"plateText", Preview)
	Stepper(page, 260, -116, T("Tamanho da letra"), "plateFontSize", 1, 7, 20, Preview)
	Toggle(page, "plateArenaNumber", 260, -214, T("Número de arena"), T("Só se o jogo mostrar o nome"), Preview)
	Toggle(page, "plateTargetMark", 260, -252, T("Marcar o alvo"), nil, Preview)
	Toggle(page, "plateFocusMark", 260, -288, T("Marcar o foco"), nil, Preview)

	Text(page, "GameFontDisableSmall", 260, -326, T("Textura e cor: aba Identidade visual."))
	local bar = CreateFrame("StatusBar", nil, page)
	bar:SetSize(150, 16)
	bar:SetPoint("TOPLEFT", 300, -348)
	bar:SetStatusBarTexture(WHITE)
	bar:SetMinMaxValues(0, 100)
	bar:SetValue(62)
	sample = plates.Decorate(bar)
	page.Refresh = Preview
end

--- Aba dos waypoints: comando, seta e locais salvos.
local function BuildWay(page)
	local T = ns.T
	local way = ns.modules.way
	Module(page, "way", T("Waypoints"), T("/way, seta e locais salvos"), T("Testar seta"), function() way.Test() end)
	if WaypointUIAPI_OpenSettingsUI then
		Button(page, T("Abrir Waypoint UI"), 130, function() WaypointUIAPI_OpenSettingsUI() end):SetPoint("TOPRIGHT", -156, -4)
	end
	Toggle(page, "wayArrow", 0, -40, T("Seta com distância"))
	Toggle(page, "wayCoords", 270, -40, T("Minhas coordenadas na tela"))
	Section(page, 0, -84, T("NOVO LOCAL: x y nome (Enter)"))
	local box = CreateFrame("EditBox", nil, page)
	box:SetSize(300, 24)
	box:SetPoint("TOPLEFT", 0, -100)
	box:SetFontObject("GameFontHighlight")
	box:SetAutoFocus(false)
	box:SetTextInsets(6, 6, 0, 0)
	Fill(box, "BACKGROUND", 0, 0, 0, 0.45):SetAllPoints()
	Button(page, T("Marcar onde estou"), 200, function() way.Here() page.Refresh() end):SetPoint("TOPLEFT", 310, -100)
	Button(page, T("Limpar marcador"), 200, function() way.Clear() end):SetPoint("TOPLEFT", 310, -128)
	Section(page, 0, -140, T("Locais salvos"))
	local rows = {}
	for i = 1, 8 do
		local y = -158 - (i - 1) * 27
		local go = Button(page, "", 420, function() way.Go(i) end)
		go:SetPoint("TOPLEFT", 0, y)
		local remove = Button(page, "X", 28, function() way.Remove(i) page.Refresh() end)
		remove:SetPoint("TOPLEFT", 428, y)
		rows[i] = { go = go, remove = remove }
	end
	page.Refresh = function()
		for i, row in ipairs(rows) do
			local point = ns.db.waypoints[i]
			row.go:SetShown(point ~= nil)
			row.remove:SetShown(point ~= nil)
			if point then
				row.go.text:SetText(("%s  (%.1f, %.1f)"):format(point.name, point.x * 100, point.y * 100))
			end
		end
	end
	box:SetScript("OnEnterPressed", function()
		way.Command(box:GetText() or "")
		box:SetText("")
		box:ClearFocus()
		page.Refresh()
	end)
	box:SetScript("OnEscapePressed", function() box:ClearFocus() end)
end

--- Aba do aviso de cooldown pronto.
local function BuildPulse(page)
	local T = ns.T
	local pulse = ns.modules.pulse
	local function Preview() pulse.Test() end
	Module(page, "pulse", T("Aviso de cooldown pronto"), T("O ícone pisca quando a habilidade volta"), nil, Preview)
	Section(page, 0, -50, T("Aparência"))
	Stepper(page, 0, -68, T("Tamanho do ícone"), "pulseSize", 8, 24, 160, Preview)
	Stepper(page, 0, -100, T("Duração (décimos de s)"), "pulseTime", 1, 3, 30, Preview)
	Stepper(page, 0, -132, T("Opacidade (%)"), "pulseOpacity", 10, 20, 100, Preview)
	Stepper(page, 0, -164, T("Posição horizontal"), "pulseX", 20, -800, 800, Preview)
	Stepper(page, 0, -196, T("Posição vertical"), "pulseY", 20, -400, 500, Preview)
	Toggle(page, "pulseName", 0, -230, T("Nome da habilidade"), nil, Preview)
	Section(page, 0, -278, T("IGNORAR (nomes ou IDs, separados por vírgula)"))
	local box = CreateFrame("EditBox", nil, page)
	box:SetSize(500, 24)
	box:SetPoint("TOPLEFT", 0, -296)
	box:SetFontObject("GameFontHighlight")
	box:SetAutoFocus(false)
	box:SetTextInsets(6, 6, 0, 0)
	Fill(box, "BACKGROUND", 0, 0, 0, 0.45):SetAllPoints()
	box:SetText(ns.db.pulseIgnore)
	box:SetScript("OnTextChanged", function() ns.db.pulseIgnore = box:GetText() or "" end)
	box:SetScript("OnEnterPressed", function() box:ClearFocus() end)
	box:SetScript("OnEscapePressed", function() box:ClearFocus() end)
end

--- Lista rolável.
local function Scroll(page, x, y, width, height)
	local scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", x, y)
	scroll:SetSize(width, height)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(width, 1)
	scroll:SetScrollChild(content)
	return content
end

--- Caixa de texto de uma linha.
local function Input(page, x, y, width, onEnter)
	local box = CreateFrame("EditBox", nil, page)
	box:SetSize(width, 24)
	box:SetPoint("TOPLEFT", x, y)
	box:SetFontObject("GameFontHighlight")
	box:SetAutoFocus(false)
	box:SetMaxLetters(250)
	box:SetTextInsets(6, 6, 0, 0)
	Fill(box, "BACKGROUND", 0, 0, 0, 0.45):SetAllPoints()
	box:SetScript("OnEnterPressed", function() onEnter(box) end)
	box:SetScript("OnEscapePressed", function() box:ClearFocus() end)
	return box
end

--- Aba das mensagens: conversas à esquerda, histórico e resposta à direita.
local function BuildChat(page)
	local T = ns.T
	local chat = ns.modules.chat
	Module(page, "chat", T("Mensagens"), T("Guarda os sussurros por conversa"), nil, function() chat.Test() end)
	local rows = {}
	local head = Text(page, "GameFontNormal", 170, -46, "")
	local content = Scroll(page, 170, -66, 336, 290)
	local history = Text(content, "GameFontHighlight", 0, 0, "")
	history:SetWidth(330)
	history:SetSpacing(3)

	local function Refresh()
		local names = chat.Names()
		chat.selected = ns.db.chats[chat.selected or ""] and chat.selected or names[1]
		for i, row in ipairs(rows) do
			local name = names[i]
			row.name = name
			row:SetShown(name ~= nil)
			if name then
				local unread = ns.db.chats[name].unread
				row.text:SetText((name:match("^[^-#]+") or name) .. (unread > 0 and " (" .. unread .. ")" or ""))
				row.bg:SetVertexColor(accent[1], accent[2], accent[3], name == chat.selected and 0.5 or 0.1)
			end
		end
		local current = chat.selected and ns.db.chats[chat.selected]
		head:SetText(chat.selected or T("Nenhuma conversa ainda."))
		local lines = {}
		if current then
			current.unread = 0
			for _, line in ipairs(current.lines) do
				lines[#lines + 1] = ("|cff888888%s|r %s%s|r"):format(date("%d/%m %H:%M", line.time),
					line.out and "|cff7fd4ff> " or "|cffff9ee8", line.text)
			end
		end
		history:SetText(table.concat(lines, "\n"))
		content:SetHeight(history:GetStringHeight() + 10)
	end
	for i = 1, 11 do
		local row
		row = Button(page, "", 160, function()
			chat.selected = row.name
			Refresh()
		end)
		row:SetPoint("TOPLEFT", 0, -46 - (i - 1) * 27)
		rows[i] = row
	end
	Input(page, 170, -362, 364, function(box)
		if chat.selected then chat.Send(chat.selected, strtrim(box:GetText() or "")) end
		box:SetText("")
	end)
	Button(page, T("Apagar conversa"), 160, function()
		if chat.selected then ns.db.chats[chat.selected] = nil end
		Refresh()
	end):SetPoint("TOPLEFT", 374, -394)
	Text(page, "GameFontDisableSmall", 170, -400, T("Enter envia a resposta."))
	chat.onChange = function() if page:IsShown() then Refresh() end end
	page.Refresh = Refresh
end

--- Aba dos amigos por grupo.
local function BuildFriends(page)
	local T = ns.T
	local friends = ns.modules.friends
	Toggle(page, "friends", 0, 0, T("Grupos de amigos"), T("Mesmos grupos do FriendGroups"), friends.Refresh)
	Button(page, T("Abrir amigos"), 150, function() ToggleFriendsFrame(1) end):SetPoint("TOPRIGHT", 0, -4)
	Note(page, 0, -52, T("A lista agrupada fica na janela de amigos do jogo. Clique num amigo para sussurrar, convidar ou editar os grupos."))
	Note(page, 0, -92, T("Ligar pela primeira vez pede Aplicar (recarregar)."))
end

--- Aba dos debuffs grandes.
local function BuildDebuffs(page)
	local T = ns.T
	local debuffs = ns.modules.debuffs
	local function Preview() debuffs.Test() end
	Module(page, "debuffs", T("Debuffs grandes"), T("CC em ícone grande"), nil, Preview)
	Section(page, 0, -50, T("Onde mostrar"))
	Toggle(page, "debuffSelf", 0, -68, T("Em você"), nil, Preview)
	Toggle(page, "debuffParty", 0, -108, T("No grupo (party1 e party2)"), nil, Preview)
	Toggle(page, "debuffArena", 0, -148, T("CC nos frames de arena"))
	Toggle(page, "debuffDefensive", 0, -188, T("Defensivo grande do inimigo"))
	Section(page, 0, -236, T("Aparência"))
	Stepper(page, 0, -254, T("Tamanho do ícone"), "debuffSize", 8, 32, 128, Preview)
	Stepper(page, 0, -286, T("Posição vertical"), "debuffY", 20, -400, 500, Preview)
	Note(page, 0, -326, T("Mudanças valem depois de Aplicar (recarregar). O teste mostra onde os ícones ficam."))
end

--- Aba das bolsas e do inventário dos personagens.
local function BuildBags(page)
	local T = ns.T
	local bags = ns.modules.bags
	Module(page, "bags", T("Bolsas e inventário"), T("Itens e ouro de todos os personagens"), T("Abrir bolsas"),
		function() ns.modules.bagwindow.Open() end)
	Toggle(page, "bagTooltip", 0, -40, T("Contagem dos alts no tooltip"))
	Toggle(page, "bagWindow", 290, -44, T("Abrir a bolsa mostra a janela única"))
	Section(page, 0, -84, T("BUSCAR ITEM (vazio mostra o ouro)"))
	local content = Scroll(page, 0, -134, 508, 240)
	local result = Text(content, "GameFontHighlight", 0, 0, "")
	result:SetWidth(500)
	result:SetSpacing(4)
	local box = Input(page, 0, -102, 534, function(self) self:ClearFocus() end)
	page.Refresh = function()
		result:SetText(bags.Search(box:GetText() or ""))
		content:SetHeight(result:GetStringHeight() + 10)
	end
	box:SetScript("OnTextChanged", function() page.Refresh() end)
	Note(page, 0, -386, T("O banco entra na busca depois que cada personagem o abrir uma vez."))
end

--- Aba do painel de atributos: o que aparece nas peças e quais atributos entram.
local function BuildCharacter(page)
	local T = ns.T
	local character = ns.modules.character
	local Refresh = character.Refresh
	Module(page, "character", T("Atributos do personagem"), T("Nível, durabilidade e painel na tela do jogo"), T("Abrir personagem"),
		function() character.Test() end)
	Toggle(page, "slotLevel", 0, -40, T("Nível nas peças"), nil, Refresh)
	Toggle(page, "slotDurability", 270, -40, T("Durabilidade (%) nas peças"), nil, Refresh)
	Toggle(page, "slotBar", 0, -70, T("Barra de durabilidade"), nil, Refresh)
	Toggle(page, "slotRepair", 270, -70, T("Custo de reparo nas peças"), nil, Refresh)
	Toggle(page, "statRating", 0, -100, T("Mostrar o índice (rating)"), nil, Refresh)
	Toggle(page, "statRelevant", 270, -100, T("Só o que importa para a spec"), nil, Refresh)
	Toggle(page, "statClassColor", 0, -130, T("Títulos na cor da classe"), nil, Refresh)
	Stepper(page, 270, -136, T("Casas decimais"), "statDecimals", 1, 0, 2, Refresh)
	Section(page, 0, -172, T("ATRIBUTOS (clique para mostrar ou esconder)"))
	local i = 0
	for _, stat in ipairs(character.STATS) do
		if not stat.group then
			local key, name = stat[1], T(stat[2])
			local button
			local function Label()
				return (ns.db.statHidden[key] and "|cffff5050" or "|cff40d060") .. name .. "|r"
			end
			button = Button(page, Label(), 176, function()
				ns.db.statHidden[key] = not ns.db.statHidden[key] or nil
				button.text:SetText(Label())
				Refresh()
			end)
			button:SetHeight(20)
			button:SetPoint("TOPLEFT", (i % 3) * 179, -190 - math.floor(i / 3) * 21)
			i = i + 1
		end
	end
end

--- Aba dos retratos do jogo.
local function BuildGameFrames(page)
	local T = ns.T
	local game = ns.modules.gameframes
	local Refresh = game.Refresh
	Module(page, "gameframes", T("Retratos do jogo"), T("Jogador, alvo e foco"))
	local function Label(x, y, value) Text(page, "GameFontHighlight", x, y - 6, value) end
	Section(page, 0, -46, T("Aparência"))
	Label(0, -64, T("Retrato"))
	Choice(page, 100, -64, 150, { { "game", T("do jogo") }, { "class", T("Ícone da classe") } }, "gfPortrait", Refresh)
	Stepper(page, 270, -64, T("Escala jogador (%)"), "gfScalePlayer", 5, 50, 200, game.Scale)
	Stepper(page, 270, -94, T("Escala alvo (%)"), "gfScaleTarget", 5, 50, 200, game.Scale)
	Stepper(page, 270, -124, T("Escala foco (%)"), "gfScaleFocus", 5, 50, 200, game.Scale)
	Toggle(page, "gfCastTimer", 0, -98, T("Tempo nas barras de cast"))
	Section(page, 0, -200, T("Esconder"))
	for i, entry in ipairs(game.HIDE) do
		Toggle(page, entry[1], (i - 1) % 2 * 270, -218 - math.floor((i - 1) / 2) * 34, T(entry[2]), nil, Refresh)
	end
	Note(page, 0, -394, T("Cor, textura e moldura: aba Identidade visual."))
end

--- Aba da barra de informações.
local function BuildInfoBar(page)
	local T = ns.T
	local infobar = ns.modules.infobar
	Module(page, "infobar", T("Barra de informações"), T("Topo ou rodapé da tela"))
	Text(page, "GameFontHighlight", 0, -52, T("Posição"))
	Choice(page, 100, -46, 160, { { false, T("Topo") }, { true, T("Rodapé") } }, "infoBottom", infobar.Refresh)
	Text(page, "GameFontHighlight", 0, -86, T("Alinhamento"))
	Choice(page, 100, -80, 160, { { false, T("Esquerda") }, { true, T("Centro") } }, "infoCenter", infobar.Refresh)
	Section(page, 0, -124, T("ITENS (clique para mostrar ou esconder)"))
	for i, item in ipairs(infobar.ITEMS) do
		local key, name = item[1], T(item[2])
		local button
		local function Label()
			return (ns.db.infoHidden[key] and "|cffff5050" or "|cff40d060") .. name .. "|r"
		end
		button = Button(page, Label(), 260, function()
			ns.db.infoHidden[key] = not ns.db.infoHidden[key] or nil
			button.text:SetText(Label())
			infobar.Refresh()
		end)
		button:SetPoint("TOPLEFT", (i - 1) % 2 * 270, -142 - math.floor((i - 1) / 2) * 28)
	end
	Note(page, 0, -296, T("O ouro dos outros personagens aparece ao passar o mouse, depois que cada um logar uma vez."))
	Note(page, 0, -334, T("Para ver outras moedas, marque Mostrar na mochila na janela de moedas do jogo."))
end

--- Aba do coletor de erros.
local function BuildBugs(page)
	local T = ns.T
	local bugs = ns.modules.bugs
	Module(page, "bugs", T("Erros de addons"), T("Coletor e janela de erros"), T("Abrir erros"), function() bugs.Open() end)
	Toggle(page, "bugSound", 0, -44, T("Som em erro novo"))
	Toggle(page, "bugChat", 0, -84, T("Aviso no chat"))
	Toggle(page, "bugPopup", 0, -124, T("Abrir a janela sozinha"), T("Fora de combate"))
	Note(page, 0, -172, T("O ícone de inseto no minimapa fica verde sem erros e vermelho com a contagem quando há. Também por /mvsm bugs."))
end

--- Aba da identidade visual de toda a interface.
local function BuildStyle(page)
	local T = ns.T
	local style = ns.modules.style
	Module(page, "style", T("Identidade visual"), T("Vale para a interface toda"))
	local function Label(y, value) Text(page, "GameFontHighlight", 0, y - 6, value) end
	Section(page, 0, -46, T("ESTILOS PRONTOS (aplica em tudo)"))
	for i, preset in ipairs(style.PRESETS) do
		Button(page, T(preset[2]), 170, function() style.Preset(preset[1]) end):SetPoint("TOPLEFT", (i - 1) * 180, -64)
	end
	Section(page, 0, -102, T("Ajustar cada coisa"))
	local fonts = ns.modules.media.Fonts()
	Label(-120, T("Fonte"))
	Choice(page, 150, -120, 200, fonts, "styleFont", style.Refresh)
	Label(-152, T("Textura das barras"))
	Choice(page, 150, -152, 200, Textures(T("do jogo")), "styleTexture", style.Bars)
	Label(-184, T("Molduras e barras"))
	Choice(page, 150, -184, 200, { { 0, T("do jogo") }, { 35, T("Escura") }, { 60, T("Muito escura") }, { 85, T("Quase preta") } },
		"styleDark", function()
			style.Refresh()
			ns.modules.gameframes.Refresh()
		end)
	Note(page, 0, -222, T("A cor de destaque fica em Interface moderna, no topo da janela."))
	Section(page, 0, -288, T("COR DA VIDA (arena, retratos e nameplates)"))
	Choice(page, 0, -306, 220, { { "game", T("do jogo") }, { "class", T("Classe (NPC vermelho)") }, { "custom", T("Cor própria") } },
		"lifeColor", style.Bars)
	ColorButton(page, 240, -306, T("Escolher a cor própria"), "healthColor", style.Bars)
	Note(page, 0, -346, T("A volta à fonte, textura ou cor do jogo pede Aplicar (recarregar)."))
	Note(page, 0, -384, T("Nomes e escala ficam na aba de cada item; posições, em Editar UI."))
end

--- Página da interface moderna, aberta pelo botão no topo da janela.
local function BuildModern(page)
	local T = ns.T
	local style = ns.modules.style
	Module(page, "modern", T("Interface moderna"), T("Visual escuro e liso, com a cor de destaque"))
	Toggle(page, "modernWindows", 0, -52, T("Janelas do jogo"), T("Personagem, Grupo e PvP, Coleções, Amigos, Talentos e Comércio"), style.Modern)
	Toggle(page, "modernMicro", 0, -96, T("Menu do jogo"), T("Ícones em uma cor só, sobre fundo escuro"), style.Modern)
	Text(page, "GameFontHighlight", 0, -150, T("Fundo"))
	Choice(page, 150, -144, 200, { { 80, T("Transparente") }, { 94, T("Padrão") }, { 100, T("Sólido") } }, "modernAlpha", style.Modern)
	Text(page, "GameFontHighlight", 0, -182, T("Cor de destaque"))
	Choice(page, 150, -176, 200, { { "class", T("Cor da classe") }, { "custom", T("Cor própria") } }, "styleAccent", style.Modern)
	ColorButton(page, 0, -212, T("Escolher a cor própria"), "styleColor", style.Modern)
	Toggle(page, "itemGlow", 0, -248, T("Brilho pela raridade"), T("Nas peças do personagem e na janela de bolsas"), function()
		ns.modules.character.Refresh()
		ns.modules.bagwindow.Refresh()
	end)
	Note(page, 0, -252, T("Para ligar ou desligar o visual, use Aplicar (recarregar) depois."))
end

--- Aba do texto de combate.
local function BuildCombatText(page)
	local T = ns.T
	local combat = ns.modules.combattext
	Module(page, "combattext", T("Texto de combate"), T("Fonte e números de dano e cura"))
	Text(page, "GameFontHighlight", 0, -52, T("Fonte"))
	local sample = Text(page, "GameFontNormalLarge", 400, -50, "")
	local function Sample()
		local path = ns.db.ctFont
		if path == 0 then path = "Fonts\\FRIZQT__.TTF" end
		pcall(sample.SetFont, sample, path, 22, "OUTLINE") -- fonte de outro addon pode ter saído
		sample:SetText("1234 " .. T("Crítico!"))
	end
	Sample()
	Choice(page, 170, -46, 220, ns.modules.media.Fonts(), "ctFont", function()
		combat.Apply()
		Sample()
	end)
	local y = -80
	for _, entry in ipairs(combat.NUMBERS) do
		local name, label, values = entry[1], T(entry[2]), entry[3]
		if combat.CVar(name) then
			local choices = {}
			for i, value in ipairs(values) do choices[i] = { value, value } end
			Text(page, "GameFontHighlight", 0, y - 6, label)
			Dropdown(page, 170, y, 120, choices, function() return combat.Get(name) end, function(value) combat.Set(name, value) end)
			y = y - 30
		end
	end
	Section(page, 0, y - 8, T("O QUE APARECE (clique para ligar ou desligar)"))
	y = y - 26
	local shown = 0
	for _, entry in ipairs(combat.TOGGLES) do
		local name, label = entry[1], T(entry[2])
		if combat.CVar(name) then
			local button
			local function Label()
				return (combat.Get(name) == "1" and "|cff40d060" or "|cffff5050") .. label .. "|r"
			end
			button = Button(page, Label(), 260, function()
				combat.Set(name, combat.Get(name) == "1" and "0" or "1")
				button.text:SetText(Label())
			end)
			button:SetPoint("TOPLEFT", shown % 2 * 270, y - math.floor(shown / 2) * 25)
			shown = shown + 1
		end
	end
	Note(page, 0, y - math.ceil(shown / 2) * 25 - 8, T("Para a fonte nova valer nos números, saia até a seleção de personagem e entre de novo."))
end

-- tela do jogo que abre junto com a aba
local SCREENS = {
	friends = function()
		local open = (FriendsListFrame and FriendsListFrame:IsVisible()) or (SocialUIFrame and SocialUIFrame:IsShown())
		if not open then ToggleFriendsFrame(1) end
	end,
	bags = function()
		-- direto na janela única: pedir ao jogo não faz nada se ele já acha as bolsas abertas
		if ns.modules.bagwindow.hooked then ns.modules.bagwindow.Open() else OpenAllBags() end
	end,
	wardrobe = function() ns.modules.wardrobe.Open() end,
	character = function() ns.modules.character.Open() end,
}

--- Aba do Tab.
local function BuildTab(page)
	local T = ns.T
	local tab = ns.modules.tab
	Module(page, "tab", T("Tab só em jogadores"), T("Em arena, BG e combate PvP"), nil, function() tab.Test() end)
	Section(page, 0, -50, T("Ajustes"))
	Toggle(page, "tabAlways", 0, -68, T("Só jogadores em todo lugar"), T("Também fora de PvP"), tab.Refresh)
	Note(page, 0, -112, T("O teste mostra no chat o que a tecla mira agora."))
end

--- Aba do minimapa e da bolsa de botões.
local function BuildMinimap(page)
	local T = ns.T
	local minimap = ns.modules.minimap
	Module(page, "minimap", T("Ícone no minimapa"), nil, T("Testar bolsa"), function() minimap.ToggleBag() end)
	Section(page, 0, -50, T("Botões dos addons"))
	Toggle(page, "bag", 0, -68, T("Juntar botões (como o MBB)"), T("Botão direito no ícone"))
	Stepper(page, 0, -112, T("Botões por linha"), "bagRow", 1, 2, 12)
	Button(page, T("Voltar o ícone ao lugar"), 200, function() minimap.Reset() end):SetPoint("TOPLEFT", 0, -148)
end

--- Aba do combat log.
local function BuildLog(page)
	local T = ns.T
	Module(page, "log", T("Combat log"), T("Liga sozinho na arena"), T("Ver estado"), function() ns.LogStatus() end)
	Note(page, 0, -50, T("Grava o arquivo da partida em Logs. O teste mostra no chat se está gravando agora."))
end

--- Aba de estatísticas.
local function BuildStats(page)
	local scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(500, 1)
	scroll:SetScrollChild(content)
	local text = Text(content, "GameFontHighlight", 0, 0, "")
	text:SetWidth(500)
	text:SetSpacing(4)
	page.Refresh = function()
		text:SetText(ns.modules.stats.Report())
		content:SetHeight(text:GetStringHeight() + 10)
	end
end

--- Linha do menu lateral: nome à esquerda, destaque em degradê na aba aberta.
local function Tab(parent, label, y, onClick)
	local tab = CreateFrame("Button", nil, parent)
	tab:SetSize(194, 22)
	tab:SetPoint("TOPLEFT", 3, y)
	Fill(tab, "HIGHLIGHT", 1, 1, 1, 0.07):SetAllPoints()
	tab.glow = Fill(tab, "BACKGROUND", 1, 1, 1)
	tab.glow:SetAllPoints()
	tab.glow:SetVertexColor(accent[1], accent[2], accent[3], 0.16)
	tab.line = Fill(tab, "ARTWORK", accent[1], accent[2], accent[3])
	tab.line:SetPoint("TOPLEFT")
	tab.line:SetPoint("BOTTOMLEFT")
	tab.line:SetWidth(3)
	tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	tab.text:SetPoint("LEFT", 24, 0)
	tab.text:SetText(label)
	tab.text:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
	tab:SetScript("OnClick", onClick)
	return tab
end

--- Troca o latão e o dourado pela cor de destaque (tabelas alteradas no lugar: todos já apontam para elas).
local function Palette()
	local c = ns.modules.style.Accent()
	BRASS[1], BRASS[2], BRASS[3] = c.r * 0.85, c.g * 0.85, c.b * 0.85
	title[1], title[2], title[3] = ns.modules.style.Light()
end

--- Moldura comum das janelas do addon: fundo e borda na cor da classe.
function ns.Skin(frame)
	Palette()
	if ns.Enabled("modern") then return ns.modules.style.Theme(frame) end
	local c = ns.modules.style.Accent()
	local back = Fill(frame, "BACKGROUND", 0.065 + c.r * 0.05, 0.055 + c.g * 0.05, 0.045 + c.b * 0.05, 0.98)
	back:SetPoint("TOPLEFT", 3, -3)
	back:SetPoint("BOTTOMRIGHT", -3, 3)
	local edge = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	edge:SetAllPoints()
	edge:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16 })
	edge:SetBackdropBorderColor(BRASS[1], BRASS[2], BRASS[3], 1)
end

--- Cria a janela: menu lateral com logo e grupos, cabeçalho com o nome da página e rodapé.
local function Build()
	local T = ns.T
	local _, class = UnitClass("player")
	local c = ns.modules.style.Accent()
	accent = { c.r, c.g, c.b }

	panel = CreateFrame("Frame", "MVSMPVPPanel", UIParent)
	panel:SetSize(772, 718)
	panel:SetPoint("CENTER")
	panel:SetFrameStrata("HIGH")
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:SetMovable(true)
	panel:RegisterForDrag("LeftButton")
	panel:SetScript("OnDragStart", panel.StartMoving)
	panel:SetScript("OnDragStop", panel.StopMovingOrSizing)

	ns.Skin(panel)
	local side = panel:CreateTexture(nil, "BORDER")
	side:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
	side:SetHorizTile(true)
	side:SetVertTile(true)
	side:SetVertexColor(0.22 + c.r * 0.35, 0.22 + c.g * 0.35, 0.22 + c.b * 0.35, 1)
	side:SetPoint("TOPLEFT", 4, -4)
	side:SetPoint("BOTTOMLEFT", 4, 4)
	side:SetWidth(196)
	-- divisórias de latão com um losango no meio
	for _, line in ipairs({ { "TOPLEFT", -80 }, { "BOTTOMLEFT", 48 } }) do
		local rule = Fill(panel, "ARTWORK", BRASS[1], BRASS[2], BRASS[3], 0.35)
		rule:SetPoint(line[1], 220, line[2])
		rule:SetSize(532, 1)
		Diamond(panel, 11, BRASS):SetPoint("CENTER", rule, "CENTER")
	end

	local logo = panel:CreateTexture(nil, "OVERLAY")
	logo:SetTexture("Interface\\AddOns\\MVSM-PVP-FOREVER\\Logo.tga")
	logo:SetSize(56, 56)
	logo:SetPoint("TOPLEFT", 10, -6)
	local name = Text(panel, "GameFontNormal", 72, -20, "MVSM-PVP-FOREVER")
	name:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
	Text(panel, "GameFontDisableSmall", 72, -40, "v" .. (C_AddOns.GetAddOnMetadata("MVSM-PVP-FOREVER", "Version") or "?"))

	local group = Text(panel, "GameFontNormalSmall", 220, -20, "")
	group:SetTextColor(BRASS[1], BRASS[2], BRASS[3])
	local heading = Text(panel, "GameFontNormalHuge", 220, -40, "")
	heading:SetFont(TITLE_FONT, 28, "")
	heading:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])

	Button(panel, "X", 26, function() panel:Hide() end):SetPoint("TOPRIGHT", -10, -10)
	Button(panel, T("Editar UI"), 100, function()
		if InCombatLockdown() then return end
		panel:Hide()
		ns.modules.unlock.Open()
	end):SetPoint("TOPRIGHT", -42, -10)
	Button(panel, T("Aplicar (recarregar)"), 170, function() C_UI.Reload() end):SetPoint("BOTTOMLEFT", 220, 12)
	Button(panel, T("Fechar"), 120, function() panel:Hide() end):SetPoint("BOTTOMRIGHT", -18, 12)

	local tabs, pages, names, groups = {}, {}, {}, {}
	local function Show(index)
		for i = 1, #pages do
			pages[i]:SetShown(i == index)
			if tabs[i] then -- a página da interface moderna não tem item na lista
				tabs[i].line:SetShown(i == index)
				tabs[i].glow:SetShown(i == index)
			end
		end
		heading:SetText(names[index])
		group:SetText(groups[index])
		if pages[index].Refresh then pages[index].Refresh() end
	end

	-- grupo e as suas abas: nome, construtor, chave do módulo (para o losango de estado)
	local y = -66
	for _, section in ipairs({
		{ T("Geral"), { { T("Geral"), BuildGeneral }, { T("Identidade visual"), BuildStyle, "style" }, { T("Minimapa"), BuildMinimap, "minimap" }, { T("Combat log"), BuildLog, "log" }, { T("Erros"), BuildBugs, "bugs" } } },
		{ T("Arena"), { { T("Voz"), BuildVoice, "voice" }, { T("Healer"), BuildHealer, "healer" }, { T("Frames"), BuildFrames, "frames" }, { T("Retratos do jogo"), BuildGameFrames, "gameframes" },
			{ T("Debuffs"), BuildDebuffs, "debuffs" }, { T("DR da arena"), BuildDR, "dr" }, { T("Tab"), BuildTab, "tab" },
			{ T("Estatísticas"), BuildStats } } },
		{ T("Interface"), { { T("Barras de ação"), BuildBars, "bars" }, { T("Nameplates"), BuildPlates, "plates" },
			{ T("Cooldowns"), BuildPulse, "pulse" }, { T("Texto de combate"), BuildCombatText, "combattext" }, { T("Waypoints"), BuildWay, "way" }, { T("Personagem"), BuildCharacter, "character" }, { T("Barra de info"), BuildInfoBar, "infobar" } } },
		{ T("Social e itens"), { { T("Mensagens"), BuildChat, "chat" }, { T("Amigos"), BuildFriends, "friends" },
			{ T("Bolsas"), BuildBags, "bags" }, { T("Conjuntos"), BuildWardrobe, "wardrobe" } } },
	}) do
		Text(panel, "GameFontNormalSmall", 14, y - 8, section[1]):SetTextColor(BRASS[1], BRASS[2], BRASS[3])
		y = y - 24
		for _, tab in ipairs(section[2]) do
			local i = #tabs + 1
			tabs[i] = Tab(panel, tab[1], y, function()
				Show(i)
				-- só no clique da lista; em combate o jogo não deixa abrir essas telas
				if SCREENS[tab[3]] and not InCombatLockdown() then SCREENS[tab[3]]() end
			end)
			names[i], groups[i] = tab[1], section[1]
			y = y - 22
			if tab[3] then
				dots[tab[3]] = Diamond(tabs[i], 10)
				dots[tab[3]]:SetPoint("RIGHT", -12, 0)
				PaintDot(tab[3])
			end
			pages[i] = CreateFrame("Frame", nil, panel)
			pages[i]:SetPoint("TOPLEFT", 220, -96)
			pages[i]:SetPoint("BOTTOMRIGHT", -18, 56)
			pages[i].key = tab[3]
			tab[2](pages[i])
		end
	end
	local modern = #pages + 1
	pages[modern] = CreateFrame("Frame", nil, panel)
	pages[modern]:SetPoint("TOPLEFT", 220, -96)
	pages[modern]:SetPoint("BOTTOMRIGHT", -18, 56)
	pages[modern].key = "modern"
	names[modern], groups[modern] = T("Interface moderna"), T("Geral")
	BuildModern(pages[modern])
	Button(panel, T("Interface moderna"), 140, function() Show(modern) end):SetPoint("TOPRIGHT", -148, -10)
	panel.ShowFirst = function() Show(1) end
	panel.ShowKey = function(key)
		for i = 1, #pages do
			if pages[i].key == key then Show(i) end
		end
	end
	table.insert(UISpecialFrames, "MVSMPVPPanel") -- fecha com Esc
	panel:Hide()
end

--- Abre a janela direto numa aba de módulo.
function M.Open(key)
	if not panel then Build() end
	panel.ShowKey(key)
	panel:Show()
end

--- Abre ou fecha a janela.
function M.Toggle()
	if not panel then
		Build()
		panel.ShowFirst()
	end
	panel:SetShown(not panel:IsShown())
end
