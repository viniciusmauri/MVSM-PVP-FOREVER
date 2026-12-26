-- Janela do /mvsm: menu lateral por grupos (layout inspirado no EllesmereUI) e uma página por módulo.
-- Visual plano: cinza neutro, borda preta de 1 pixel e a cor da classe só nos destaques.
local _, ns = ...

local M = {}
ns.modules.options = M

local WHITE = "Interface\\Buttons\\WHITE8X8"
local ON, OFF = { 0.36, 0.68, 0.34 }, { 0.74, 0.27, 0.22 } -- habilitado e desabilitado
local BRASS, PARCHMENT, FADED = { 1, 1, 1 }, { 0.90, 0.90, 0.91 }, { 0.58, 0.58, 0.61 }
local NEUTRAL = { 0, 0, 0 }
local CHIP, LINE = { 0.17, 0.17, 0.19 }, { 0.38, 0.38, 0.42 } -- fundo e contorno do que se clica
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
	ns.Font(text)
	local color = TEXT_COLOR[font]
	if color then text:SetTextColor(color[1], color[2], color[3]) end
	return text
end

--- Quadradinho de estado do módulo.
local function Mark(parent, size)
	local mark = parent:CreateTexture(nil, "ARTWORK")
	mark:SetTexture(WHITE)
	mark:SetSize(size, size)
	return mark
end

