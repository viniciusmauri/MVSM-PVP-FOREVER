-- Abas de PvE: guia, viagem e reputação. Usam as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

function options.BuildTravel(page)
	local T, travel = ns.T, ns.modules.travel
	kit.Module(page, "travel", T("Viagem rápida"), T("Pedra de regresso, engenharia, teleportes e portais"), T("Abrir o painel"), function() travel.Toggle() end)
	kit.Note(page, 0, -50, T("Só aparece o que o personagem já tem, com a recarga. Clique para usar, fora de combate. Também por /mvsm viagem."))
end

function options.BuildReputation(page)
	local T, reputation = ns.T, ns.modules.reputation
	kit.Module(page, "reputation", T("Reputação e diárias"), T("Quanto falta em cada facção e o que há para fazer"), T("Abrir o painel"), function() reputation.Toggle() end)
	kit.Toggle(page, "repDone", 0, -50, T("Mostrar as completas"), nil, reputation.Refresh)
	kit.Note(page, 0, -104, T("Quem está mais perto do próximo nível vem primeiro, junto com o seu posto de PvP. Também por /mvsm rep."))
	kit.Note(page, 0, -148, T("Lê a tela de reputação do jogo: um grupo que estiver fechado lá não aparece aqui."))
end

function options.BuildGuide(page)
	local T, guide = ns.T, ns.modules.guide
	kit.Module(page, "guide", T("Guia"), T("Próximo passo de level, profissão e farm"), T("Abrir o guia"), function() guide.Toggle() end)
	kit.Toggle(page, "guideAuto", 0, -50, T("Ir sozinho para o próximo passo"), T("Ao aceitar, completar e entregar missões"))
	kit.Toggle(page, "guideStory", 270, -50, T("Campanha primeiro"), T("Desligado: sempre o mais perto"), guide.Refresh)
	kit.Toggle(page, "guideOpen", 0, -92, T("Abrir ao aceitar uma missão"), T("Fora de combate e de instância"))
	kit.Note(page, 0, -146, T("Level: a ordem é a do caminho: distância a partir de cada parada, XP, entregas e campanha. Mostra as próximas missões da mesma história e leva a outra zona do seu nível quando esta acaba."))
	kit.Note(page, 0, -190, T("Profissão: o que fabricar para subir gastando menos e onde aprender o resto. Farm: o que falta das receitas marcadas e onde você já coletou."))
	kit.Note(page, 0, -234, T("Os passos saem dos dados do próprio jogo, não de um roteiro escrito à mão como o do Zygor. Também por /mvsm guide."))
	kit.Note(page, 0, -278, T("Para mover, arraste a janela. O cadeado, no topo dela, trava e destrava."))
end
