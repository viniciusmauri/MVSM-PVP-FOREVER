-- Aba Meu frame: tamanho e estilo das barras do seu retrato. Usa as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

function options.BuildMyFrame(page)
	local T, mine = ns.T, ns.modules.myframe
	local Refresh, limits = mine.Refresh, mine.LIMITS
	local readers = {}
	local function Size(x, y, label, key, step)
		readers[#readers + 1] = kit.Stepper(page, x, y, label, key, step, limits[key][1], limits[key][2], Refresh)
	end
	local function Pick(x, y, label, choices, key)
		kit.Text(page, "GameFontHighlight", x, y - 6, label)
		kit.Choice(page, x + 90, y, 160, choices, key, Refresh)
	end
	readers[1] = kit.Toggle(page, "myframe", 0, 0, T("Meu frame"), T("Barras próprias no seu retrato"), Refresh)
	local function Away(action)
		return function()
			MVSMPVPPanel:Hide()
			action()
		end
	end
	kit.Button(page, T("Aumentar ou diminuir na tela"), 230, Away(mine.Edit)):SetPoint("TOPLEFT", 270, -4)
	kit.Section(page, 0, -46, T("Tamanho"))
	Size(0, -64, T("Largura"), "mfWidth", 5)
	Size(270, -64, T("Altura da vida"), "mfHealth", 1)
	Size(0, -96, T("Altura do recurso"), "mfPower", 1)
	readers[#readers + 1] = kit.Stepper(page, 270, -96, T("Tamanho do texto"), "mfFont", 1, 8, 24, Refresh)
	kit.Stepper(page, 0, -128, T("Frame inteiro (%)"), "gfScalePlayer", 5, 50, 200, ns.modules.gameframes.Scale)
	kit.Button(page, T("Mudar de lugar"), 230, Away(function() ns.modules.unlock.Open() end)):SetPoint("TOPLEFT", 270, -128)
	kit.Section(page, 0, -176, T("Estilo"))
	Pick(0, -194, T("Moldura"), { { "modern", T("Moderna, filete fino") }, { "thick", T("Preta e grossa") }, { "accent", T("Na cor de destaque") },
		{ "clean", T("Sem moldura") } }, "mfStyle")
	Pick(270, -194, T("Cor da vida"), { { "class", T("Classe") }, { "custom", T("Escolhida ao lado") }, { "shared", T("A dos retratos") } }, "mfColor")
	Pick(0, -228, T("Texto"), { { "both", T("Valor e porcentagem") }, { "percent", T("Porcentagem") }, { "value", T("Valor") }, { "none", T("Nenhum") } }, "mfText")
	kit.ColorButton(page, 270, -230, T("Cor escolhida"), "mfTint", Refresh)
	kit.Toggle(page, "mfPortrait", 0, -270, T("Mostrar o retrato"), T("Desligado: só as barras"), Refresh)
	kit.Toggle(page, "mfName", 270, -270, T("Nome na barra"), nil, Refresh)
	kit.Toggle(page, "mfPowerText", 0, -310, T("Número do recurso"), nil, Refresh)
	kit.Toggle(page, "mfCombat", 270, -310, T("Moldura vermelha em combate"), nil, Refresh)
	kit.Button(page, T("Tamanho original"), 160, mine.Reset):SetPoint("TOPLEFT", 0, -354)
	kit.Note(page, 0, -392, T("Altura do recurso em 0 esconde a barra de recurso. A textura e a fonte são as de Interface > Visual."))
	kit.Note(page, 0, -430, T("Frame inteiro aumenta tudo, com o retrato, e usa o módulo Retratos do jogo. Se ele sair do lugar, ajuste em Mudar de lugar."))
	mine.Changed = function()
		for _, Read in ipairs(readers) do Read() end
	end
end
