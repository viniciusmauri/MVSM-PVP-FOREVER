-- Aba das janelas do jogo: o visual moderno de cada grupo de telas e o módulo de mover janelas. Usa as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

function options.BuildWindows(page)
	local T, windows = ns.T, ns.modules.windows
	kit.Toggle(page, "modernWindows", 0, 0, T("Visual moderno nas janelas"), T("Desliga ou liga todas de uma vez"))
	kit.Toggle(page, "windowsQuest", 270, 0, T("Missões com fundo escuro"), T("Usa a opção de contraste do jogo"), windows.QuestText)
	kit.Section(page, 0, -46, T("Por grupo de janelas"))
	for i, entry in ipairs(windows.GROUPS) do
		local key = entry[1]
		kit.Switcher(page, T(entry[2]), 260, function() return not ns.db.windowsOff[key] end, function()
			windows.Set(key, ns.db.windowsOff[key])
		end):SetPoint("TOPLEFT", (i - 1) % 2 * 270, -66 - math.floor((i - 1) / 2) * 27)
	end
	kit.Note(page, 0, -322, T("ON: visual moderno. OFF: como o jogo faz. Use Aplicar (recarregar) depois de mudar."))
	kit.Note(page, 0, -356, T("Fundo e cor de destaque ficam em Interface moderna, no topo da janela."))
end

--- Aba do módulo de mover janelas.
function options.BuildMove(page)
	local T = ns.T
	kit.Module(page, "move", T("Mover janelas"), T("Arraste as janelas do jogo para onde quiser"), T("Devolver todas"),
		function()
			ns.modules.move.ResetAll()
			ns.modules.own.ResetAll()
		end)
	kit.Toggle(page, "moveSave", 0, -50, T("Guardar lugar e tamanho"), T("Desligado: vale até recarregar ou sair"))
	kit.Toggle(page, "moveShift", 270, -50, T("Só mover com Shift"), T("Evita arrastar sem querer"))
	kit.Note(page, 0, -100, T("Arraste pela barra do título. Ctrl + roda: tamanho. Ctrl + clique direito: volta ao original."))
	kit.Note(page, 0, -134, T("Retratos, barras e minimapa ficam em Editar UI. O mapa muda de lugar, não de tamanho."))
	kit.Note(page, 0, -168, T("As janelas do MVSM UI também se arrastam, mesmo com este módulo desligado. O cadeado, no topo de cada uma, trava e destrava."))
end
