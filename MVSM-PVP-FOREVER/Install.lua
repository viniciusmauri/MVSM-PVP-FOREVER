-- Menu de instalação: até a pessoa aplicar, /mvsm abre a escolha de módulos; depois, só pelo botão ou /mvsm install.
local _, ns = ...

local M = {}
ns.modules.install = M

M.list = {
	{ "frames", "Frames de arena", "Vida, spec, cast e trinket" },
	{ "healer", "Healer fora de alcance", "Texto no meio da tela" },
	{ "voice", "Avisos por voz", "Fala os buffs dos inimigos" },
	{ "debuffs", "Debuffs grandes", "CC em ícone grande" },
	{ "dr", "DR da arena", "Diminishing returns nas placas" },
	{ "plates", "Nameplates", "Texto, número e alvo" },
	{ "tab", "Tab só em jogadores", "Em arena, BG e combate PvP" },
	{ "pulse", "Aviso de cooldown pronto", "O ícone pisca quando a habilidade volta" },
	{ "log", "Combat log na arena", "Liga ao entrar e desliga ao sair" },
	{ "bars", "Barras de habilidade", "Visibilidade e textos" },
	{ "gameframes", "Retratos do jogo", "Jogador, alvo e foco" },
	{ "style", "Identidade visual", "Vale para a interface toda" },
	{ "modern", "Interface moderna", "Janelas e menu escuros e lisos" },
	{ "combattext", "Texto de combate", "Fonte e números de dano e cura" },
	{ "infobar", "Barra de informações", "Topo ou rodapé da tela" },
	{ "character", "Atributos do personagem", "Painel ao lado da janela" },
	{ "bags", "Bolsas e inventário", "Itens e ouro de todos os personagens" },
	{ "chat", "Mensagens", "Guarda os sussurros por conversa" },
	{ "friends", "Grupos de amigos", "Mesmos grupos do FriendGroups" },
	{ "way", "Waypoints", "/way, seta e locais salvos" },
	{ "minimap", "Botão no minimapa", "Abre as opções do MVSM" },
	{ "bag", "Ícones do minimapa juntos", "Recolhe os botões dos addons" },
	{ "addonlist", "Lista de addons organizada", "Ligados em cima, sem categorias" },
	{ "wardrobe", "Conjuntos de transmog", "Botão em Coleções e no transmog" },
	{ "bugs", "Erros de addons", "Coletor e janela de erros" },
}

-- Pacotes copiados: são addons à parte, ligados e desligados pela lista do jogo.
M.companions = {
	{ "MVSM-PVP_Waypoint", "Waypoint UI", "Marcador no mundo (autor: AdaptiveX)" },
	{ "MVSM-PVP_BGE", "BattleGroundEnemies", "Inimigos em BG e arena (autor: RBGDEV)" },
}

local window, boxes

local function Button(parent, label, width, x, onClick)
	local button = ns.ClassButton(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"))
	button:SetSize(width, 24)
	button:SetPoint("BOTTOMLEFT", x, 14)
	button:SetText(label)
	button:SetScript("OnClick", onClick)
	return button
end

--- Grava as escolhas e recarrega a interface.
function M.Apply()
	for _, box in ipairs(boxes) do
		local on = box:GetChecked() and true or false
		if box.companion then
			if on then C_AddOns.EnableAddOn(box.key) else C_AddOns.DisableAddOn(box.key) end
		else
			ns.db[box.key] = on
		end
	end
	ns.db.configured = true
	C_UI.Reload()
end

--- Monta a janela uma vez.
local function Create()
	local T = ns.T
	window = CreateFrame("Frame", "MVSMPVPInstall", UIParent)
	ns.Skin(window)
	CreateFrame("Button", nil, window, "UIPanelCloseButton"):SetPoint("TOPRIGHT", -4, -4)
	window:SetPoint("CENTER")
	window:SetFrameStrata("FULLSCREEN_DIALOG")
	window:EnableMouse(true)
	window:Hide()
	table.insert(UISpecialFrames, "MVSMPVPInstall")
	local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	ns.ClassText(title)
	title:SetPoint("TOP", 0, -16)
	title:SetFont("Fonts\\MORPHEUS.TTF", 20, "")
	title:SetText(T("MVSM-PVP-FOREVER: escolha os módulos"))

	local entries = {}
	for _, m in ipairs(M.list) do entries[#entries + 1] = { key = m[1], label = m[2], text = m[3] } end
	for _, m in ipairs(M.companions) do
		if C_AddOns.DoesAddOnExist(m[1]) then
			entries[#entries + 1] = { key = m[1], label = m[2], text = m[3], companion = true }
		end
	end

	boxes = {}
	local rows = math.ceil(#entries / 2)
	window:SetSize(640, 106 + rows * 36)
	for i, entry in ipairs(entries) do
		local box = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
		box:SetSize(24, 24)
		box:SetPoint("TOPLEFT", 16 + math.floor((i - 1) / rows) * 312, -48 - ((i - 1) % rows) * 36)
		box.key, box.companion = entry.key, entry.companion
		if entry.companion then
			box:SetChecked(C_AddOns.GetAddOnEnableState(entry.key, UnitGUID("player")) > 0)
		else
			box:SetChecked(ns.db[entry.key] and true or false)
		end
		local name = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		name:SetPoint("TOPLEFT", box, "TOPRIGHT", 4, -1)
		name:SetText(T(entry.label))
		local note = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		note:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -1)
		local original = not entry.companion and ns.Blocked(entry.key)
		note:SetText(original and T("Parado enquanto %s estiver ativo"):format(original) or T(entry.text))
		boxes[i] = box
	end

	local function All(value)
		for _, box in ipairs(boxes) do box:SetChecked(value) end
	end
	Button(window, T("Marcar tudo"), 130, 16, function() All(true) end)
	Button(window, T("Desmarcar tudo"), 130, 152, function() All(false) end)
	Button(window, T("Aplicar (recarregar)"), 180, 444, M.Apply)
end

--- Abre o menu (fora de combate: os pacotes e o reload não funcionam nele).
function M.Open()
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para abrir a instalação.")) end
	if not window then Create() end
	window:Show()
end

--- /mvsm e o botão do minimapa: a escolha de módulos até aplicar uma vez, depois a janela.
function M.Main()
	if ns.db.configured then ns.modules.options.Toggle() else M.Open() end
end

--- Botão "MVSM-PVP-FOREVER" no Menu do Jogo (Esc). É um botão próprio, fora da lista do jogo, para não
-- contaminar os botões protegidos (Sair, Modo de edição).
function M.Init()
	if not (GameMenuFrame and GameMenuFrame.Layout) then return end
	local button = CreateFrame("Button", "MVSMPVPGameMenuButton", GameMenuFrame, "MainMenuFrameButtonTemplate")
	button.ignoreInLayout = true
	button:SetPoint("BOTTOM", 0, 30)
	button:SetText("MVSM-PVP-FOREVER")
	-- o botão do jogo é vermelho: tira a cor e pinta de azul para destacar
	for _, part in ipairs({ button.Left, button.Center, button.Right, button:GetHighlightTexture() }) do
		part:SetDesaturated(true)
		part:SetVertexColor(0.3, 0.65, 1)
	end
	button:SetScript("OnClick", function()
		HideUIPanel(GameMenuFrame)
		M.Main()
	end)
	-- o jogo refaz o tamanho a cada abertura; o espaço do nosso botão entra depois disso
	hooksecurefunc(GameMenuFrame, "Layout", function(menu)
		menu:SetHeight(menu:GetHeight() + 46)
	end)
end
