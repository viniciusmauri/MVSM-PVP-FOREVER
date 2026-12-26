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
	Switch(0, -270, "Portrait", T("Mostrar o retrato"), T("Desligado: só as barras"))
	Switch(270, -270, "Name", T("Nome na barra"))
	Switch(0, -310, "PowerText", T("Número do recurso"))
	kit.Button(page, T("Tamanho original"), 160, function() frames.Reset(unit) end):SetPoint("TOPLEFT", 0, -354)
	if f.mirror then
		kit.Button(page, T("Deixar igual ao meu frame"), 230, function() frames.Copy(unit) end):SetPoint("TOPLEFT", 270, -314)
	else
		kit.Toggle(page, "mfCombat", 270, -310, T("Moldura vermelha em combate"), nil, Refresh)
	end
	kit.Note(page, 0, -392, T("Altura do recurso em 0 esconde a barra de recurso. A textura e a fonte são as de Interface > Visual."))
	kit.Note(page, 0, -430, T("Frame inteiro aumenta tudo, com o retrato, e usa o módulo Retratos do jogo. Se ele sair do lugar, ajuste em Mudar de lugar."))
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
		{ "Party", BuildParty },
		{ "Raid", BuildRaid },
	}
	if ns.modules.frames then table.insert(tabs, 4, { T("Arena"), BuildArena }) end -- o Forever não tem arena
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
