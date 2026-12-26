-- Abas dos módulos de dia a dia, grupo, talentos, medidor, chat, farm e perfis. Usam as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit
local Toggle, Section, Note, Button, Text, Choice, Stepper, Module = kit.Toggle, kit.Section, kit.Note, kit.Button,
	kit.Text, kit.Choice, kit.Stepper, kit.Module

local function BuildConv(page)
	local T = ns.T
	Module(page, "conv", T("Conveniências"), T("Shift pula a automação da vez"))
	Section(page, 0, -50, T("No vendedor"))
	Toggle(page, "convJunk", 0, -68, T("Vender o lixo"))
	Toggle(page, "convRepair", 270, -68, T("Reparar tudo"))
	Toggle(page, "convGuild", 0, -108, T("Reparar pela guilda"), T("Se faltar, usa o seu ouro"))
	Section(page, 0, -160, T("No mundo"))
	Toggle(page, "convLoot", 0, -178, T("Saque rápido"), T("Com o saque automático ligado"))
	Toggle(page, "convQuest", 270, -178, T("Aceitar e entregar quests"), T("Não escolhe recompensa por você"))
	Toggle(page, "convDuel", 0, -218, T("Recusar duelos"))
	Toggle(page, "convRelease", 270, -218, T("Soltar o espírito em BG"))
end

local function BuildDialogue(page)
	local T, dialogue = ns.T, ns.modules.dialogue
	Module(page, "dialogue", T("Conversa e missões"), T("Janelas de NPC pelo teclado, com letra maior"))
	Toggle(page, "dialogueKeys", 0, -50, T("Usar o teclado"), T("Números respondem, a tecla principal aceita"))
	Text(page, "GameFontHighlight", 270, -56, T("Tecla principal"))
	Choice(page, 380, -52, 150, { { "space", T("Espaço") }, { "enter", "Enter" }, { "interact", T("A de interagir do jogo") } }, "dialogueKey")
	Stepper(page, 0, -100, T("Tamanho da letra das missões"), "dialogueSize", 1, 12, 22, function()
		if ns.Enabled("dialogue") then dialogue.Fonts() end
	end)
	Toggle(page, "dialogueRewards", 270, -96, T("Comparar recompensas"), T("Moeda: melhor venda. Verde: melhor que o seu"))
	Note(page, 0, -150, T("Na entrega, o número marca a recompensa e a tecla principal confirma. Missão que liga o PvP ou cobra ouro só pelo botão."))
	Note(page, 0, -190, T("Ctrl + C copia o texto da missão. Em combate as teclas ficam com o jogo."))
	Note(page, 0, -216, T("Para aceitar e entregar sem ler, há a opção de Conveniências. Segurar Shift abre a missão normalmente."))
end

local function BuildQueue(page)
	local T = ns.T
	Module(page, "queue", T("Fila de PvP"), T("Espera e contagem para aceitar"), nil, function() ns.modules.queue.Test() end)
	Toggle(page, "queueTime", 0, -44, T("Tempo de espera na tela"))
	Toggle(page, "queueSound", 270, -44, T("Som ao abrir e perto do fim"))
	-- o BGE aparece mesmo desligado: aí o botão liga o addon e recarrega
	Section(page, 0, -100, "MVSM BGE")
	Note(page, 0, -118, T("Os inimigos do campo de batalha em quadros, com alvo por clique."))
	if SlashCmdList.BattleGroundEnemies then
		Button(page, T("ABRIR BGE"), 150, function() SlashCmdList.BattleGroundEnemies("") end):SetPoint("TOPLEFT", 0, -146)
	elseif C_AddOns.DoesAddOnExist("MVSM-UI_BGE") then
		Button(page, T("ATIVAR BGE"), 150, function()
			if InCombatLockdown() then return end
			C_AddOns.EnableAddOn("MVSM-UI_BGE")
			ns.modules.unlock.AskReload()
		end):SetPoint("TOPLEFT", 0, -146)
	end
	Note(page, 0, -210, T("Posições: Editar UI, no topo da janela."))
end

