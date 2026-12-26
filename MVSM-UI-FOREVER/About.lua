-- Página Sobre: a ideia do projeto, quem fez, o que há na versão e os créditos.
-- Versão nova = uma entrada no topo de M.NEWS, com os textos em inglês na Locale.lua, e o CHANGELOG.md, que o
-- CurseForge mostra em cada arquivo.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

local M = {}
ns.modules.about = M

M.URL = "https://github.com/viniciusmauri/MVSM-UI-FOREVER"

M.IDEA = {
	"Um addon só para jogar o Forever, no lugar de uma pasta cheia deles. PvP em campo de batalha, frames de cura, bolsas, leilões, guias e mapa ficam na mesma janela e com o mesmo visual.",
	"Cada função é um módulo que você liga e desliga. O addon veste as telas do próprio jogo, sempre que dá, em vez de abrir outras por cima, e um módulo para sozinho quando outro addon conhecido já faz o mesmo.",
}

M.NEWS = {
	{ "1.6.2", {
		"O aviso de crítico na tela e o grito foram retirados do addon. A sequência de abates continua.",
	} },
	{ "1.6.1", {
		"Recarregar agora voltou a funcionar: o jogo bloqueava o recarregar pedido pelo addon.",
	} },
	{ "1.6.0", {
		"Guia de level refeito: rota numerada a partir de onde você está, por distância, XP, entregas e campanha, com as próximas missões da mesma história logo abaixo.",
		"O guia começa ao aceitar uma missão, e a seta passa sozinha ao próximo passo quando você completa ou entrega. Se você marcar outra missão, ele espera.",
		"Aba Zonas no guia: as zonas do continente com nível, história e missões para pegar. Quando a zona acaba, o guia aponta a próxima.",
	} },
	{ "1.5.1", {
		"As molduras do MVSM UI (Tinta, Quadrinho, Metal, Ouro, Pedra, Neon, Cantos, Espinhos e Aliança) agora também nas barras: aba Frames, opção Moldura, em meu frame, alvo, foco, party e raid. A do retrato se escolhe na mesma aba.",
		"Moldura nova, Aliança: azul com frisos de ouro. Serve às barras, janelas, retratos e minimapa.",
		"Letras dos frames mais legíveis, com contorno, sombra e tamanho maior. A aba Frames > Letras muda fonte, contorno, tamanho e o quanto a barra escurece atrás delas.",
		"Barra de recurso: a vida usa a cor da sua classe, e um botão põe a barra no centro, embaixo do personagem. Quem nunca a moveu recebe a pergunta ao entrar.",
		"Animação de crítico: a chave que desliga tudo e a que tira só a animação ficaram com nome claro, em PvP > Abates e crítico.",
	} },
	{ "1.5.0", {
		"Aba Frames em Interface: tamanho e estilo do seu frame, alvo, foco, party e raid, tudo no mesmo lugar.",
		"Alvo e foco têm barras próprias como as suas, com botão para deixar igual ao seu frame. Quem já usava o Meu frame ganha os dois assim. A opção Vida grande no alvo e foco virou isto.",
		"Party e raid do jogo aceitam de 72 × 36 a 144 × 72, limite do próprio jogo. Para o grupo, os quadros do MVSM UI vão de 80 × 28 a 300 × 120.",
		"Nome com sobrenome nos frames, nas nameplates e no cast do grupo: antes aparecia só o primeiro nome.",
	} },
	{ "1.4.0", {
		"Sequência de abates: Double Kill, Triple Kill, Multi Kill e Monster Kill quando o golpe final em um jogador é seu, com estouro na tela e locutor. Fica em PvP, aba Abates.",
		"Aviso de crítico no estilo gibi, com um grito. Dá para tirar o som, o estouro ou o aviso inteiro na mesma aba.",
	} },
	{ "1.3.2", {
		"Segundos do cooldown nos botões das barras: a opção do próprio jogo agora vem ligada. Para desligar: Options > Action Bars > Show Numbers for Cooldowns.",
		"Opções do jogo: a prévia do quadro de raide tem espaço próprio, sem as linhas passando por trás dela.",
	} },
	{ "1.3.1", {
		"Meu frame, em Interface: barras de vida e recurso do seu retrato no tamanho que você quiser, puxando o canto na tela, com escolha de moldura, cor, texto e retrato.",
		"O guia abre sozinho quando você aceita uma missão. Em combate, espera a luta acabar; dá para desligar na aba Guia.",
		"Molduras também no minimapa: os oito desenhos, em Interface moderna > Moldura do minimapa.",
		"Correção dos erros de ação bloqueada e de vida dos frames em combate: menu do jogo, dicas e tela do personagem não são mais tocados pelo código do addon.",
		"Clicar na honra ou nas moedas da barra de informações abre a tela do personagem, não mais direto a aba de moedas.",
	} },
	{ "1.3.0", {
		"Copiar perfil: cada personagem tem um perfil por conjunto de talentos que se salva sozinho, e um clique copia a interface inteira, com barras, teclas e macros, em outro. As mudanças valem só para ele ou para a conta.",
		"Barra de recurso da classe, a do próprio jogo com o visual do addon.",
		"Botões das barras mudam de cor fora de alcance ou sem recurso.",
		"Anel no cursor com o global cooldown e a sua conjuração.",
		"Patches do jogo (/mvsm patch): o que mudou no Forever desde o lançamento, com o PvP e as classes primeiro.",
		"Barra de informações: aviso de sussurro novo, que abre a conversa com um clique.",
		"Gráficos por local: a sugestão agora usa o perfil leve também em dungeon.",
		"Página Sobre (/mvsm sobre) e menu novo Barras de ação, com tudo o que é das barras.",
	} },
	{ "1.2.1", {
		"Receita de pacote para a publicação automática no CurseForge.",
	} },
	{ "1.2.0", {
		"Textura de fundo das janelas, com 20 desenhos próprios, e 8 molduras para janelas e retratos.",
		"Cada linha de lista em um bloco com contorno e menu da esquerda com cor própria.",
		"Nomes curtos de canal no chat.",
	} },
	{ "1.1.0", {
		"Porte dos módulos do MVSM UI do Retail que existem no Forever: leilões, guia, farm, viagem rápida, reputação, frames de cura, melhoria de itens, temas e mais.",
	} },
}

