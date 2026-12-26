-- Aba Abates: sequência de golpes finais em jogadores. Usa as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

function options.BuildKills(page)
	local T, kills = ns.T, ns.modules.kills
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

end
