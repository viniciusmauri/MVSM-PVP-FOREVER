-- Modo de edição (no estilo do "Unlock Mode" do EllesmereUI): arraste os elementos do addon sobre uma grade.
-- Posições em pixels a partir do centro da tela. Os elementos do jogo (retratos, barras, minimapa) não são
-- movidos por SetPoint, que contamina o código da Blizzard: a posição vai para um layout "MVSM UI" do
-- Modo de Edição, copiado do atual, que continua intacto.
local _, ns = ...

local M = {}
ns.modules.unlock = M

local SNAP = 10
local LAYOUT = "MVSM UI"
local overlay
local movers = {}
local gameMovers, pending = {}, {} -- elementos do jogo e o que foi arrastado neles, ainda sem gravar

-- frame do jogo e nome na caixa; só entra o que existir e for do Modo de Edição
M.GAME = {
	{ "PlayerFrame", "Retrato do jogador" }, { "TargetFrame", "Alvo" }, { "FocusFrame", "Foco" },
	{ "PartyFrame", "Grupo" }, { "CompactRaidFrameContainer", "Raide" },
	{ "MainActionBar", "Barra 1" }, { "MultiBarBottomLeft", "Barra 2" }, { "MultiBarBottomRight", "Barra 3" },
	{ "MultiBarRight", "Barra 4" }, { "MultiBarLeft", "Barra 5" }, { "PlayerCastingBarFrame", "Barra de cast" },
	{ "MinimapCluster", "Minimapa" }, { "BuffFrame", "Buffs" }, { "DebuffFrame", "Seus debuffs" },
	{ "ObjectiveTrackerFrame", "Objetivos" }, { "MainStatusTrackingBarContainer", "Barra de experiência" },
	{ "SecondaryStatusTrackingBarContainer", "Barra de reputação" }, { "MicroMenuContainer", "Micro menu" },
	{ "BagsBar", "Barra de bolsas" }, { "StanceBar", "Barra de postura" }, { "PetActionBar", "Barra do pet" },
	{ "MultiBar5", "Barra 6" }, { "MultiBar6", "Barra 7" }, { "MultiBar7", "Barra 8" },
}