local function BuildTalents(page)
	local T = ns.T
	local talents = ns.modules.talents
	Module(page, "talents", T("Talentos"), T("Conjunto principal e secundário por lugar"))
	Toggle(page, "talentRemind", 270, 0, T("Lembrar os talentos do lugar"))
	local content
	page.Refresh = function()
		if content then content:Hide() end -- a lista muda pouco: é refeita ao abrir a aba
		content = CreateFrame("Frame", nil, page)
		content:SetAllPoints()
		local list, active, y = talents.List(), talents.Active(), -68
		Section(content, 0, -50, T("Seus talentos"))
		for _, entry in ipairs(list) do
			Text(content, "GameFontHighlight", 0, y - 6, (entry[1] == active and "|cff66ff66> |r" or "") .. entry[2])
			if entry[1] ~= active then
				Button(content, T("Trocar"), 90, function() talents.Apply(entry[1]) end):SetPoint("TOPLEFT", 260, y)
			end
			y = y - 28
		end
		if #list < 2 then
			Note(content, 0, y - 4, T("O segundo conjunto é liberado no nível 40. Com ele, dá para escolher aqui qual usar em cada lugar."))
			return
		end
		Section(content, 0, y - 10, T("Qual usar em cada lugar"))
		y = y - 30
		local choices = { { 0, T("Não lembrar") } }
		for _, entry in ipairs(list) do choices[#choices + 1] = entry end
		for _, place in ipairs(talents.PLACES) do
			Text(content, "GameFontHighlight", 0, y - 6, T(place[2]))
			kit.Dropdown(content, 210, y, 220, choices, function() return talents.Use(place[1]) end,
				function(group) talents.SetUse(place[1], group) end)
			y = y - 32
		end
		Note(content, 0, y - 10, T("Ao entrar no lugar com o outro conjunto ativo, aparece um aviso com o botão de trocar. A troca leva o tempo de conjuração do jogo."))
	end
end

--- Caixa de texto de uma linha.
local function Input(page, y, width)
	local box = ns.Flat(CreateFrame("EditBox", nil, page, "InputBoxTemplate"), "input")
	box:SetSize(width, 22)
	box:SetPoint("TOPLEFT", 6, y)
	box:SetAutoFocus(false)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	return box
end

local function BuildParty(page)
	local T = ns.T
	Module(page, "party", T("Ordem do grupo"), T("Nos frames do próprio jogo"))
	Text(page, "GameFontHighlight", 0, -56, T("Você fica"))
	Choice(page, 170, -50, 200, { { "game", T("Como o jogo põe") }, { "top", T("Em cima") }, { "middle", T("No meio") }, { "bottom", T("Embaixo") } },
		"partyPlace", function() ns.modules.party.Refresh() end)
	Note(page, 0, -88, T("Vale para os frames em estilo de raide. A ordem dos outros (grupo, função ou nome) é do Modo de Edição."))
	Note(page, 0, -132, T("Vale também para os Frames de cura."))
	Note(page, 0, -158, T("Teclas para mirar cada posição: Opções do jogo > Teclas de atalho > MVSM UI."))
end

local function BuildHealFrames(page)
	local T, heal = ns.T, ns.modules.healframes
	Module(page, "healframes", T("Frames de cura"), T("Grupo de até 5, na função de healer"), nil, function() heal.Test() end)
	Toggle(page, "healHideGame", 0, -48, T("Esconder o grupo do jogo"), T("Enquanto estes aparecem"), heal.Refresh)
	Toggle(page, "healAnySpec", 270, -48, T("Usar em qualquer função"), nil, heal.Refresh)
	Toggle(page, "healHots", 0, -88, T("Meus HoTs"))
	Toggle(page, "healDispel", 270, -88, T("O que eu dissipo"), T("Contorno na cor do tipo"))
	Toggle(page, "healSide", 0, -128, T("Lado a lado"), T("Desligado: um embaixo do outro"), heal.Layout)
	Text(page, "GameFontHighlight", 270, -138, T("Texto da vida"))
	Choice(page, 370, -132, 160, { { "percent", T("Porcentagem") }, { "missing", T("Quanto falta") }, { "none", T("Nada") } }, "healText", heal.Layout)
	Stepper(page, 0, -176, T("Largura"), "healWidth", 10, 80, 300, heal.Layout)
	Stepper(page, 0, -206, T("Altura"), "healHeight", 4, 28, 120, heal.Layout)
	Stepper(page, 0, -236, T("Espaço"), "healGap", 1, 0, 40, heal.Layout)
	Stepper(page, 270, -176, T("Ícones das auras"), "healIcon", 2, 10, 40)
	Stepper(page, 270, -206, T("Fora de alcance (%)"), "healFade", 10, 10, 100, heal.Layout)
	Stepper(page, 0, -266, T("Fundo (%)"), "backOpacity", 5, 0, 100, heal.Layout)
	Stepper(page, 270, -236, T("Tamanho da letra"), "fontSize", 1, 8, 24, heal.Layout)
	Note(page, 0, -306, T("Ícones, HoTs e dissipar mudam depois de /reload. Posição: Editar UI. Clique para curar: Click Casting do próprio jogo."))
end

local function BuildLfg(page)
	local T = ns.T
	Module(page, "lfg", T("Filtro de grupos"), T("Painel ao lado da busca de grupos"))
	Note(page, 0, -50, T("Os filtros ficam na própria lista de grupos: idade, vaga para você, healer, tank, classe e jogador sozinho."))
end

local function BuildMeter(page)
	local T = ns.T
	local meter = ns.modules.meter
	Module(page, "meter", T("Medidor de dano"), T("O do jogo, com o seu visual"), T("Mostrar"), function()
		meter.Show()
		page.off:SetShown(not meter.IsOn())
	end)
	Toggle(page, "meterFlat", 0, -50, T("Visual moderno"), T("Desligar vale depois de /reload"), meter.Refresh)
	page.off = Text(page, "GameFontHighlight", 0, -186, T("O medidor do jogo está desligado. Mostrar liga."))
	page.off:SetTextColor(1, 0.6, 0.2)
	page.off:SetShown(not meter.IsOn())
	if meter.Reset() ~= nil then
		local button
		local function Label() button.text:SetText(T("Zerar ao entrar em instância") .. ": " .. (meter.Reset() and T("sim") or T("não"))) end
		button = Button(page, "", 260, function() meter.Reset(not meter.Reset()) Label() end)
		button:SetPoint("TOPLEFT", 0, -98)
		Label()
	end
	Note(page, 0, -138, T("Tamanho, colunas e números: Modo de Edição do jogo. Textura e fonte: Identidade visual."))
end

local function BuildChatBox(page)
	local T = ns.T
	local chat = ns.modules.chatbox
	Module(page, "chatbox", T("Janela de chat"), T("A do jogo, melhorada"))
	Toggle(page, "chatUrl", 0, -50, T("Links clicáveis"), T("Abre pronto para copiar"))
	Toggle(page, "chatCopy", 270, -50, T("Botão de copiar a conversa"))
	Toggle(page, "chatClean", 0, -90, T("Esconder os botões"))
	Toggle(page, "chatNoFade", 270, -90, T("Texto não some"), nil, chat.Refresh)
	Toggle(page, "chatLong", 0, -130, T("Histórico de 1000 linhas"), nil, chat.Refresh)
	Toggle(page, "chatTop", 270, -130, T("Caixa de escrever em cima"), nil, chat.Refresh)
	Stepper(page, 0, -180, T("Letra (0 = do jogo)"), "chatFont", 1, 0, 24, chat.Refresh)
	local button
	local function Label() button.text:SetText(T("Horário nas mensagens") .. ": " .. (chat.Stamp() and T("sim") or T("não"))) end
	button = Button(page, "", 230, function() chat.Stamp(not chat.Stamp()) Label() end)
	button:SetPoint("TOPLEFT", 280, -180)
	Label()
	Toggle(page, "chatShort", 0, -224, T("Nomes curtos de canal"), T("[2] no lugar de [2. Comércio]"), chat.ShortRefresh)
end

local function BuildGold(page)
	local T = ns.T
	local gold = ns.modules.gold
	Module(page, "gold", T("Farm de gold"), T("Sessão, pontos de coleta e rota"), T("Abrir a sessão"), function() gold.Toggle() end)
	Toggle(page, "goldMap", 0, -50, T("Gravar plantas e minérios no mapa"), nil, gold.DrawMap)
	Toggle(page, "goldMini", 270, -50, T("Mostrar os pontos no minimapa"), nil, gold.MiniRefresh)
	Button(page, T("Traçar rota desta zona"), 200, gold.MakeRoute):SetPoint("TOPLEFT", 0, -92)
	Button(page, T("Apagar pontos desta zona"), 200, gold.Clear):SetPoint("TOPLEFT", 210, -92)
	local source = Text(page, "GameFontDisable", 0, -130, "")
	Section(page, 0, -160, T("Últimas sessões"))
	local history = Text(page, "GameFontHighlight", 0, -180, "")
	history:SetWidth(520)
	history:SetSpacing(4)
	page.Refresh = function()
		source:SetText(T("Preços de: %s"):format(gold.Source()))
		history:SetText(gold.History())
	end
end

local function BuildPlatesExtra(page)
	local T = ns.T
	local extra, plates = ns.modules.platesextra, ns.modules.plates
	Section(page, 0, 0, T("Sobre a placa"))
	Toggle(page, "plateTotems", 0, -16, T("Ícone dos totens importantes"), nil, plates.Refresh)
	Toggle(page, "plateClassIcon", 270, -16, T("Ícone de classe do inimigo"), nil, plates.Refresh)
	Toggle(page, "platePointer", 0, -52, T("Seta em cima dos aliados"), nil, plates.Refresh)
	Toggle(page, "platePartyIcon", 270, -52, T("Ícone de classe dos aliados"), nil, plates.Refresh)
	Toggle(page, "plateCast", 0, -88, T("Cast com cor e textura"), T("Cinza: não dá para interromper"), plates.Refresh)
	Toggle(page, "plateFocusColor", 270, -88, T("Cor própria no foco"), nil, plates.Refresh)
	kit.ColorButton(page, 0, -130, T("Cor do cast na placa"), "plateCastColor", plates.Refresh)
	kit.ColorButton(page, 270, -130, T("Cor do foco"), "plateFocusTint", plates.Refresh)
	Stepper(page, 0, -164, T("Tamanho dos ícones"), "plateIconSize", 2, 12, 40, plates.Refresh)
	Stepper(page, 270, -164, T("Lacaios (%)"), "plateMinor", 10, 0, 100, plates.Refresh)
	Section(page, 0, -204, T("AJUSTES DO JOGO (valem na hora)"))
	local y = -222
	for _, entry in ipairs(extra.CHOICES) do
		local name = entry[1]
		if C_CVar.GetCVar(name) ~= nil then
			local choices = {}
			for i, choice in ipairs(entry[3]) do choices[i] = { choice[1], T(choice[2]) } end
			Text(page, "GameFontHighlight", 0, y - 6, T(entry[2]))
			kit.Dropdown(page, 170, y, 180, choices, function() return tostring(tonumber(C_CVar.GetCVar(name))) end,
				function(value) plates.SetCVar(name, value) end)
			y = y - 30
		end
	end
	local shown = 0
	for _, entry in ipairs(extra.BITS) do
		local name, index = entry[1], entry[2]
		if C_CVar.GetCVar(name) ~= nil then
			kit.Switcher(page, T(entry[3]), 260, function() return extra.Bit(name, index) end,
				function() extra.Bit(name, index, not extra.Bit(name, index)) end)
				:SetPoint("TOPLEFT", shown % 2 * 270, y - 6 - math.floor(shown / 2) * 27)
			shown = shown + 1
		end
	end
end

--- Listas de magias das placas.
local function BuildPlateAuras(page)
	local T = ns.T
	local auras = ns.modules.plateauras
	local function List(y, key, title)
		Section(page, 0, y, title)
		local box = CreateFrame("EditBox", nil, page)
		box:SetSize(500, 24)
		box:SetPoint("TOPLEFT", 0, y - 18)
		box:SetFontObject("GameFontHighlight")
		box:SetAutoFocus(false)
		box:SetTextInsets(6, 6, 0, 0)
		local back = box:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(0, 0, 0, 0.45)
		box:SetText(ns.db[key])
		box:SetScript("OnEnterPressed", function()
			ns.db[key] = strtrim(box:GetText() or "")
			auras.Refresh()
			box:ClearFocus()
		end)
		box:SetScript("OnEscapePressed", function() box:SetText(ns.db[key]) box:ClearFocus() end)
	end
	List(0, "plateAuraWatch", T("DESTACAR: IDs das magias (Enter para salvar)"))
	List(-64, "plateAuraHide", T("ESCONDER: IDs das magias (Enter para salvar)"))
	Note(page, 0, -132, T("Vale para debuffs em inimigos. O jogo não deixa filtrar buffs de inimigo por magia."))
	Note(page, 0, -170, T("Ao esconder, desligue Meus debuffs nos inimigos na aba Ícones, para não aparecer duas vezes."))
end

--- Melhoria de itens: onde avisar, função e peso dos atributos.
local function BuildUpgrade(page)
	local T, upgrade = ns.T, ns.modules.upgrade
	Module(page, "upgrade", T("Melhoria de itens"), T("Compara a peça com a que você usa, para a sua função"), T("Testar aviso"), upgrade.Test)
	Toggle(page, "upAlert", 0, -44, T("Avisar ao coletar"), T("Fora de combate e de partidas"))
	Toggle(page, "upTooltip", 270, -44, T("Comparar no tooltip"))
	Toggle(page, "upBags", 0, -84, T("Seta nas bolsas e no banco"), nil, upgrade.Refresh)
	Text(page, "GameFontHighlight", 270, -94, T("Função"))
	kit.Dropdown(page, 340, -88, 190, upgrade.Choices(), upgrade.Role, function(role)
		upgrade.SetRole(role)
		page.Refresh()
	end)
	Section(page, 0, -130, T("Peso de cada atributo"))
	local rows = {}
	for i, stat in ipairs(upgrade.STATS) do
		local key, step = stat[1], stat[1] == "armor" and 0.005 or 0.05
		local x, y = (i - 1) % 2 * 270, -148 - math.floor((i - 1) / 2) * 27
		Text(page, "GameFontHighlight", x, y - 6, T(stat[2]))
		local value = Text(page, "GameFontNormal", x + 190, y - 6, "")
		local function Step(by)
			upgrade.SetWeight(key, (upgrade.Weights()[key] or 0) + by)
			page.Refresh()
		end
		Button(page, "-", 24, function() Step(-step) end):SetPoint("TOPLEFT", x + 156, y)
		Button(page, "+", 24, function() Step(step) end):SetPoint("TOPLEFT", x + 232, y)
		rows[key] = value
	end
	local source = Text(page, "GameFontDisable", 0, -374, "")
	source:SetWidth(530)
	Section(page, 0, -410, T("Colar pesos"))
	local paste = Input(page, -428, 300)
	local function Apply()
		if not upgrade.Paste(paste:GetText()) then return ns.Print(T("não entendi. Exemplo: Strength=2, Agility=1.4, HitRating=2.")) end
		paste:SetText("")
		paste:ClearFocus()
		page.Refresh()
	end
	paste:SetScript("OnEnterPressed", Apply)
	Button(page, T("Aplicar"), 80, Apply):SetPoint("TOPLEFT", 316, -427)
	Button(page, T("Voltar ao padrão"), 130, function() upgrade.Default() page.Refresh() end):SetPoint("TOPLEFT", 402, -427)
	Note(page, 0, -462, T("Os pesos são estimativa, com o atributo principal valendo 1. Não é simulação: efeito de berloque, velocidade da arma e bônus de conjunto ficam de fora."))
	page.Refresh = function()
		local weights, own = upgrade.Weights()
		for key, value in pairs(rows) do value:SetText((key == "armor" and "%.3f" or "%.2f"):format(weights[key] or 0)) end
		source:SetText(own and T("Pesos seus.") or T("Ponto de partida estimado para a função. Ajuste ou cole os seus."))
	end
	page.Refresh()
end

local function BuildProfiles(page)
	local T = ns.T
	local profiles = ns.modules.profiles
	Note(page, 0, 0, T("Um clique acerta o jogo e o MVSM UI e recarrega a interface. O que você tinha fica guardado."))
	Button(page, T("Aplicar perfil de DPS"), 170, function() profiles.Apply("dps") end):SetPoint("TOPLEFT", 0, -44)
	Button(page, T("Aplicar perfil de healer"), 170, function() profiles.Apply("healer") end):SetPoint("TOPLEFT", 178, -44)
	Button(page, T("Tanque (PvE)"), 170, function() profiles.Apply("tank") end):SetPoint("TOPLEFT", 356, -44)
	Button(page, T("Voltar ao que era"), 170, function() profiles.Restore() end):SetPoint("TOPLEFT", 0, -76)
	local state = Text(page, "GameFontNormal", 210, -82, "")
	Section(page, 0, -118, T("O que muda no jogo"))
	local list = Text(page, "GameFontHighlight", 0, -138, profiles.Describe())
	list:SetWidth(520)
	list:SetSpacing(4)
	page.Refresh = function()
		state:SetText(T("Perfil atual: %s"):format(ns.db.profile and ({ dps = "DPS", healer = "Healer", tank = T("Tanque") })[ns.db.profile] or T("nenhum")))
	end
end

local function BuildGraphics(page)
	local T, graphics = ns.T, ns.modules.graphics
	local state, list
	local function Use(profile)
		if not ns.Enabled("graphics") then return ns.Print(T("ligue o módulo de gráficos primeiro.")) end
		graphics.Apply(profile)
		page.Refresh()
	end
	Module(page, "graphics", T("Gráficos por local"), T("Troca as opções pesadas e devolve as suas"))
	Section(page, 0, -46, T("Trocar agora"))
	for i, entry in ipairs(graphics.PROFILES) do
		Button(page, T(entry[2]), 120, function() Use(entry[1]) end):SetPoint("TOPLEFT", (i - 1) * 128, -64)
	end
	Button(page, T("Voltar aos meus"), 140, function() Use("own") end):SetPoint("TOPLEFT", 384, -64)
	state = Text(page, "GameFontNormal", 0, -96, "")
	Section(page, 0, -122, T("Trocar sozinho ao entrar"))
	local choices = { { "none", T("Não mexer") }, { "own", T("Os meus ajustes") } }
	for _, entry in ipairs(graphics.PROFILES) do choices[#choices + 1] = { entry[1], T(entry[2]) } end
	local drops = {}
	for i, place in ipairs(graphics.PLACES) do
		local x, y = (i - 1) % 2 * 270, -140 - math.floor((i - 1) / 2) * 30
		Text(page, "GameFontHighlight", x, y - 6, T(place[2]))
		drops[i] = kit.Dropdown(page, x + 116, y, 140, choices, function() return ns.db.gfxPlaces[place[1]] or "none" end, function(value)
			graphics.SetPlace(place[1], value)
			page.Refresh()
		end)
	end
	Button(page, T("Usar a sugestão: leve em BG e dungeon, os meus no resto"), 400, function()
		graphics.Suggest()
		for _, drop in ipairs(drops) do drop:GenerateMenu() end
		page.Refresh()
	end):SetPoint("TOPLEFT", 0, -234)
	Section(page, 0, -270, T("O que muda, em níveis"))
	list = Text(page, "GameFontHighlightSmall", 0, -288, "")
	list:SetWidth(530)
	list:SetSpacing(3)
	page.Refresh = function()
		state:SetText(T("Em uso: %s"):format(graphics.Name(ns.db.gfxActive)))
		list:SetText(graphics.Describe())
	end
end

local function BuildWeekly(page)
	local T = ns.T
	Module(page, "weekly", T("Personagens"), T("Nível, posto de PvP, Honor e ouro de todos"), T("Abrir o painel"),
		function() ns.modules.weekly.Toggle() end)
	Note(page, 0, -50, T("Cada personagem precisa logar uma vez. Os outros aparecem como estavam na última vez."))
	Note(page, 0, -76, T("Também por /mvsm chars. Posição: Editar UI."))
end

local function BuildGoldBank(page)
	local T, bank = ns.T, ns.modules.goldbank
	Module(page, "goldbank", T("Ouro alvo"), T("Guarda ou saca do Banco da Brigada"))
	local mine, all
	--- Caixa de valor: Enter ou o botão grava; vazio desliga.
	local function Value(y, label, save)
		Text(page, "GameFontHighlight", 0, y - 6, label)
		local box
		local function Commit()
			local value = bank.Read(box:GetText())
			if value == nil then return ns.Print(T("digite um valor em ouro, só com números, até %d."):format(bank.MAX)) end
			save(value)
			box:ClearFocus()
			page.Refresh()
		end
		box = kit.Input(page, 200, y, 120, Commit)
		Button(page, T("Guardar"), 90, Commit):SetPoint("TOPLEFT", 330, y)
		return box
	end
	Section(page, 0, -50, T("Quanto ouro deixar na bolsa"))
	mine = Value(-70, T("Este personagem"), bank.SetMine)
	all = Value(-102, T("Os outros, sem valor próprio"), function(value) ns.db.goldTargetAll = value end)
	Text(page, "GameFontHighlight", 0, -140, T("O que fazer"))
	local modes = {}
	for i, mode in ipairs(bank.MODES) do modes[i] = { mode[1], T(mode[2]) } end
	Choice(page, 200, -134, 160, modes, "goldbankMode")
	Note(page, 0, -176, T("Age uma vez a cada vez que você abre o banco. Vazio: não mexe. Segure Shift ao abrir para pular."))
	page.Refresh = function()
		local own = ns.db.goldTargets[ns.Me()]
		mine:SetText(own and tostring(own) or "")
		all:SetText(ns.db.goldTargetAll and tostring(ns.db.goldTargetAll) or "")
	end
end

--- Páginas deste arquivo, por nome; a Options.lua decide em que grupo cada uma entra.
function options.Extra()
	local T = ns.T
	return {
		profiles = { T("DPS, healer e tanque"), BuildProfiles },
		graphics = { T("Gráficos"), BuildGraphics, "graphics" },
		weekly = { T("Personagens"), BuildWeekly, "weekly" },
		goldbank = { T("Ouro alvo"), BuildGoldBank, "goldbank" },
		conv = { T("Conveniências"), BuildConv, "conv" },
		dialogue = { T("Conversa e missões"), BuildDialogue, "dialogue" },
		queue = { T("Fila e BGE"), BuildQueue, "queue" },
		talents = { T("Talentos"), BuildTalents, "talents" },
		party = { T("Ordem do grupo"), BuildParty, "party" },
		healframes = { T("Frames de cura"), BuildHealFrames, "healframes" },
		lfg = { T("Filtro de grupos"), BuildLfg, "lfg" },
		plates = { T("Ícones"), BuildPlatesExtra },
		plateauras = { T("Auras por magia"), BuildPlateAuras, "plates" },
		upgrade = { T("Melhoria de itens"), BuildUpgrade, "upgrade" },
		meter = { T("Medidor de dano"), BuildMeter, "meter" },
		chatbox = { T("Janela de chat"), BuildChatBox, "chatbox" },
		gold = { T("Farm de gold"), BuildGold, "gold" },
		guide = { T("Guia"), options.BuildGuide, "guide" },
		barsets = { T("Copiar perfil"), options.BuildBarSets, "barsets" },
		kills = { T("Abates e crítico"), options.BuildKills, "kills" },
		barcolor = { T("Cores"), options.BuildBarColors, "barcolor" },
		resource = { T("Recurso"), options.BuildResource, "resource" },
		ring = { T("Cursor"), options.BuildRing, "ring" },
		travel = { T("Viagem rápida"), options.BuildTravel, "travel" },
		reputation = { T("Reputação"), options.BuildReputation, "reputation" },
	}
end
