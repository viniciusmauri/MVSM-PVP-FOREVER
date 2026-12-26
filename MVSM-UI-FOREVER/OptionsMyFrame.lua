-- Aba Frames: tamanho e estilo do seu frame, do alvo, do foco, da arena, do grupo e do raide. Usa as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

local readers = {}

local function Away(action)
	return function()
		MVSMPVPPanel:Hide()
		action()
	end
end

local function Styles(none)
	local T = ns.T
	local list = { { "modern", T("Moderna, filete fino") }, { "thick", T("Preta e grossa") }, { "accent", T("Na cor de destaque") } }
	if none then
		table.insert(list, 1, { "none", T("Sem moldura") })
	else
		list[4] = { "clean", T("Sem moldura") }
	end
	for i, entry in ipairs(ns.modules.borders.LIST) do
		if i > 1 then list[#list + 1] = { entry[1], T(entry[2]) } end
	end
	return list
end

--- As molduras do retrato: só as desenhadas.
local function Rings()
	local list = {}
	for i, entry in ipairs(ns.modules.borders.LIST) do list[i] = { entry[1], ns.T(entry[2]) } end
	return list
end

--- Seu frame, o do alvo ou o do foco: as mesmas opções para os três.
local function BuildUnit(page, unit)
	local T, frames = ns.T, ns.modules.myframe
	local f, limits, Refresh = frames.UNITS[unit], frames.LIMITS, frames.Refresh
	local function Size(x, y, label, field, step)
		readers[#readers + 1] = kit.Stepper(page, x, y, label, f.keys[field], step, limits[field][1], limits[field][2], Refresh)
	end
	local function Pick(x, y, label, choices, field)
		kit.Text(page, "GameFontHighlight", x, y - 6, label)
		local drop = kit.Choice(page, x + 90, y, 160, choices, f.keys[field], Refresh)
		readers[#readers + 1] = function() drop:GenerateMenu() end
	end
	local function Switch(x, y, field, label, hint)
		readers[#readers + 1] = kit.Toggle(page, f.keys[field], x, y, label, hint, Refresh)
	end
	local names = {
		player = { T("Meu frame"), T("Barras próprias no seu retrato") },
		target = { T("Frame do alvo"), T("Barras próprias no retrato do alvo") },
		focus = { T("Frame do foco"), T("Barras próprias no retrato do foco") },
	}
	readers[#readers + 1] = kit.Toggle(page, f.key, 0, 0, names[unit][1], names[unit][2], Refresh)
	kit.Button(page, T("Aumentar ou diminuir na tela"), 230, Away(function() frames.Edit(unit) end)):SetPoint("TOPLEFT", 270, -4)
	kit.Section(page, 0, -46, T("Tamanho"))
	Size(0, -64, T("Largura"), "Width", 5)
	Size(270, -64, T("Altura da vida"), "Health", 1)
	Size(0, -96, T("Altura do recurso"), "Power", 1)
	Size(270, -96, T("Tamanho do texto"), "Font", 1)
	kit.Stepper(page, 0, -128, T("Frame inteiro (%)"), ({ player = "gfScalePlayer", target = "gfScaleTarget", focus = "gfScaleFocus" })[unit],
		5, 50, 200, ns.modules.gameframes.Scale)
	kit.Button(page, T("Mudar de lugar"), 230, Away(function() ns.modules.unlock.Open() end)):SetPoint("TOPLEFT", 270, -128)
	kit.Section(page, 0, -176, T("Estilo"))
	Pick(0, -194, T("Moldura"), Styles(), "Style")
	Pick(270, -194, T("Cor da vida"), { { "class", f.mirror and T("Classe ou reação") or T("Classe") }, { "custom", T("Escolhida ao lado") }, { "shared", T("A dos retratos") } }, "Color")
	Pick(0, -228, T("Texto"), { { "both", T("Valor e porcentagem") }, { "percent", T("Porcentagem") }, { "value", T("Valor") }, { "none", T("Nenhum") } }, "Text")
	readers[#readers + 1] = kit.ColorButton(page, 270, -230, T("Cor escolhida"), f.keys.Tint, Refresh)
	local Rim = ns.modules.borders.Refresh
	kit.Text(page, "GameFontHighlight", 0, -268, T("No retrato"))
	local ring = kit.Choice(page, 90, -262, 160, Rings(), "portraitBorder", Rim)
	kit.Text(page, "GameFontHighlight", 270, -268, T("Cor da moldura"))
	local tone = kit.Choice(page, 370, -262, 150, { { "own", T("Original") }, { "accent", T("Cor de destaque") } }, "borderColor", Rim)
	page:HookScript("OnShow", function() -- a mesma escolha existe nas outras páginas
		ring:GenerateMenu()
		tone:GenerateMenu()
	end)
	Switch(0, -302, "Portrait", T("Mostrar o retrato"), T("Desligado: só as barras"))
	Switch(270, -302, "Name", T("Nome na barra"))
	Switch(0, -342, "PowerText", T("Número do recurso"))
	kit.Button(page, T("Tamanho original"), 160, function() frames.Reset(unit) end):SetPoint("TOPLEFT", 0, -386)
	if f.mirror then
		kit.Button(page, T("Deixar igual ao meu frame"), 230, function() frames.Copy(unit) end):SetPoint("TOPLEFT", 270, -346)
	else
		kit.Toggle(page, "mfCombat", 270, -342, T("Moldura vermelha em combate"), nil, Refresh)
	end
	kit.Note(page, 0, -420, T("Altura do recurso em 0 esconde a barra de recurso. A textura é a de Interface > Visual."))
	kit.Note(page, 0, -438, T("Fonte, contorno e fundo das letras ficam na aba Letras, ao lado, e valem para todos os frames."))
	kit.Note(page, 0, -458, T("Frame inteiro aumenta tudo, com o retrato, e usa o módulo Retratos do jogo. Se ele sair do lugar, ajuste em Mudar de lugar."))
	kit.Note(page, 0, -494, T("A moldura do retrato e a cor das molduras valem para você, alvo e foco juntos."))
end

--- Letras de todos os frames desenhados pelo addon, com uma amostra que muda na hora.
local function BuildText(page)
	local T, db = ns.T, ns.db
	local back = CreateFrame("Frame", nil, page)
	back:SetSize(260, 48)
	back:SetPoint("TOPLEFT", 270, -22)
	local fill = back:CreateTexture(nil, "BACKGROUND")
	fill:SetAllPoints()
	fill:SetColorTexture(0.04, 0.04, 0.05, 0.9)
	local function Bar(y, height, part)
		local bar = CreateFrame("StatusBar", nil, back)
		bar:SetPoint("TOPLEFT", 0, y)
		bar:SetSize(260, height)
		bar:SetMinMaxValues(0, 100)
		bar:SetValue(part)
		bar.left = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		bar.left:SetPoint("LEFT", 5, 0)
		bar.right = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		bar.right:SetPoint("RIGHT", -5, 0)
		return bar
	end
	local health, power = Bar(0, 32, 100), Bar(-33, 15, 60)
	local function Draw()
		local _, class = UnitClass("player")
		local path = ns.modules.media.Path(db.styleTexture) or "Interface\\TargetingFrame\\UI-StatusBar"
		health:SetStatusBarColor(C_ClassColor.GetClassColor(class):GetRGB())
		power:SetStatusBarColor(0.8, 0.1, 0.1)
		for _, bar in ipairs({ health, power }) do
			bar:SetStatusBarTexture(path)
			ns.FrameShade(bar)
			for _, text in ipairs({ bar.left, bar.right }) do ns.FrameFont(text, bar == health and db.mfFont or math.min(db.mfFont, 17)) end
		end
		health.left:SetText(ns.Name("player"))
		health.right:SetText("453K  100%")
		power.right:SetText("58")
	end
	local function Apply()
		Draw()
		ns.modules.style.Bars() -- refaz todos os frames
	end
	local function Pick(y, label, choices, key)
		kit.Text(page, "GameFontHighlight", 0, y - 6, label)
		kit.Choice(page, 90, y, 160, choices, key, Apply)
	end
	local fonts = {}
	for i, font in ipairs(ns.modules.media.Fonts()) do fonts[i] = font end
	fonts[1] = { 0, T("Fácil de ler") }
	kit.Section(page, 0, 0, T("Letras de todos os frames"))
	Pick(-22, T("Fonte"), fonts, "frameFont")
	Pick(-56, T("Contorno"), { { "none", T("Nenhum") }, { "thin", T("Fino") }, { "thick", T("Grosso") } }, "frameEdge")
	kit.Toggle(page, "frameShadow", 0, -92, T("Sombra"), nil, Apply)
	kit.Stepper(page, 270, -96, T("Escurecer a barra (%)"), "frameShade", 5, 0, 70, Apply)
	kit.Section(page, 0, -146, T("Tamanho"))
	readers[#readers + 1] = kit.Stepper(page, 0, -164, T("Meu frame"), "mfFont", 1, 8, 24, Apply)
	readers[#readers + 1] = kit.Stepper(page, 270, -164, T("Alvo"), "mtFont", 1, 8, 24, Apply)
	readers[#readers + 1] = kit.Stepper(page, 0, -196, T("Foco"), "moFont", 1, 8, 24, Apply)
	kit.Stepper(page, 270, -196, ns.modules.frames and T("Arena e quadros de cura") or T("Quadros de cura"), "fontSize", 1, 8, 24, Apply)
	kit.Note(page, 0, -244, T("Vale para as barras do MVSM UI e para a barra de recurso. Escurecer põe um véu entre a textura e as letras: ajuda em classe de cor clara e em textura com pontos."))
	kit.Note(page, 0, -290, T("Os nomes nos quadros de party e raid do próprio jogo usam a fonte dele."))
	page:HookScript("OnShow", Draw)
	Draw()
end

local function BuildArena(page)
	local T, arena = ns.T, ns.modules.frames
	kit.Module(page, "frames", T("Frames de arena"), T("Os três inimigos"), nil, function() arena.Test() end)
	kit.Section(page, 0, -46, T("Tamanho"))
	kit.Stepper(page, 0, -64, T("Largura"), "frameWidth", 10, 140, 340, arena.Layout)
	kit.Stepper(page, 270, -64, T("Altura"), "frameHeight", 2, 30, 70, arena.Layout)
	kit.Stepper(page, 0, -96, T("Espaço entre frames"), "frameGap", 2, 0, 60, arena.Layout)
	kit.Stepper(page, 270, -96, T("Tamanho da letra"), "fontSize", 1, 8, 24, ns.modules.style.Bars)
	kit.Section(page, 0, -144, T("Estilo"))
	kit.Text(page, "GameFontHighlight", 0, -168, T("Moldura"))
	kit.Choice(page, 90, -162, 160, Styles(true), "frameStyle", arena.Layout)
	kit.Button(page, T("Textos, trinket e cast"), 230, function() options.Open("frames") end):SetPoint("TOPLEFT", 270, -162)
	kit.Note(page, 0, -206, T("Testar mostra os três frames com exemplos, fora da arena. Mude os números com eles na tela."))
end

--- Tamanho e moldura dos quadros do próprio jogo, com uma amostra no tamanho certo.
local function BuildGame(page, kind, y)
	local T, frames = ns.T, ns.modules.myframe
	local group, limits = frames.GROUPS[kind], frames.GROUP_LIMITS
	frames.ReadGroup(kind)
	local sample = CreateFrame("StatusBar", nil, page)
	sample:SetPoint("TOPLEFT", 300, y - 82)
	sample:SetMinMaxValues(0, 100)
	sample:SetValue(70)
	local back = sample:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0.04, 0.04, 0.05, 0.9)
	local function Draw()
		local _, class = UnitClass("player")
		sample:SetSize(ns.db[group.width], ns.db[group.height])
		sample:SetStatusBarTexture(ns.modules.media.Path(ns.db.styleTexture) or "Interface\\RaidFrame\\Raid-Bar-Hp-Fill")
		sample:SetStatusBarColor(C_ClassColor.GetClassColor(class):GetRGB())
		frames.Outline(sample, ns.db[group.style], true)
	end
	kit.Stepper(page, 0, y, T("Largura"), group.width, 2, limits[1][1], limits[1][2], Draw)
	kit.Stepper(page, 270, y, T("Altura"), group.height, 2, limits[2][1], limits[2][2], Draw)
	kit.Text(page, "GameFontHighlight", 0, y - 44, T("Moldura"))
	kit.Choice(page, 90, y - 38, 160, Styles(true), group.style, function()
		Draw()
		ns.modules.gameframes.Refresh()
	end)
	kit.Button(page, T("Aplicar o tamanho"), 230, Away(function() frames.SaveGroup(kind) end)):SetPoint("TOPLEFT", 270, y - 38)
	kit.Text(page, "GameFontDisable", 190, y - 88, T("Amostra:"))
	page:HookScript("OnShow", Draw)
	Draw()
end

local function BuildParty(page)
	local T, heal = ns.T, ns.modules.healframes
	kit.Text(page, "GameFontHighlight", 0, -10, T("Quem mostra o grupo"))
	kit.Dropdown(page, 170, -4, 200, { { "game", T("O jogo") }, { "healer", T("MVSM UI, de healer") }, { "always", T("MVSM UI, sempre") } }, function()
		return not ns.db.healframes and "game" or ns.db.healAnySpec and "always" or "healer"
	end, function(value)
		ns.db.healframes = value ~= "game"
		if value ~= "game" then ns.db.healAnySpec = value == "always" end
		heal.Apply()
	end)
	kit.Button(page, T("Testar"), 120, function() heal.Test() end):SetPoint("TOPLEFT", 390, -4)
	kit.Section(page, 0, -50, T("Quadros do MVSM UI, até 5 pessoas"))
	kit.Stepper(page, 0, -68, T("Largura"), "healWidth", 10, 80, 300, heal.Layout)
	kit.Stepper(page, 270, -68, T("Altura"), "healHeight", 4, 28, 120, heal.Layout)
	kit.Stepper(page, 0, -100, T("Espaço"), "healGap", 1, 0, 40, heal.Layout)
	kit.Button(page, T("HoTs, dissipar e alcance"), 230, function() options.Open("healframes") end):SetPoint("TOPLEFT", 270, -100)
	kit.Text(page, "GameFontHighlight", 0, -138, T("Moldura"))
	kit.Choice(page, 90, -132, 160, Styles(true), "healStyle", heal.Layout)
	kit.Section(page, 0, -180, T("Quadros do jogo, em estilo de raide"))
	BuildGame(page, "party", -198)
	kit.Note(page, 0, -366, T("Aplicar grava no layout MVSM UI do Modo de Edição e pede /reload. O jogo só aceita de 72 × 36 a 144 × 72, e só no estilo de raide, que é ligado junto. Para ir além, use os quadros do MVSM UI."))
end

local function BuildRaid(page)
	local T = ns.T
	kit.Section(page, 0, -4, T("Quadros de raide do jogo"))
	BuildGame(page, "raid", -22)
	kit.Note(page, 0, -190, T("Aplicar grava no layout MVSM UI do Modo de Edição e pede /reload. O jogo não aceita menos que 72 × 36 nem mais que 144 × 72."))
	kit.Note(page, 0, -236, T("Cor de classe e barra de recurso dos quadros ficam em Opções do jogo > Interface > Frames de raide. A textura é a de Interface > Visual."))
end

function options.BuildMyFrame(page)
	local T, frames = ns.T, ns.modules.myframe
	wipe(readers)
	local tabs = {
		{ T("Meu frame"), function(sub) BuildUnit(sub, "player") end },
		{ T("Alvo"), function(sub) BuildUnit(sub, "target") end },
		{ T("Foco"), function(sub) BuildUnit(sub, "focus") end },
		{ T("Letras"), BuildText },
		{ "Party", BuildParty },
		{ "Raid", BuildRaid },
	}
	if ns.modules.frames then table.insert(tabs, 5, { T("Arena"), BuildArena }) end -- o Forever não tem arena
	local width = math.floor(532 / #tabs)
	local subs, buttons = {}, {}
	local function Show(index)
		local accent = ns.modules.style.Accent()
		for i, sub in ipairs(subs) do
			sub:SetShown(i == index)
			if i == index then
				buttons[i].text:SetTextColor(accent.r, accent.g, accent.b)
			else
				buttons[i].text:SetTextColor(0.85, 0.83, 0.78)
			end
		end
	end
	for i, tab in ipairs(tabs) do
		buttons[i] = kit.Button(page, tab[1], width - 4, function() Show(i) end)
		buttons[i]:SetPoint("TOPLEFT", (i - 1) * width, 0)
		local sub = CreateFrame("Frame", nil, page)
		sub:SetPoint("TOPLEFT", 0, -40)
		sub:SetPoint("BOTTOMRIGHT")
		tab[2](sub)
		subs[i] = sub
	end
	Show(1)
	page.ShowTab = Show
	frames.Changed = function()
		for _, Read in ipairs(readers) do Read() end
	end
end