--- A lista acima e, depois, qualquer outro elemento que o Modo de Edição do jogo conheça.
local function GameList()
	local list, seen = {}, {}
	for _, entry in ipairs(M.GAME) do
		list[#list + 1] = entry
		seen[entry[1]] = true
	end
	for _, frame in ipairs(EditModeManagerFrame.registeredSystemFrames or {}) do
		local name = frame:GetName()
		if name and not seen[name] then
			list[#list + 1] = { name, frame.systemNameString or name }
		end
	end
	return list
end

--- Posição salva como { "CENTER", x, y }, com o valor inicial quando ainda não foi movido.
local function Point(key, x, y)
	local pos = ns.db[key]
	if pos and pos[1] == "CENTER" then return pos[2], pos[3] end
	return x, y
end

--- Reaplica a posição num frame que já existe.
local function Place(name, x, y, scale)
	local frame = _G[name]
	if not frame or InCombatLockdown() then return end
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
end

-- nome, largura, altura, leitura e gravação
M.ELEMENTS = {
	{ "Aviso de cooldown", 64, 64,
		function() return ns.db.pulseX, ns.db.pulseY end,
		function(x, y) ns.db.pulseX, ns.db.pulseY = x, y end },
	{ "Debuff grande", 64, 64,
		function() return ns.db.debuffX, ns.db.debuffY end,
		function(x, y)
			ns.db.debuffX, ns.db.debuffY = x, y
			ns.modules.debuffs.Move()
		end },
	{ "Tempo da fila", 220, 30, function() return ns.db.queueX, ns.db.queueY end,
		function(x, y) ns.db.queueX, ns.db.queueY = x, y ns.modules.queue.Move() end },
	{ "Sessão de farm", 210, 150, function() return ns.db.goldX, ns.db.goldY end,
		function(x, y) ns.db.goldX, ns.db.goldY = x, y ns.modules.gold.Move() end },
	{ "Seta do waypoint", 56, 56,
		function() return Point("arrowPos", 0, UIParent:GetHeight() / 2 - 168) end,
		function(x, y)
			ns.db.arrowPos = { "CENTER", x, y }
			Place("MVSMPVPArrow", x, y, 1)
		end },
	{ "Coordenadas", 100, 20,
		function() return Point("coordsPos", 0, UIParent:GetHeight() / 2 - 32) end,
		function(x, y)
			ns.db.coordsPos = { "CENTER", x, y }
			Place("MVSMPVPCoords", x, y, 1)
		end },
}

--- Layouts do Modo de Edição na ordem do jogo: os dois prontos e depois os seus.
local function Layouts()
	local info = C_EditMode.GetLayouts()
	local all = EditModePresetLayoutManager:GetCopyOfPresetLayouts()
	local presets = #all
	for _, layout in ipairs(info.layouts) do all[#all + 1] = layout end
	info.layouts = all
	return info, presets
end

local function Find(layouts, name)
	for i, layout in ipairs(layouts) do
		if layout.layoutName == name then return i end
	end
end

--- Layouts do jogo e a posição do MVSM UI entre eles, criado a partir do atual se preciso. nil se não couber.
local function Own()
	local info, presets = Layouts()
	local index = Find(info.layouts, LAYOUT)
	local active = info.layouts[info.activeLayout]
	if active and active.layoutName ~= LAYOUT then ns.db.uiPrevious = active.layoutName end
	if not index then
		local own, last = 0, presets
		for i, layout in ipairs(info.layouts) do
			if layout.layoutType == Enum.EditModeLayoutType.Account then own, last = own + 1, i end
		end
		if own >= Constants.EditModeConsts.EditModeMaxLayoutsPerType then
			ns.Print(ns.T("você já tem o máximo de layouts no Modo de Edição; apague um e tente de novo."))
			return
		end
		local layout = CopyTable(active)
		layout.layoutName, layout.layoutType, index = LAYOUT, Enum.EditModeLayoutType.Account, last + 1
		table.insert(info.layouts, index, layout)
	end
	return info, index
end

--- Peça do layout que corresponde a um frame do jogo.
local function System(info, index, frame)
	for _, system in ipairs(info.layouts[index].systems) do
		if system.system == frame.system and system.systemIndex == frame.systemIndex then return system end
	end
end

local function Activate(info, index)
	info.activeLayout = index
	C_EditMode.SaveLayouts(info)
	C_EditMode.SetActiveLayout(index)
	return true
end

--- Grava o que foi arrastado no layout MVSM UI (cria a partir do atual) e o ativa. true se gravou.
function M.SaveGame()
	if InCombatLockdown() or not next(pending) then return end
	local info, index = Own()
	if not info then return end
	for name, pos in pairs(pending) do
		local frame = _G[name]
		local system = System(info, index, frame)
		if system then
			-- o deslocamento é medido na escala do próprio frame
			local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
			system.isInDefaultPosition = false
			system.anchorInfo = { point = "CENTER", relativeTo = "UIParent", relativePoint = "CENTER",
				offsetX = pos[1] / ratio, offsetY = pos[2] / ratio }
		end
	end
	wipe(pending)
	return Activate(info, index)
end

--- Grava ajustes de um elemento do jogo no layout MVSM UI: { [ajuste] = valor como o jogo guarda }. place, se vier,
--- é o deslocamento { x, y } do centro da tela, na escala do elemento.
function M.SaveSettings(frame, values, place)
	if InCombatLockdown() then return end
	local info, index = Own()
	local system = info and System(info, index, frame)
	if not system then return end
	for setting, value in pairs(values) do
		local found
		for _, entry in ipairs(system.settings) do
			if entry.setting == setting then entry.value, found = value, true end
		end
		if not found then table.insert(system.settings, { setting = setting, value = value }) end
	end
	if place then
		system.isInDefaultPosition = false
		system.anchorInfo = { point = "CENTER", relativeTo = "UIParent", relativePoint = "CENTER", offsetX = place[1], offsetY = place[2] }
	end
	return Activate(info, index)
end

--- Valor de um ajuste no layout em uso, como o jogo guarda; nil se o layout não o traz.
function M.ReadSetting(frame, setting)
	local info = Layouts()
	local system = info.layouts[info.activeLayout] and System(info, info.activeLayout, frame)
	for _, entry in ipairs(system and system.settings or {}) do
		if entry.setting == setting then return entry.value end
	end
end

--- O elemento está onde o jogo o põe de fábrica?
function M.IsDefault(frame)
	local info = Layouts()
	local system = info.layouts[info.activeLayout] and System(info, info.activeLayout, frame)
	return system and system.isInDefaultPosition or false
end

--- Layout em uso, para levar a outro personagem. Os da conta já existem em todos: basta o nome.
function M.ReadLayout()
	local info = Layouts()
	local active = info.layouts[info.activeLayout]
	if not active then return end
	local own = active.layoutType == Enum.EditModeLayoutType.Character
	return { name = active.layoutName, own = own or nil, who = own and UnitName("player") or nil, layout = own and CopyTable(active) or nil }
end

--- Usa um layout lido por ReadLayout. Um que era só do outro personagem vira um da conta. true se mudou algo.
function M.UseLayout(saved)
	if InCombatLockdown() or not saved then return end
	local info, presets = Layouts()
	local name, mine = saved.name, saved.own and saved.who == UnitName("player")
	if saved.own and not mine then name = ("%s (%s)"):format(saved.name, saved.who) end
	local index = Find(info.layouts, name)
	if not index and saved.layout then
		local count, last = 0, presets
		for i, layout in ipairs(info.layouts) do
			if layout.layoutType == Enum.EditModeLayoutType.Account then count, last = count + 1, i end
		end
		if count >= Constants.EditModeConsts.EditModeMaxLayoutsPerType then
			ns.Print(ns.T("você já tem o máximo de layouts no Modo de Edição; apague um e tente de novo."))
			return
		end
		index = last + 1
		table.insert(info.layouts, index, { layoutName = name, layoutType = Enum.EditModeLayoutType.Account, systems = CopyTable(saved.layout.systems) })
		return Activate(info, index)
	elseif index and saved.layout and not mine then
		info.layouts[index].systems = CopyTable(saved.layout.systems) -- cópia de antes: atualiza
		return Activate(info, index)
	elseif index and index ~= info.activeLayout then
		C_EditMode.SetActiveLayout(index)
		return true
	end
end

--- Volta para o layout que estava em uso antes do MVSM UI (o MVSM UI fica guardado).
function M.OriginalLayout()
	if InCombatLockdown() or not ns.db.uiPrevious then return end
	local info = Layouts()
	local index = Find(info.layouts, ns.db.uiPrevious)
	if not index then return end
	C_EditMode.SetActiveLayout(index)
	return true
end

--- Posição atual de um frame do jogo, do centro da tela; nil se ele ainda não tem posição.
local function GameElement(name, label)
	local frame = _G[name]
	if not frame or not frame.system or not frame:GetCenter() then return end
	local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return { label, math.max(110, (frame:GetWidth() or 0) * ratio), math.max(28, (frame:GetHeight() or 0) * ratio),
		function()
			if pending[name] then return pending[name][1], pending[name][2] end
			local x, y = frame:GetCenter()
			local cx, cy = UIParent:GetCenter()
			return x * ratio - cx, y * ratio - cy
		end,
		function(x, y) pending[name] = { x, y } end }
end

--- Põe a caixa de arraste na posição atual do elemento.
local function Sync(mover)
	local x, y = mover.element[4]()
	mover:ClearAllPoints()
	mover:SetPoint("CENTER", UIParent, "CENTER", x, y)
	mover.text:SetText(("%s\n%d, %d"):format(ns.T(mover.element[1]), x, y))
end

--- Ao soltar: encaixa na grade (Shift solta livre) e grava.
local function Drop(mover)
	mover:StopMovingOrSizing()
	local x, y = mover:GetCenter()
	local cx, cy = UIParent:GetCenter()
	x, y = x - cx, y - cy
	if not IsShiftKeyDown() then
		x = math.floor(x / SNAP + 0.5) * SNAP
		y = math.floor(y / SNAP + 0.5) * SNAP
	end
	mover.element[5](x, y)
	Sync(mover)
end

--- Botão da barra de cima.
local function Button(label, x, onClick)
	local button = ns.Flat(CreateFrame("Button", nil, overlay, "UIPanelButtonTemplate"), "button")
	button:SetSize(180, 26)
	button:SetPoint("TOP", x, -60)
	button:SetText(label)
	button:SetScript("OnClick", onClick)
end

local ask

--- Pergunta curta no alto da tela: o botão da esquerda faz, o outro deixa para depois.
function M.Ask(question, label, onYes)
	if not ask then
		ask = CreateFrame("Frame", "MVSMPVPReload", UIParent)
		ask:SetSize(360, 100)
		ask:SetFrameStrata("FULLSCREEN_DIALOG")
		ns.Skin(ask)
		local text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		text:SetPoint("TOP", 0, -18)
		text:SetWidth(300)
		ask.text = text
		local function Add(label, x, onClick)
			local button = ns.Flat(CreateFrame("Button", nil, ask, "UIPanelButtonTemplate"), "button")
			button:SetSize(150, 26)
			button:SetPoint("BOTTOM", x, 14)
			button:SetText(label)
			button:SetScript("OnClick", onClick)
			return button
		end
		ask.yes = Add("", -80)
		Add(ns.T("Depois"), 80, function() ask:Hide() end)
		ns.modules.own.Add(ask, { lock = { -6, -6 }, home = function() ask:SetPoint("TOP", 0, -140) end })
	end
	ask.text:SetText(question)
	ask.yes:SetText(label)
	ask.yes:SetScript("OnClick", function()
		ask:Hide()
		onYes()
	end)
	ask:Show()
end

local reload

--- Pede o recarregar num clique só dele. O jogo bloqueia o C_UI.Reload chamado por addon: quem recarrega é um botão
--- seguro com /reload. Em combate o quadro dele não pode aparecer, então vai um recado no chat.
function M.AskReload()
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate e digite /reload para terminar.")) end
	if not reload then
		reload = CreateFrame("Frame", "MVSMUIReloadNow", UIParent)
		reload:SetSize(360, 100)
		reload:SetFrameStrata("FULLSCREEN_DIALOG")
		reload:SetPoint("TOP", 0, -140)
		ns.Skin(reload)
		local text = reload:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		text:SetPoint("TOP", 0, -18)
		text:SetWidth(300)
		text:SetText(ns.T("Ajustes aplicados. Recarregue a interface para terminar."))
		local function Add(label, x, template)
			local button = ns.Flat(CreateFrame("Button", nil, reload, template), "button")
			button:SetSize(150, 26)
			button:SetPoint("BOTTOM", x, 14)
			button:SetText(label)
			return button
		end
		local yes = Add(ns.T("Recarregar agora"), -80, "UIPanelButtonTemplate,SecureActionButtonTemplate")
		yes:SetAttribute("type", "macro")
		yes:SetAttribute("macrotext", "/reload")
		yes:SetAttribute("useOnKeyDown", false)
		yes:RegisterForClicks("AnyUp")
		Add(ns.T("Depois"), 80, "UIPanelButtonTemplate"):SetScript("OnClick", function() if not InCombatLockdown() then reload:Hide() end end)
		reload.yes = yes
		-- antes de o combate travar os quadros protegidos
		reload:RegisterEvent("PLAYER_REGEN_DISABLED")
		reload:SetScript("OnEvent", reload.Hide)
	end
	reload:Show()
end

--- Monta a grade, as caixas e os botões.
local function Build()
	overlay = CreateFrame("Frame", "MVSMPVPUnlock", UIParent)
	overlay:SetAllPoints()
	overlay:SetFrameStrata("FULLSCREEN_DIALOG")
	local shade = overlay:CreateTexture(nil, "BACKGROUND")
	shade:SetAllPoints()
	shade:SetColorTexture(0, 0, 0, 0.45)
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	for _, vertical in ipairs({ true, false }) do
		local half = (vertical and width or height) / 2
		for offset = -math.floor(half / 50) * 50, half, 50 do
			local line = overlay:CreateTexture(nil, "BORDER")
			line:SetColorTexture(1, 1, 1, offset == 0 and 0.5 or 0.1)
			line:SetSize(vertical and 1 or width, vertical and height or 1)
			line:SetPoint("CENTER", vertical and offset or 0, vertical and 0 or offset)
		end
	end
	local elements = {}
	for i, element in ipairs(M.ELEMENTS) do elements[i] = element end
	if C_EditMode and EditModeManagerFrame and EditModeManagerFrame.accountSettings then
		for _, entry in ipairs(GameList()) do
			local element = GameElement(entry[1], entry[2])
			if element then
				element.game = true
				elements[#elements + 1] = element
			end
		end
	end
	for i, element in ipairs(elements) do
		local mover = CreateFrame("Frame", nil, overlay)
		mover.element = element
		mover:SetSize(element[2], element[3])
		mover:SetMovable(true)
		mover:EnableMouse(true)
		mover:SetClampedToScreen(true)
		mover:SetToplevel(true) -- caixas sobrepostas: a clicada vem para a frente
		mover:RegisterForDrag("LeftButton")
		mover:SetScript("OnDragStart", mover.StartMoving)
		mover:SetScript("OnDragStop", Drop)
		local back = mover:CreateTexture(nil, "ARTWORK")
		back:SetAllPoints()
		if element.game then -- laranja: do jogo; azul: do addon
			back:SetColorTexture(1, 0.55, 0.1, 0.55)
			gameMovers[#gameMovers + 1] = mover
		else
			back:SetColorTexture(0.2, 0.6, 1, 0.6)
		end
		mover.text = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		mover.text:SetPoint("CENTER")
		movers[i] = mover
	end
	Button(ns.T("Concluir"), -285, function()
		overlay:Hide()
		if M.SaveGame() then M.AskReload() end
	end)
	Button(ns.T("Layout original do jogo"), 285, function()
		if M.OriginalLayout() then M.AskReload() end
	end)
	Button(ns.T("Voltar ao padrão"), -95, function() M.Reset() end)
	Button(ns.T("Abrir o addon"), 95, function()
		overlay:Hide()
		ns.modules.options.Toggle()
	end)
	local hint = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	hint:SetPoint("TOP", 0, -96)
	hint:SetText(ns.T("Azul: addon. Laranja: jogo (Concluir grava e recarrega; Esc descarta). Shift solta fora da grade."))
	overlay:RegisterEvent("PLAYER_REGEN_DISABLED")
	overlay:SetScript("OnEvent", function() overlay:Hide() end)
	table.insert(UISpecialFrames, "MVSMPVPUnlock")
end

--- Devolve todos os elementos às posições iniciais.
function M.Reset()
	if InCombatLockdown() then return end
	wipe(pending)
	for _, mover in ipairs(gameMovers) do Sync(mover) end
	local height = UIParent:GetHeight()
	local defaults = { { 0, 60 }, { 0, 60 }, { 0, 330 }, { -420, 180 }, -- cooldown, debuff, fila e sessão de farm
		{ 0, height / 2 - 168 }, { 0, height / 2 - 32 } }
	for i, element in ipairs(M.ELEMENTS) do
		local start = element[6] or defaults[i] -- quem se registra de fora traz a posição inicial no 6º campo
		local x, y = start[1], start[2]
		element[5](x, y)
		if movers[i] then
			movers[i]:ClearAllPoints()
			movers[i]:SetPoint("CENTER", UIParent, "CENTER", x, y)
			movers[i].text:SetText(("%s\n%d, %d"):format(ns.T(element[1]), x, y))
		end
	end
end

--- Entra no modo de edição (fora de combate).
function M.Open()
	if InCombatLockdown() then
		ns.Print(ns.T("saia do combate para editar."))
		return
	end
	wipe(pending)
	if not overlay then Build() end
	for _, mover in ipairs(movers) do Sync(mover) end
	overlay:Show()
end

--- Nada no login.
function M.Init() end