--- Contorno de 1 pixel; na camada HIGHLIGHT ele só aparece com o mouse em cima.
local function Edge(parent, layer, r, g, b)
	local lines = {}
	for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
		{ "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local line = Fill(parent, layer, r, g, b)
		line:SetPoint(side[1])
		line:SetPoint(side[2])
		if side[1]:sub(1, 3) == side[2]:sub(1, 3) then line:SetHeight(1) else line:SetWidth(1) end
		lines[i] = line
	end
	return lines
end

--- Fundo e contorno do que se clica: visíveis parados, na cor de destaque com o mouse em cima.
local function Chip(button)
	button.bg = Fill(button, "BACKGROUND", 0.17, 0.17, 0.19)
	button.bg:SetAllPoints()
	button.edge = Edge(button, "BORDER", 0.38, 0.38, 0.42)
	local look = ns.modules.themes.Get()
	if look then
		ns.modules.themes.Chip(button.bg)
		for i, line in ipairs(button.edge) do
			line:SetVertexColor(look.ink[1], look.ink[2], look.ink[3], 1)
			if i <= 2 then line:SetHeight(look.weight[i]) else line:SetWidth(look.weight[i]) end
		end
	end
	Fill(button, "HIGHLIGHT", 1, 1, 1, 0.1):SetAllPoints()
	Edge(button, "HIGHLIGHT", BRASS[1], BRASS[2], BRASS[3])
end

--- Marca a aba ou escolha aberta: fundo tingido, contorno e faixa na cor de destaque (ou em color), texto aceso.
local function Choose(tab, on, color)
	color = color or accent
	local r, g, b = color[1], color[2], color[3]
	local look = ns.modules.themes.Get()
	local chip, edge = look and look.chip or CHIP, look and look.ink or LINE
	if on then
		tab.bg:SetVertexColor(0.1 + r * 0.25, 0.1 + g * 0.25, 0.1 + b * 0.25, 1)
	else
		tab.bg:SetVertexColor(chip[1], chip[2], chip[3], 1)
	end
	for _, line in ipairs(tab.edge) do
		if on then line:SetVertexColor(r, g, b, 1) else line:SetVertexColor(edge[1], edge[2], edge[3], 1) end
	end
	if tab.line then tab.line:SetShown(on) end
	tab.text:SetAlpha(on and 1 or 0.8)
end

--- Botão plano com destaque ao passar o mouse.
local function Button(parent, label, width, onClick)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(width, 24)
	Chip(button)
	button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	button.text:SetPoint("CENTER")
	button.text:SetText(label)
	ns.Font(button.text)
	button.text:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
	button:SetScript("OnClick", onClick)
	return button
end

--- Chave de ligar: trilho com contorno, pino que corre de lado e ON/OFF escrito, para não depender só da cor.
local function Switch(parent, width, height)
	local box = CreateFrame("Frame", nil, parent)
	box:SetSize(width, height)
	local bg = Fill(box, "BACKGROUND", 1, 1, 1)
	bg:SetAllPoints()
	local shade = Fill(box, "BORDER", 0, 0, 0, 0.22) -- metade de baixo mais escura, para dar volume
	shade:SetPoint("BOTTOMLEFT")
	shade:SetPoint("BOTTOMRIGHT")
	shade:SetHeight(height / 2)
	box.edge = Edge(box, "ARTWORK", 1, 1, 1)
	local pin = Fill(box, "ARTWORK", 1, 1, 1)
	pin:SetSize(height - 6, height - 6)
	local foot = Fill(box, "OVERLAY", 0, 0, 0, 0.3)
	foot:SetPoint("BOTTOMLEFT", pin)
	foot:SetPoint("BOTTOMRIGHT", pin)
	foot:SetHeight(2)
	local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	ns.Font(text, math.floor(height * 0.55 + 0.5))
	function box.Paint(on, blocked)
		local color = blocked and { 0.45, 0.45, 0.48 } or on and ON or OFF
		local r, g, b = color[1], color[2], color[3]
		bg:SetVertexColor(r * (on and 0.75 or 0.35), g * (on and 0.75 or 0.35), b * (on and 0.75 or 0.35), 1)
		for _, line in ipairs(box.edge) do line:SetVertexColor(r * 1.15, g * 1.15, b * 1.15, 1) end
		local light = on and not blocked and 1 or 0.68
		pin:SetVertexColor(light, light, light, 1)
		pin:ClearAllPoints()
		pin:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
		text:ClearAllPoints()
		text:SetPoint(on and "LEFT" or "RIGHT", on and 5 or -4, 0)
		text:SetText(on and "ON" or "OFF")
		text:SetTextColor(1, 1, 1, light)
	end
	return box
end

--- Linha de ligar: botão com o nome à esquerda e a chave à direita. get diz o estado; flip troca.
local function Switcher(parent, label, width, get, flip)
	local button, switch
	button = Button(parent, label, width, function()
		flip()
		switch.Paint(get())
	end)
	switch = Switch(button, 36, 16)
	switch:SetPoint("RIGHT", -5, 0)
	switch.Paint(get())
	button.text:ClearAllPoints()
	button.text:SetPoint("LEFT", 9, 0)
	button.text:SetPoint("RIGHT", switch, "LEFT", -6, 0)
	button.text:SetJustifyH("LEFT")
	button.text:SetWordWrap(false)
	return button
end

--- Pinta o losango da aba do módulo: verde ligado, vermelho desligado.
local function PaintDot(key)
	if not dots[key] then return end
	local color = ns.Enabled(key) and ON or OFF
	dots[key]:SetVertexColor(color[1], color[2], color[3], 1)
end

--- Chave liga/desliga de uma opção, com descrição e ação opcionais. Devolve a função que redesenha.
local function Toggle(parent, key, x, y, label, description, onChange)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(260, 34)
	button:SetPoint("TOPLEFT", x, y)
	local switch = Switch(button, 42, 20)
	switch:SetPoint("LEFT", 0, 0)
	local off = ns.Blocked(key)
	local hint = off and ns.T("desligado: %s ativo"):format(off) or description
	Text(button, "GameFontHighlight", 52, hint and -3 or -11, label)
	if hint then
		local small = Text(button, "GameFontDisableSmall", 52, -19, hint)
		if off then small:SetTextColor(1, 0.6, 0.2) end
	end
	local function Paint()
		switch.Paint(ns.db[key] and true or false, off)
		PaintDot(key)
	end
	button:SetScript("OnEnter", function()
		for _, line in ipairs(switch.edge) do line:SetVertexColor(1, 1, 1, 1) end
	end)
	button:SetScript("OnLeave", Paint)
	button:SetScript("OnClick", function()
		ns.db[key] = not ns.db[key]
		Paint()
		if onChange then onChange() end
	end)
	parent:HookScript("OnShow", Paint) -- a mesma opção pode aparecer em outra página
	Paint()
	return Paint
end

--- Linha "rótulo  -  valor  +", presa aos limites. Devolve a função que relê o valor.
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
	local function Read() value:SetText(ns.db[key]) end
	parent:HookScript("OnShow", Read) -- a mesma opção pode aparecer em outra página
	return Read
end

--- Dropdown do próprio jogo. choices é uma lista de { valor, texto }.
local function Dropdown(parent, x, y, width, choices, get, set)
	local dropdown = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
	dropdown:SetPoint("TOPLEFT", x, y)
	dropdown:SetWidth(width)
	ns.Flat(dropdown, "dropdown")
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
	ns.modules.backdrop.Title(Text(parent, "GameFontNormalSmall", x, y, label), 0.85)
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
	Choice(page, 0, -18, 200, { { "pt", "Português" }, { "en", "English" } }, "lang", function() ns.modules.unlock.AskReload() end)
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
	Toggle(page, "wardrobeTab", 0, -50, T("Abrir no lugar da aba Aparências"), T("Um botão volta às aparências do jogo"))
	Note(page, 0, -100, T("Lista os conjuntos do jogo por classe, com filtro de PvP, busca, favoritos e lista de coleta."))
	Note(page, 0, -140, T("Cada peça mostra de onde vem: chefe, instância e dificuldade, ou vendedor, missão e profissão, quando o jogo informa."))
end

--- Aba das Coleções: montarias e brinquedos.
local function BuildCollections(page)
	local T = ns.T
	Module(page, "collections", T("Coleções"), T("Montarias de PvP e brinquedos favoritos"))
	Toggle(page, "toyFavorites", 0, -50, T("Brinquedos favoritos primeiro"), T("Em combate vale a ordem do jogo"))
	Note(page, 0, -100, T("Em Montarias, a lista PvP mostra só as de honra e as de Alterac que você já tem. Vale junto com a busca e o Filtrar do jogo."))
	Note(page, 0, -146, T("O visual liga e desliga em Janelas > Coleções e transmog."))
end

--- Aba da casa de leilões.
local function BuildAuction(page)
	local T = ns.T
	Module(page, "auction", T("Casa de leilões"), T("Listas, venda e preços no tooltip"), T("Testar"),
		function() ns.modules.auction.Test() end)
	Toggle(page, "auctionTooltip", 0, -44, T("Último preço visto no tooltip"))
	Toggle(page, "auctionCraft", 0, -84, T("Custo e lucro nas receitas e pedidos"), T("Clicar na linha cria a lista de compras"))
	Toggle(page, "auctionAutoScan", 0, -124, T("Busca completa ao abrir"), T("Só com preços de mais de 6 horas"))
	Toggle(page, "auctionSkin", 0, -164, T("Visual do addon no Auctionator"))
	Note(page, 0, -212, T("O painel abre ao lado da casa de leilões. Comprar usa a tela do jogo; nada é postado ou cancelado sem o seu clique."))
	Note(page, 0, -250, T("A busca completa lê a casa de leilões por páginas, no ritmo que o jogo libera. Ficam guardados até 30 mil itens por reino, em 3 reinos."))
	Note(page, 0, -288, T("Na busca, um nome entre aspas procura o nome exato. Clique direito num item mostra o histórico: o menor preço de até 14 dias."))
	Note(page, 0, -326, T("No lote, o jogo exige um clique para cada postagem: o botão fica no mesmo lugar até acabar."))
end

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
	return function() swatch:SetVertexColor(ns.db[key][1], ns.db[key][2], ns.db[key][3], 1) end
end

--- Aba das barras de habilidade.
local function BuildBars(page)
	local T = ns.T
	local bars = ns.modules.bars
	Module(page, "bars", T("Barras de habilidade"), T("Visibilidade e textos"), T("Qual barra é qual?"), bars.Test)

	Section(page, 0, -46, T("Atalhos"))
	local keys = Button(page, T("Colocar atalhos nas barras"), 230, function()
		if bars.Keys() then panel:Hide() end
	end)
	keys:SetPoint("TOPLEFT", 0, -64)
	keys:SetHeight(28)
	Choose(keys, true)
	Text(page, "GameFontDisable", 244, -65, T("Passe o mouse num botão da barra e aperte a tecla. Esc tira a tecla.")):SetWidth(280)

	-- verde visível, vermelho invisível
	local MODES = { { "show", T("Visível"), ON }, { "mouse", T("Só no mouse"), accent }, { "hidden", T("Invisível"), OFF } }
	Section(page, 0, -106, T("Quando cada barra aparece"))
	local names = {}
	for i, entry in ipairs(bars.LIST) do
		local key, y = entry[1], -124 - (i - 1) * 27
		names[i] = Text(page, "GameFontHighlight", 0, y - 6, "")
		local choices = {}
		local function Paint()
			for n, mode in ipairs(MODES) do Choose(choices[n], (ns.db.barModes[key] or "show") == mode[1], mode[3]) end
		end
		for n, mode in ipairs(MODES) do
			choices[n] = Button(page, mode[2], 116, function()
				ns.db.barModes[key] = mode[1]
				Paint()
			end)
			choices[n]:SetPoint("TOPLEFT", 164 + (n - 1) * 120, y)
		end
		Paint()
	end
	-- as barras 2 a 8 podem estar desligadas no próprio jogo
	function page.Refresh()
		local shown = { GetActionBarToggles() }
		for i, entry in ipairs(bars.LIST) do
			local off = i >= 2 and i <= 8 and not shown[i - 1]
			names[i]:SetText(off and T("%s (desligada)"):format(T(entry[3])) or T(entry[3]))
			names[i]:SetAlpha(off and 0.55 or 1)
		end
	end

	Section(page, 0, -400, T("Aparência"))
	Text(page, "GameFontHighlight", 0, -426, T("Opacidade"))
	local opacity = Text(page, "GameFontNormal", 176, -426, "")
	local function Opacity(direction)
		ns.db.barAlpha = math.min(1, math.max(0.2, ns.db.barAlpha + direction * 0.1))
		opacity:SetText(("%d%%"):format(ns.db.barAlpha * 100 + 0.5))
	end
	Opacity(0)
	Button(page, "-", 24, function() Opacity(-1) end):SetPoint("TOPLEFT", 142, -420)
	Button(page, "+", 24, function() Opacity(1) end):SetPoint("TOPLEFT", 226, -420)
	Toggle(page, "barCombat", 270, -416, T("Mostrar em combate"), T("Vale para \"Só no mouse\""))
	Toggle(page, "hideHotkeys", 0, -456, T("Esconder teclas"), nil, bars.UpdateTexts)
	Toggle(page, "hideNames", 270, -456, T("Esconder nomes de macro"), nil, bars.UpdateTexts)
	Toggle(page, "barSkin", 0, -496, T("Visual moderno"), T("Ícones quadrados; recarregue"))
	Note(page, 0, -536, T("Posição, tamanho e linhas: Esc > Modo de Edição. Ligar barras: Esc > Opções > %s."):format(ACTIONBARS_LABEL))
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
			Switcher(page, label, 230, function() return C_CVar.GetCVar(name) == "1" end, function()
				plates.SetCVar(name, C_CVar.GetCVar(name) == "1" and 0 or 1)
			end):SetPoint("TOPLEFT", 0, y)
			y = y - 26
		end
	end
	for _, entry in ipairs(plates.SCALES) do
		local name = entry[1]
		if C_CVar.GetCVar(name) ~= nil then
			Text(page, "GameFontHighlight", 0, y - 6, T(entry[2]))
			local function Shown() return ("%.1f"):format(tonumber(C_CVar.GetCVar(name)) or 1) end
			local value = Text(page, "GameFontNormal", 146, y - 6, Shown())
			local function Change(direction)
				local new = (tonumber(C_CVar.GetCVar(name)) or 1) + direction * 0.1
				plates.SetCVar(name, ("%.1f"):format(math.min(2, math.max(0.5, new))))
				value:SetText(Shown())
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
		ns.modules.unlock.AskReload()
	end):SetPoint("TOPLEFT", 0, y - 4)

	Section(page, 260, -44, T("Aparência"))
	Text(page, "GameFontHighlight", 260, -94, T("Texto"))
	Choice(page, 350, -88, 170, { { "percent", T("Vida em %") }, { "health", T("Vida") }, { "none", T("Nada") } },
		"plateText", Preview)
	Stepper(page, 260, -116, T("Tamanho da letra"), "plateFontSize", 1, 7, 20, Preview)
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
	local scroll = ns.Flat(CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate"), "scroll")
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
	-- com a janela fechada a aba continua "mostrada": só conta como lida se estiver à vista
	chat.onChange = function() if page:IsVisible() then Refresh() end end
	page:HookScript("OnShow", Refresh)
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

	Section(page, 0, -416, T("Reagentes"))
	Toggle(page, "reagents", 0, -434, T("Profissões que usam o reagente"), T("Abra cada profissão uma vez"))
	Text(page, "GameFontHighlight", 270, -446, T("Mostrar no tooltip"))
	Choice(page, 400, -440, 130, { { "none", T("Sempre") }, { "shift", "Shift" }, { "ctrl", "Ctrl" }, { "alt", "Alt" } }, "reagentKey")
end

--- Aba do painel de atributos: o que aparece nas peças e quais atributos entram.
local function BuildCharacter(page)
	local T = ns.T
	local character = ns.modules.character
	local Refresh = character.Refresh
	Module(page, "character", T("Atributos do personagem"), T("Nível, durabilidade e painel na tela do jogo"))
	local open = Button(page, T("Abrir personagem"), 150)
	open:SetPoint("TOPRIGHT", 0, -4)
	ns.Press(open, "CharacterMicroButton")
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
			local key = stat[1]
			local button = Switcher(page, T(stat[2]), 176, function() return not ns.db.statHidden[key] end, function()
				ns.db.statHidden[key] = not ns.db.statHidden[key] or nil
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
	Toggle(page, "gfCastTimer", 270, -58, T("Tempo nas barras de cast"))
	Section(page, 0, -112, T("Esconder"))
	for i, entry in ipairs(game.HIDE) do
		Toggle(page, entry[1], (i - 1) % 2 * 270, -130 - math.floor((i - 1) / 2) * 34, T(entry[2]), nil, Refresh)
	end
	Note(page, 0, -312, T("Cor, textura e moldura: aba Identidade visual."))
	Note(page, 0, -338, T("Tamanho e estilo dos frames: aba Frames."))
end

--- Extras de combate dos retratos e da tela.
local function BuildGameExtras(page)
	local T = ns.T
	local game = ns.modules.gameframes
	Toggle(page, "gfAbsorb", 0, -10, T("Valor do escudo na vida"), T("Jogador, alvo e foco"), game.Status)
	Toggle(page, "gfCombatIcon", 0, -52, T("Espadas em alvo e foco"), T("Quando estão em combate"), game.Status)
	Toggle(page, "gfTooltipCombat", 0, -94, T("Sem dica do mundo em combate"))
	Toggle(page, "gfHealer", 270, -10, T("Marca de healer"), T("No alvo e no foco, só do seu grupo"), game.Status)
	Toggle(page, "gfRacial", 270, -52, T("Ícone da racial"), T("No alvo e no foco"), game.Status)
	Toggle(page, "gfCastIcon", 270, -94, T("Ícone na sua barra de cast"))
	Toggle(page, "plateNoRealm", 270, -136, T("Nameplates sem o reino"), nil, ns.modules.plates.Refresh)
	Toggle(page, "gfPartyCast", 270, -268, T("Cast do grupo e do pet"), nil, ns.modules.castbars.Refresh)
	Button(page, T("Testar"), 120, ns.modules.castbars.Test):SetPoint("TOPLEFT", 270, -310)
	Section(page, 0, -150, T("Barras"))
	Toggle(page, "trinketglow", 0, -168, T("Brilho no trinket pronto"), T("No botão da barra de habilidade"), ns.modules.trinketglow.Update)
	Toggle(page, "trinketGlowCombat", 0, -210, T("Brilho só em combate"), nil, ns.modules.trinketglow.Update)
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
		local key = item[1]
		Switcher(page, T(item[2]), 260, function() return not ns.db.infoHidden[key] end, function()
			ns.db.infoHidden[key] = not ns.db.infoHidden[key] or nil
			infobar.Refresh()
		end):SetPoint("TOPLEFT", (i - 1) % 2 * 270, -142 - math.floor((i - 1) / 2) * 28)
	end
	Note(page, 0, -324, T("O ouro dos outros personagens aparece ao passar o mouse, depois que cada um logar uma vez."))
	Note(page, 0, -362, T("Para ver outras moedas, marque Mostrar na mochila na janela de moedas do jogo."))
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
	local themes, choices = ns.modules.themes, {}
	for i, theme in ipairs(themes.LIST) do choices[i] = { theme[1], T(theme[2]) } end
	Text(page, "GameFontHighlight", 290, -6, T("Tema"))
	Dropdown(page, 340, 0, 190, choices, function() return ns.db.theme end, themes.Set)
	Text(page, "GameFontDisableSmall", 340, -28, T("Vale depois de Aplicar (recarregar)"))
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
	Note(page, 0, -222, T("A textura das barras também vai para o fundo das janelas. Para mudar isso ou a cor de destaque: Interface moderna, no topo."))
	Section(page, 0, -288, T("COR DA VIDA (retratos e nameplates)"))
	Choice(page, 0, -306, 220, { { "game", T("do jogo") }, { "class", T("Classe (NPC vermelho)") }, { "custom", T("Cor própria") } },
		"lifeColor", style.Bars)
	ColorButton(page, 240, -306, T("Escolher a cor própria"), "healthColor", style.Bars)
	Note(page, 0, -346, T("A volta à fonte, textura ou cor do jogo pede Aplicar (recarregar)."))
	Note(page, 0, -384, T("Nomes e escala ficam na aba de cada item; posições, em Editar UI."))
	Section(page, 0, -424, T("Tema Quadrinhos"))
	Toggle(page, "comicPop", 0, -442, T("Estouro a cada abate com honra"), T("POW! ao lado do personagem, por 1 segundo"))
	Button(page, T("Testar"), 150, function() themes.Pop() end):SetPoint("TOPLEFT", 380, -446)
end

--- Grade de miniaturas ligada a uma opção salva. list tem { chave, nome }; plain diz o que escrever nas que não têm
--- desenho, a função Name e o cinza do fundo; paint desenha as outras. Devolve a função que remarca a escolhida.
local function Swatches(page, x, y, across, width, height, list, key, name, plain, paint, onChange)
	local T = ns.T
	local swatches = {}
	local function Mark()
		name:SetText(plain.Name())
		for _, swatch in ipairs(swatches) do
			local on = swatch.key == ns.db[key]
			for _, line in ipairs(swatch.edge) do
				if on then line:SetVertexColor(accent[1], accent[2], accent[3], 1) else line:SetVertexColor(LINE[1], LINE[2], LINE[3], 1) end
			end
			swatch.bar:SetShown(on)
			if swatch.art then paint(swatch.art, swatch.entry) end
		end
	end
	for i, entry in ipairs(list) do
		local swatch = CreateFrame("Button", nil, page)
		swatch.key, swatch.entry = entry[1], entry
		swatch:SetSize(width, height)
		swatch:SetPoint("TOPLEFT", x + (i - 1) % across * (width + 6), y - math.floor((i - 1) / across) * (height + 6))
		local tone = plain.tone or 0.04
		Fill(swatch, "BACKGROUND", tone, tone, tone + 0.005):SetAllPoints()
		if plain[entry[1]] then
			local text = Text(swatch, "GameFontDisableSmall", 0, 0, plain[entry[1]])
			text:ClearAllPoints()
			text:SetPoint("CENTER")
		else
			swatch.art = swatch:CreateTexture(nil, "BORDER")
			swatch.art:SetAllPoints()
		end
		swatch.edge = Edge(swatch, "ARTWORK", LINE[1], LINE[2], LINE[3])
		swatch.bar = Fill(swatch, "ARTWORK", accent[1], accent[2], accent[3])
		swatch.bar:SetPoint("BOTTOMLEFT")
		swatch.bar:SetPoint("BOTTOMRIGHT")
		swatch.bar:SetHeight(4)
		Fill(swatch, "HIGHLIGHT", 1, 1, 1, 0.12):SetAllPoints()
		swatch:SetScript("OnEnter", function() name:SetText(T(entry[2])) end)
		swatch:SetScript("OnLeave", Mark)
		swatch:SetScript("OnClick", function()
			ns.db[key] = entry[1]
			onChange()
			Mark()
		end)
		swatches[i] = swatch
	end
	Mark()
	return Mark
end

--- Escolha da textura de fundo das janelas: um quadradinho com cada uma; vale na hora.
local function Backdrops(page, top)
	local T, backdrop = ns.T, ns.modules.backdrop
	Section(page, 0, top, T("TEXTURA DE FUNDO DAS JANELAS"))
	local name = Text(page, "GameFontHighlight", 0, top - 24, "")
	Text(page, "GameFontHighlight", 270, top - 24, T("Intensidade"))
	Choice(page, 360, top - 18, 170, { { 12, T("Fraca") }, { 22, T("Média") }, { 35, T("Forte") } }, "windowArtAlpha", backdrop.Refresh)
	page.Refresh = Swatches(page, 0, top - 54, 8, 61, 46, backdrop.LIST, "windowArt", name,
		{ bars = T("Barras"), none = T("Nenhuma"), Name = backdrop.Name }, function(art, entry) backdrop.Paint(art, entry, 0.7) end, backdrop.Refresh)
	Note(page, 0, top - 214, T("Vale na hora em todas as janelas, inclusive a do personagem (tecla C). Barras acompanha a textura das barras, em Interface > Visual."))
end

--- Quadros para escolher uma moldura. shape como em borders.Paint. Devolve a função que os redesenha.
local function BorderGrid(page, top, title, key, shape, size)
	local T, borders = ns.T, ns.modules.borders
	Section(page, 0, top, title)
	local name = Text(page, "GameFontHighlight", 0, top - 22, "")
	local function Name()
		for _, entry in ipairs(borders.LIST) do
			if entry[1] == ns.db[key] then return T(entry[2]) end
		end
	end
	return Swatches(page, 0, top - 44, 5, size, size, borders.LIST, key, name, { none = T("Nenhuma"), Name = Name, tone = 0.24 }, -- claro o bastante para a moldura preta aparecer
		function(art, entry) borders.Paint(art, entry, shape) end, borders.Refresh)
end

--- Molduras do minimapa, nas mesmas opções das outras.
local function BuildMapBorder(page)
	local T = ns.T
	page.Refresh = BorderGrid(page, 0, T("MOLDURA DO MINIMAPA"), "mapBorder", "mapa", 100)
	Note(page, 0, -272, T("Vale na hora e fica no lugar da borda do jogo. A cor é a da aba Molduras."))
	Note(page, 0, -304, T("Com o minimapa girando junto com o personagem, a marca do norte do jogo continua por cima."))
end

--- Página das molduras, ao lado da interface moderna.
local function BuildBorders(page)
	local T, borders = ns.T, ns.modules.borders
	local marks = {}
	local function Refresh()
		for _, mark in ipairs(marks) do mark() end
	end
	marks[1] = BorderGrid(page, 0, T("MOLDURA DAS JANELAS"), "windowBorder", nil, 88)
	marks[2] = BorderGrid(page, -242, T("MOLDURA DOS RETRATOS (jogador, alvo e foco)"), "portraitBorder", "retrato", 88)
	Text(page, "GameFontHighlight", 0, -492, T("Cor das molduras"))
	Choice(page, 150, -486, 200, { { "own", T("Original") }, { "accent", T("Cor de destaque") } }, "borderColor", function()
		borders.Refresh()
		Refresh()
	end)
	Note(page, 0, -522, T("Vale na hora. As janelas pedem a Interface moderna ligada; os retratos, o módulo Retratos do jogo. O Neon usa sempre a cor de destaque."))
	page.Refresh = Refresh
end

--- Página da interface moderna, aberta pelo botão no topo da janela.
local function BuildModern(page)
	local T = ns.T
	local style = ns.modules.style
	Module(page, "modern", T("Interface moderna"), T("Visual escuro e liso, com a cor de destaque"))
	Note(page, 0, -56, T("As janelas do jogo têm aba própria: Geral > Janelas."))
	Note(page, 0, -72, T("Para ligar ou desligar o visual, use Aplicar (recarregar) depois."))
	Toggle(page, "modernMicro", 0, -96, T("Menu do jogo"), T("Ícones em uma cor só, sobre fundo escuro"), style.Modern)
	Toggle(page, "modernMenu", 280, -96, T("Menu do Esc"), T("Fundo e botões lisos"))
	Text(page, "GameFontHighlight", 0, -150, T("Fundo"))
	Choice(page, 150, -144, 200, { { 80, T("Transparente") }, { 94, T("Padrão") }, { 100, T("Sólido") } }, "modernAlpha", style.Modern)
	Text(page, "GameFontHighlight", 0, -182, T("Cor de destaque"))
	Choice(page, 150, -176, 200, { { "class", T("Cor da classe") }, { "custom", T("Cor própria") } }, "styleAccent", style.Modern)
	ColorButton(page, 0, -212, T("Escolher a cor própria"), "styleColor", style.Modern)
	Toggle(page, "itemGlow", 0, -248, T("Brilho pela raridade"), T("Nas peças do personagem e na janela de bolsas"), function()
		ns.modules.character.Refresh()
		ns.modules.bagwindow.Refresh()
	end)
	Backdrops(page, -290)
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
			Switcher(page, label, 260, function() return combat.Get(name) == "1" end, function()
				combat.Set(name, combat.Get(name) == "1" and "0" or "1")
			end):SetPoint("TOPLEFT", shown % 2 * 270, y - math.floor(shown / 2) * 25)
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
}

--- Aba do Tab.
local function BuildTab(page)
	local T = ns.T
	local tab = ns.modules.tab
	Module(page, "tab", T("Tab só em jogadores"), T("Em BG e combate PvP"), nil, function() tab.Test() end)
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
	Note(page, 0, -190, T("Moldura do minimapa: Interface moderna, no topo da janela."))
end

-- peças usadas pelas abas da OptionsExtra.lua e pelo filtro de grupos
M.kit = { Text = Text, Button = Button, Toggle = Toggle, Stepper = Stepper, Dropdown = Dropdown, Choice = Choice,
	Section = Section, Note = Note, Module = Module, ColorButton = ColorButton, Switcher = Switcher, Input = Input,
	Scroll = Scroll, Choose = Choose }

--- Botão do menu lateral: nome à esquerda e faixa de destaque quando aberto.
local function Tab(parent, label, y, onClick)
	local tab = CreateFrame("Button", nil, parent)
	tab:SetSize(180, 28)
	tab:SetPoint("TOPLEFT", 10, y)
	Chip(tab)
	tab.line = Fill(tab, "ARTWORK", accent[1], accent[2], accent[3])
	tab.line:SetPoint("TOPLEFT")
	tab.line:SetPoint("BOTTOMLEFT")
	tab.line:SetWidth(3)
	tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	tab.text:SetPoint("LEFT", 12, 0)
	tab.text:SetText(label)
	ns.Font(tab.text)
	tab.text:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
	tab:SetScript("OnClick", onClick)
	return tab
end

--- Troca o latão e o dourado pela cor de destaque (tabelas alteradas no lugar: todos já apontam para elas).
local function Palette()
	local c = ns.modules.style.Accent()
	BRASS[1], BRASS[2], BRASS[3] = c.r * 0.85, c.g * 0.85, c.b * 0.85
	title[1], title[2], title[3] = ns.modules.style.Light()
	-- o fundo dos temas é mais claro ou mais neutro: a cor de destaque escura não se lê em letra pequena
	if ns.modules.themes.Get() then BRASS[1], BRASS[2], BRASS[3] = title[1], title[2], title[3] end
end

--- Moldura comum das janelas do addon: fundo e borda na cor da classe.
function ns.Skin(frame)
	Palette()
	ns.modules.style.Theme(frame)
end

--- Cria a janela: menu lateral com logo e grupos, cabeçalho com o nome da página e rodapé.
local function Build()
	local T = ns.T
	local _, class = UnitClass("player")
	local c = ns.modules.style.Accent()
	accent = { c.r, c.g, c.b }

	panel = CreateFrame("Frame", "MVSMPVPPanel", UIParent)
	panel:SetSize(772, 746) -- 28 a mais: a faixa de abas não encolhe as páginas
	panel:SetFrameStrata("HIGH")

	ns.Skin(panel)
	local look = ns.modules.themes.Get()
	local tone = look and look.side or { 0.09, 0.09, 0.1 }
	local side = Fill(panel, "BORDER", tone[1], tone[2], tone[3])
	side:SetPoint("TOPLEFT", 1, -1)
	side:SetPoint("BOTTOMLEFT", 1, 1)
	side:SetWidth(199)
	ns.modules.backdrop.Cover(side)
	for _, line in ipairs({ { "TOPLEFT", -80 }, { "BOTTOMLEFT", 48 } }) do
		local rule = Fill(panel, "ARTWORK", 0, 0, 0)
		rule:SetPoint(line[1], 220, line[2])
		rule:SetSize(532, 1)
	end

	local logo = panel:CreateTexture(nil, "OVERLAY")
	logo:SetTexture("Interface\\AddOns\\MVSM-UI-FOREVER\\Logo.tga")
	logo:SetSize(56, 56)
	logo:SetPoint("TOPLEFT", 10, -6)
	local name = Text(panel, "GameFontNormalLarge", 72, -18, "MVSM UI")
	name:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
	Text(panel, "GameFontDisableSmall", 72, -40, "v" .. (C_AddOns.GetAddOnMetadata("MVSM-UI-FOREVER", "Version") or "?"))

	local group = Text(panel, "GameFontNormalSmall", 220, -20, "")
	ns.modules.backdrop.Title(group, 0.85)
	local heading = Text(panel, "GameFontNormalHuge", 220, -40, "")
	ns.Font(heading, 24)
	heading:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])

	Button(panel, "X", 26, function() panel:Hide() end):SetPoint("TOPRIGHT", -10, -10)
	Button(panel, T("Editar UI"), 100, function()
		if InCombatLockdown() then return end
		panel:Hide()
		ns.modules.unlock.Open()
	end):SetPoint("TOPRIGHT", -68, -10)
	Button(panel, T("Aplicar (recarregar)"), 170, function() ns.modules.unlock.AskReload() end):SetPoint("BOTTOMLEFT", 220, 12)
	Button(panel, T("Fechar"), 120, function() panel:Hide() end):SetPoint("BOTTOMRIGHT", -18, 12)

	-- Menu lateral curto (sem rolagem): cada linha é um grupo, e as páginas dele viram abas no topo.
	local hubs, pages = {}, {}
	local function Show(hub, index)
		index = index or hub.last or 1
		hub.last = index
		for _, page in ipairs(pages) do page:SetShown(page == hub.pages[index]) end
		for _, other in ipairs(hubs) do
			local on = other == hub
			Choose(other.tab, on)
			for i, sub in ipairs(other.subs) do
				sub:SetShown(on)
				Choose(sub, i == index)
			end
		end
		local page = hub.pages[index]
		heading:SetText(page.title)
		group:SetText(hub.group)
		if page.Refresh then page.Refresh() end
	end

	local function Page(entry)
		local page = CreateFrame("Frame", nil, panel)
		page:SetPoint("TOPLEFT", 220, -124)
		page:SetPoint("BOTTOMRIGHT", -18, 56)
		page.title, page.key = entry[1], entry[3]
		entry[2](page)
		pages[#pages + 1] = page
		return page
	end

	--- Página única no grupo: sem abas, ela sobe para o lugar da faixa.
	local function Alone(page) page:SetPoint("TOPLEFT", 220, -96) end

	--- Aba no topo da página, com o losango de estado do módulo.
	local function Sub(hub, i, entry, width)
		local sub = CreateFrame("Button", nil, panel)
		sub:SetSize(width - 4, 26)
		sub:SetPoint("TOPLEFT", 220 + (i - 1) * width, -88)
		Chip(sub)
		sub.line = Fill(sub, "ARTWORK", accent[1], accent[2], accent[3])
		sub.line:SetPoint("BOTTOMLEFT")
		sub.line:SetPoint("BOTTOMRIGHT")
		sub.line:SetHeight(2)
		sub.text = sub:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		sub.text:SetPoint("LEFT", 5, 0)
		sub.text:SetPoint("RIGHT", entry[3] and -13 or -5, 0)
		sub.text:SetWordWrap(false)
		sub.text:SetText(entry[1])
		sub:SetScript("OnClick", function()
			Show(hub, i)
			-- só no clique; em combate o jogo não deixa abrir essas telas
			if SCREENS[entry[3]] and not InCombatLockdown() then SCREENS[entry[3]]() end
		end)
		if entry[3] then
			dots[entry[3]] = Mark(sub, 5)
			dots[entry[3]]:SetPoint("RIGHT", -6, 0)
			PaintDot(entry[3])
		end
		return sub
	end

	local extra = M.Extra()
	local y = -72
	for _, section in ipairs({
		{ T("Geral"), {
			{ T("Addon"), { { T("Geral"), BuildGeneral }, extra.graphics, { T("Minimapa"), BuildMinimap, "minimap" }, { T("Erros"), BuildBugs, "bugs" } } },
			{ T("Perfis"), { extra.barsets, extra.profiles } },
			{ T("Janelas"), { { T("Visual das janelas"), M.BuildWindows }, { T("Mover janelas"), M.BuildMove, "move" } } },
			{ T("Patches do jogo"), { { T("Patches do jogo"), M.BuildGamePatches, "gamepatches" } } } } },
		{ "PvP", {
			{ T("Campo de batalha"), { extra.queue, extra.talents, { T("Debuffs"), BuildDebuffs, "debuffs" }, extra.kills, { T("Tab"), BuildTab, "tab" } } } } },
		{ "PvE", {
			{ T("Guia"), { extra.guide, extra.travel, extra.reputation } } } },
		{ T("Na tela"), {
			{ T("Interface"), { { T("Visual"), BuildStyle, "style" }, { T("Frames"), M.BuildMyFrame, "myframe" }, { T("Retratos"), BuildGameFrames, "gameframes" }, { T("Extras"), BuildGameExtras, "gameframes" }, { T("Combate"), BuildCombatText, "combattext" }, extra.ring } },
			{ T("Barras de ação"), { { T("Barras"), BuildBars, "bars" }, extra.barcolor, extra.resource, { T("Cooldowns"), BuildPulse, "pulse" } } },
			{ T("Aliados"), { extra.healframes, extra.party } },
			{ "Nameplates", { { T("Texto e alvo"), BuildPlates, "plates" }, extra.plates, extra.plateauras } },
			{ T("Painéis"), { { T("Barra de info"), BuildInfoBar, "infobar" }, extra.meter, { T("Personagem"), BuildCharacter, "character" }, extra.upgrade, extra.weekly } },
			{ T("Mapa"), { { T("Waypoints"), BuildWay, "way" }, extra.gold, extra.goldbank } } } },
		{ T("Social e itens"), {
			{ T("Conversa e grupos"), { extra.chatbox, { T("Mensagens"), BuildChat, "chat" }, { T("Amigos"), BuildFriends, "friends" }, extra.lfg } },
			{ T("Itens"), { { T("Bolsas"), BuildBags, "bags" }, { T("Coleções"), BuildCollections, "collections" }, { T("Conjuntos"), BuildWardrobe, "wardrobe" }, { T("Leilões"), BuildAuction, "auction" }, extra.conv, extra.dialogue } } } },
	}) do
		ns.modules.backdrop.Title(Text(panel, "GameFontNormalSmall", 14, y - 8, section[1]), 0.85)
		y = y - 26
		for _, entry in ipairs(section[2]) do
			local hub = { group = section[1], pages = {}, subs = {} }
			hubs[#hubs + 1] = hub
			hub.tab = Tab(panel, entry[1], y, function() Show(hub) end)
			y = y - 32
			local width = math.min(180, math.floor(532 / #entry[2]))
			for i, page in ipairs(entry[2]) do
				hub.pages[i] = Page(page)
				if #entry[2] > 1 then
					hub.subs[i] = Sub(hub, i, page, width)
				else
					Alone(hub.pages[i])
				end
			end
		end
	end
	-- a interface moderna abre pelo botão do topo, fora do menu lateral
	local modern = { group = T("Geral"), pages = {}, subs = {} }
	hubs[#hubs + 1] = modern
	for i, entry in ipairs({ { T("Interface moderna"), BuildModern, "modern" }, { T("Molduras"), BuildBorders }, { T("Moldura do minimapa"), BuildMapBorder } }) do
		modern.pages[i] = Page(entry)
		modern.subs[i] = Sub(modern, i, entry, 177)
	end
	modern.tab = Button(panel, T("Interface moderna"), 140, function() Show(modern) end)
	modern.tab:SetPoint("TOPRIGHT", -174, -10)
	local about = { group = "MVSM UI", pages = { Page({ T("Sobre"), M.BuildAbout }) }, subs = {} }
	hubs[#hubs + 1] = about
	Alone(about.pages[1])
	about.tab = Button(panel, T("Sobre"), 70, function() Show(about) end)
	about.tab:SetPoint("TOPRIGHT", -320, -10)
	panel.ShowAbout = function() Show(about) end
	panel.ShowFirst = function() Show(hubs[1], 1) end
	panel.ShowKey = function(key)
		for _, hub in ipairs(hubs) do
			for i, page in ipairs(hub.pages) do
				if page.key == key then Show(hub, i) end
			end
		end
	end
	table.insert(UISpecialFrames, "MVSMPVPPanel") -- fecha com Esc
	panel:Hide()
	ns.modules.own.Add(panel, { lock = { -42, -13 }, home = function() panel:SetPoint("CENTER") end })
end

--- Abre a janela direto numa aba de módulo.
function M.Open(key)
	if not panel then Build() end
	panel.ShowKey(key)
	panel:Show()
end

--- Abre a janela na página Sobre.
function M.About()
	if not panel then Build() end
	panel.ShowAbout()
	panel:Show()
end

--- Abre ou fecha a janela.
--- Entrada na aba AddOns das Opções do jogo, com o botão que abre o painel.
function M.Init()
	if not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
	local page = CreateFrame("Frame")
	page:Hide()
	local title = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText("MVSM UI")
	local open = ns.Flat(CreateFrame("Button", nil, page, "UIPanelButtonTemplate"), "button")
	open:SetSize(200, 26)
	open:SetPoint("TOPLEFT", 16, -48)
	open:SetText(ns.T("Abrir o MVSM UI (/mvsm)"))
	open:SetScript("OnClick", function()
		HideUIPanel(SettingsPanel)
		if not (panel and panel:IsShown()) then M.Toggle() end
	end)
	Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(page, "MVSM UI"))
end

function M.Toggle()
	if not panel then
		Build()
		panel.ShowFirst()
	end
	panel:SetShown(not panel:IsShown())
end