M.CREDITS = {
	"MVSM UI Waypoint: cópia do WaypointUI 1.7.7, de AdaptiveX (GPLv3).",
	"MVSM UI Battleground: cópia do BattleGroundEnemiesFixed 12.1.7.3, de RBGDEV (GPL v2/v3), baseado no BattleGroundEnemies, de Bullsei.",
	"Bibliotecas: LibStub, CallbackHandler-1.0 (Ace3) e LibSharedMedia-3.0 (Elkano). As licenças delas e das fontes estão nas pastas Libs e Fonts.",
	"O MVSM UI Forever é software livre, sob a licença GPLv3.",
	"Voz do locutor: Flite, da Carnegie Mellon University (licença livre, na pasta Announcer).",
}

--- Versão instalada, lida do .toc.
function M.Version()
	return C_AddOns.GetAddOnMetadata("MVSM-UI-FOREVER", "Version") or "?"
end

--- Campo com um endereço: o jogo não abre links, então é para copiar.
function M.Address(page, y, url)
	local box
	box = kit.Input(page, 0, y, 330, function() box:ClearFocus() end)
	box:SetText(url)
	box:SetScript("OnEditFocusGained", function() box:HighlightText() end)
	box:SetScript("OnTextChanged", function(_, typed)
		if typed then
			box:SetText(url)
			box:HighlightText()
		end
	end)
	kit.Text(page, "GameFontDisable", 342, y - 6, ns.T("Clique e use Ctrl + C"))
end

--- Pilha de títulos e textos numa área de rolagem. Cada texto fica embaixo do anterior: a altura muda com
-- a fonte e o idioma. Devolve Title(texto), Lines(lista, com marcador) e Fit(), que acerta a altura.
function M.Stack(content)
	local last, left
	local rows = {}
	local function Add(text, gap, indent)
		text:ClearAllPoints()
		if last then
			text:SetPoint("TOPLEFT", last, "BOTTOMLEFT", indent - left, -gap)
		else
			text:SetPoint("TOPLEFT", indent, 0)
		end
		last, left = text, indent
		rows[#rows + 1] = { text, gap }
	end
	local function Title(label)
		local text = kit.Text(content, "GameFontNormalSmall", 0, 0, label)
		ns.modules.backdrop.Title(text, 0.85)
		Add(text, 18, 0)
	end
	local function Lines(list, bullet)
		for _, line in ipairs(list) do
			local text = kit.Text(content, "GameFontHighlight", 0, 0, ns.T(line))
			text:SetWidth(bullet and 486 or 500)
			Add(text, 7, bullet and 14 or 0)
			if bullet then
				local dot = content:CreateTexture(nil, "ARTWORK")
				dot:SetSize(4, 4)
				dot:SetPoint("TOPLEFT", text, "TOPLEFT", -12, -5)
				local c = ns.modules.style.Accent()
				dot:SetColorTexture(c.r, c.g, c.b)
			end
		end
	end
	local function Fit()
		local height = 8
		for _, row in ipairs(rows) do height = height + row[1]:GetStringHeight() + row[2] end
		content:SetHeight(height)
	end
	return Title, Lines, Fit
end

function options.BuildAbout(page)
	local T = ns.T
	kit.Text(page, "GameFontHighlight", 0, 0, T("Desenvolvido por Mauri (viniciusmauri)"))
	kit.Text(page, "GameFontDisable", 0, -20, T("Versão %s, para o WoW Forever"):format(M.Version()))
	M.Address(page, -44, M.URL)

	local Title, Lines, Fit = M.Stack(kit.Scroll(page, 0, -84, 506, 506))
	Title(T("A IDEIA DO PROJETO"))
	Lines(M.IDEA)
	for _, version in ipairs(M.NEWS) do
		Title(T("O QUE HÁ NA %s"):format(version[1]))
		Lines(version[2], true)
	end
	Title(T("CRÉDITOS"))
	Lines(M.CREDITS)
	page.Refresh = Fit
end
