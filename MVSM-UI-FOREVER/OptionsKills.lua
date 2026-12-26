-- Aba Abates: sequência de golpes finais em jogadores e aviso de crítico. Usa as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

function options.BuildKills(page)
	local T, kills, crit = ns.T, ns.modules.kills, ns.modules.crit
	local count = 0
	kit.Module(page, "kills", T("Sequência de abates"), T("Double Kill, Triple Kill, Multi Kill, Monster Kill"), nil, function()
		count = count % #kills.NAMES + 1 -- cada clique mostra o próximo
		kills.Announce(count)
	end)
	kit.Toggle(page, "killPop", 0, -46, T("Estouro na tela"), T("Ao lado do personagem, por 1 segundo"))
	kit.Toggle(page, "killSound", 270, -46, T("Voz do locutor"))
	kit.Toggle(page, "killFast", 0, -88, T("Contar só abates seguidos"), T("Até 15 segundos entre um e outro"))
	kit.Note(page, 0, -132, T("Conta o seu golpe final em jogadores, no mundo aberto e no campo de batalha. A sequência volta a zero quando você morre ou muda de mapa."))
	kit.Note(page, 0, -166, T("No campo de batalha o jogo esconde quem matou: o addon olha a sua estatística de golpes finais."))

	kit.Section(page, 0, -216, T("Crítico"))
	kit.Toggle(page, "crit", 0, -236, T("Animação e som de crítico"), T("Desligado: nada aparece nem toca"))
	kit.Button(page, T("Testar"), 150, crit.Show):SetPoint("TOPRIGHT", 0, -240)
	kit.Toggle(page, "critPop", 0, -282, T("Animação na tela"), T("Desligada: fica só o som"))
	kit.Toggle(page, "critHeal", 270, -282, T("Também nas curas"), T("Crítico no aliado que está no alvo"))
	kit.Text(page, "GameFontHighlight", 0, -334, T("Som"))
	kit.Choice(page, 142, -328, 160, { { "voice", T("Grito") }, { "hit", T("Só o impacto") }, { "none", T("Sem som") } }, "critSound")
	kit.Stepper(page, 0, -366, T("Pausa entre avisos (s)"), "critGap", 1, 1, 30)
	kit.Note(page, 0, -408, T("Vale para o seu alvo. O jogo diz que ele levou um crítico, mas não de quem: em grupo, só conta o que chega até 1 segundo depois de uma magia sua. Pode escapar algum seu ou entrar um de um aliado."))
end
