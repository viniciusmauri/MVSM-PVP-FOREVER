-- Conversa com NPC e missões pelo teclado, nas janelas do próprio jogo: respostas numeradas, uma tecla para
-- aceitar e entregar, letra maior, fundo liso no lugar do pergaminho e recompensas mais fáceis de comparar.
-- Leve: só trabalha quando uma dessas janelas abre. Em combate as teclas voltam todas para o jogo.
local _, ns = ...

local M = {}
ns.modules.dialogue = M
local style = ns.modules.style

local GRACE = 0.25 -- segundos depois de a tela mudar: evita aceitar com a tecla da tela anterior
local FONTS = { "QuestFont", "QuestTitleFont", "QuestFontNormalSmall" } -- todos os textos dessas janelas saem destas três

local PANELS = { "QuestFrameGreetingPanel", "QuestFrameDetailPanel", "QuestFrameProgressPanel", "QuestFrameRewardPanel" }
local PAPER = { "Bg", "MaterialTopLeft", "MaterialTopRight", "MaterialBotLeft", "MaterialBotRight", "SealMaterialBG" }

-- espaços onde cada tipo de equipamento entra; fica de fora o que não tem comparação simples
local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_2HWEAPON = { 16 },
	INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }

local keyboard -- quadro que escuta o teclado
local opened = 0 -- quando a tela atual apareceu
local held = {} -- teclas ainda apertadas
local sizes = {} -- fonte original de cada objeto

-- guardados aqui, e não nos quadros do jogo
local caps = setmetatable({}, { __mode = "k" })
local dressed = setmetatable({}, { __mode = "k" })
local marks = setmetatable({}, { __mode = "k" })

-- O que está na tela --------------------------------------------------------------------------------

--- Tela aberta: "gossip", "greeting", "detail", "progress", "reward" ou nil.
function M.Screen()
	if GossipFrame and GossipFrame:IsShown() then return "gossip" end
	if not (QuestFrame and QuestFrame:IsShown()) then return end
	if QuestFrameGreetingPanel:IsShown() then return "greeting" end
	if QuestFrameDetailPanel:IsShown() then return "detail" end
	if QuestFrameProgressPanel:IsShown() then return "progress" end
	if QuestFrameRewardPanel:IsShown() then return "reward" end
end

--- Respostas da conversa, na ordem em que o jogo as lista: missões novas, em andamento e opções.
function M.Answers()
	local list = {}
	for _, quest in ipairs(C_GossipInfo.GetAvailableQuests()) do
		list[#list + 1] = { kind = "new", pick = function() C_GossipInfo.SelectAvailableQuest(quest.questID) end }
	end
	for _, quest in ipairs(C_GossipInfo.GetActiveQuests()) do
		list[#list + 1] = { kind = quest.isComplete and "done" or "active", pick = function() C_GossipInfo.SelectActiveQuest(quest.questID) end }
	end
	local options = C_GossipInfo.GetOptions()
	table.sort(options, function(a, b) return a.orderIndex < b.orderIndex end)
	for _, option in ipairs(options) do
		list[#list + 1] = { kind = "option", pick = function() C_GossipInfo.SelectOptionByIndex(option.orderIndex) end }
	end
	return list
end

--- O mesmo para a lista antiga de missões: primeiro as em andamento, depois as novas.
function M.Greeting()
	local list = {}
	for i = 1, GetNumActiveQuests() do
		local _, complete = GetActiveTitle(i)
		list[#list + 1] = { kind = complete and "done" or "active", pick = function() SelectActiveQuest(i) end }
	end
	for i = 1, GetNumAvailableQuests() do
		list[#list + 1] = { kind = "new", pick = function() SelectAvailableQuest(i) end }
	end
	return list
end

--- Resposta da tecla principal: a única que há, a missão pronta ou a primeira nova. Entre opções, quem escolhe é você.
function M.Best(list)
	if #list == 1 then return 1 end
	for _, kind in ipairs({ "done", "new" }) do
		for i, answer in ipairs(list) do
			if answer.kind == kind then return i end
		end
	end
end

-- Teclas --------------------------------------------------------------------------------------------

--- Tecla principal e o nome dela para mostrar.
function M.Key()
	local choice = ns.db.dialogueKey
	if choice == "enter" then return "ENTER", "Enter" end
	if choice == "interact" then
		local key = GetBindingKey("INTERACTTARGET")
		return key, key and GetBindingText(key)
	end
	return "SPACE", ns.T("Espaço")
end

--- Recompensa pelo número: o mesmo que clicar nela. Só marca; entregar é outra tecla.
local function Reward(number)
	for _, button in ipairs(QuestInfoFrame.rewardsFrame.RewardButtons) do
		if button:IsShown() and button.type == "choice" and button:GetID() == number then return QuestInfoItem_OnClick(button) end
	end
end

--- O que a tecla principal faz agora, ou nil quando a decisão é do mouse.
function M.Main()
	local screen = M.Screen()
	if screen == "gossip" or screen == "greeting" then
		local list = screen == "gossip" and M.Answers() or M.Greeting()
		local best = M.Best(list)
		return best and list[best].pick, best
	elseif screen == "detail" then
		if QuestFlagsPVP() then return end -- aceitar liga o PvP: o jogo pede confirmação no botão
		return QuestGetAutoAccept() and AcknowledgeAutoAcceptQuest or AcceptQuest
	elseif screen == "progress" then
		return IsQuestCompletable() and CompleteQuest or nil
	elseif screen == "reward" then
		if (GetQuestMoneyToGet() or 0) > 0 then return end -- custa ouro: idem
		local choices = GetNumQuestChoices()
		return function()
			local choice = choices > 1 and QuestInfoFrame.itemChoice or choices
			if choices > 1 and choice == 0 then return QuestChooseRewardError() end
			GetQuestReward(choice)
		end
	end
end

--- Texto da tela aberta, para copiar.
function M.Text()
	local screen = M.Screen()
	if screen == "gossip" then return C_GossipInfo.GetText() end
	if screen == "greeting" then return GetGreetingText() end
	local body = screen == "detail" and GetQuestText() .. "\n\n" .. GetObjectiveText() or screen == "progress" and GetProgressText() or GetRewardText()
	return GetTitleText() .. "\n\n" .. body
end

--- Ação de uma tecla, ou nil para ela seguir para o jogo.
local function Action(key)
	if GetCurrentKeyBoardFocus() then return end
	for i = 1, 4 do -- aviso do jogo aberto: a tecla é dele
		local popup = _G["StaticPopup" .. i]
		if popup and popup:IsShown() then return end
	end
	if IsControlKeyDown() and key == "C" then
		return function() ns.modules.chatbox.Copy(M.Text()) end
	end
	if IsModifierKeyDown() then return end
	if key == (M.Key()) then return (M.Main()) end
	local number = tonumber(key:match("^NUMPAD(%d)$") or key:match("^%d$"))
	if not number then return end
	if number == 0 then number = 10 end
	local screen = M.Screen()
	if screen == "reward" then
		local choices = GetNumQuestChoices()
		return choices > 1 and number <= choices and function() Reward(number) end or nil
	end
	local list = screen == "gossip" and M.Answers() or screen == "greeting" and M.Greeting()
	return list and list[number] and list[number].pick
end

local function KeyDown(self, key)
	if InCombatLockdown() then return end
	local action = Action(key)
	self:SetPropagateKeyboardInput(not action)
	if not action or held[key] or GetTime() - opened < GRACE then return end
	held[key] = true
	action()
end

-- Peças ---------------------------------------------------------------------------------------------

--- Tecla desenhada: caixa pequena com o nome dela.
local function Cap(parent)
	local cap = CreateFrame("Frame", nil, parent)
	cap:SetSize(18, 18)
	cap:SetFrameLevel(parent:GetFrameLevel() + 3)
	style.Box(cap, 0, 0, 0, 0, 0.17, 0.17, 0.18)
	style.done[cap] = true
	cap.text = ns.Font(cap:CreateFontString(nil, "OVERLAY", "GameFontHighlight"), 12)
	cap.text:SetPoint("CENTER")
	caps[parent] = cap
	return cap
end

--- Mostra a tecla num componente; sem texto, ou com as teclas paradas, esconde.
local function SetCap(parent, label)
	local cap = caps[parent] or Cap(parent)
	cap.text:SetText(label or "")
	cap:SetWidth(math.max(18, cap.text:GetStringWidth() + 10))
	cap.label = label
	cap:SetShown(label ~= nil and keyboard:IsShown())
	return cap
end

--- Veste uma resposta: tecla, ícone e texto em colunas, com respiro entre as linhas.
local function Row(button, number)
	local text = button:GetFontString()
	if not dressed[button] then
		dressed[button] = true
		button.Icon:ClearAllPoints()
		button.Icon:SetPoint("LEFT", 28, 0)
		text:ClearAllPoints()
		text:SetPoint("LEFT", 50, 0)
		button:GetHighlightTexture():SetColorTexture(1, 1, 1, 0.08)
	end
	text:SetWidth(240)
	button:SetHeight(math.max(button:GetTextHeight() + 10, 26))
	SetCap(button, number and number <= 10 and tostring(number % 10) or nil):SetPoint("LEFT", 4, 0)
end

--- Uma linha da conversa acabou de ser montada pelo jogo. A que ele usa só para medir a altura não tem número.
local function GossipRow(button)
	local data = button.GetElementData and button:GetElementData()
	Row(button, data and data.index)
end

local function GreetingRows()
	local active = GetNumActiveQuests()
	for button in QuestFrameGreetingPanel.titleButtonPool:EnumerateActive() do
		Row(button, button.isActive == 1 and button:GetID() or active + button:GetID())
	end
end

--- Quanto o item sobe em relação ao que você usa, ou nil. No par (anéis, berloques) vale o mais fraco.
function M.Short(link)
	local _, _, _, place = C_Item.GetItemInfoInstant(link)
	local level = SLOTS[place] and C_Item.GetDetailedItemLevelInfo(link)
	if not level then return end
	local worst
	for _, slot in ipairs(SLOTS[place]) do
		local worn = GetInventoryItemLink("player", slot)
		local now = worn and C_Item.GetDetailedItemLevelInfo(worn) or 0
		if not worst or now < worst then worst = now end
	end
	return level > worst and level - worst or nil
end

--- Contorno no número que fica por cima do ícone.
local function Outline(text)
	local path, size = text:GetFont()
	text:SetFont(path, size, "OUTLINE")
end

--- Marcas de uma recompensa: moeda na melhor venda e quanto sobe do que está equipado.
local function Mark(button)
	local mark = marks[button]
	if mark then return mark end
	mark = {}
	style.Box(button, 0, 0, -4, 0, 0.11, 0.11, 0.12)
	button.NameFrame:SetAlpha(0)
	mark.coin = button:CreateTexture(nil, "OVERLAY")
	mark.coin:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
	mark.coin:SetSize(12, 12)
	mark.coin:SetPoint("TOPRIGHT", -7, -3)
	mark.up = ns.Font(button:CreateFontString(nil, "OVERLAY", "GameFontHighlight"), 13)
	Outline(mark.up)
	mark.up:SetPoint("BOTTOMLEFT", 2, 2)
	mark.up:SetTextColor(0.45, 0.9, 0.45)
	marks[button] = mark
	return mark
end

--- Organiza as recompensas da missão oferecida ou entregue. O registro de missões não passa por aqui.
function M.Rewards()
	local screen = M.Screen()
	if screen ~= "detail" and screen ~= "reward" or QuestInfoFrame.questLog or QuestInfoFrame.mapView then return end
	local choices, best, bestPrice = GetNumQuestChoices(), nil, 0
	for _, button in ipairs(QuestInfoFrame.rewardsFrame.RewardButtons) do
		if button:IsShown() then
			local mark, id = Mark(button), button:GetID()
			local choice = button.type == "choice" and choices > 1
			mark.coin:Hide()
			mark.up:SetText("")
			SetCap(button, choice and screen == "reward" and id <= 10 and tostring(id % 10) or nil):SetPoint("TOPLEFT", -3, 3)
			if ns.db.dialogueRewards and button.objectType == "item" then
				local link = GetQuestItemLink(button.type, id)
				local _, _, count, _, usable, itemID = GetQuestItemInfo(button.type, id)
				if link and itemID and C_Item.IsItemDataCachedByID(itemID) then
					local price = (select(11, C_Item.GetItemInfo(link)) or 0) * math.max(count or 1, 1)
					if choice and price > bestPrice then best, bestPrice = mark, price end
					local upgrade = ns.Enabled("upgrade") and ns.modules.upgrade -- com ele, conta a spec e não só o nível
					local up = usable and (upgrade or M).Short(link)
					if up then mark.up:SetText("+" .. up) end
				elseif itemID then -- ainda chegando do servidor: refaz quando chegar
					Item:CreateFromItemID(itemID):ContinueOnItemLoad(M.Rewards)
				end
			end
		end
	end
	if best then best.coin:Show() end
end

-- Aparência -----------------------------------------------------------------------------------------

--- Tamanho da letra. Muda a fonte que o jogo usa nesses textos, então ele mesmo refaz a altura de tudo.
function M.Fonts()
	local base
	for _, name in ipairs(FONTS) do
		local font = _G[name]
		if font then
			sizes[name] = sizes[name] or { font:GetFont() }
			base = base or sizes[name][2]
			local path = ns.db.styleFont ~= 0 and ns.db.styleFont or sizes[name][1]
			font:SetFont(path, math.floor(sizes[name][2] * ns.db.dialogueSize / base + 0.5), sizes[name][3] or "")
		end
	end
end

--- Fundo liso no lugar do pergaminho. Só transparência: o jogo troca a textura a cada missão.
local function Paper()
	local _, rival = ns.modules.windows.Running()
	if rival then return end -- outro addon já veste estas janelas
	GossipFrame.Background:SetAlpha(0)
	for _, name in ipairs(PANELS) do
		for _, key in ipairs(PAPER) do
			if _G[name][key] then _G[name][key]:SetAlpha(0) end
		end
	end
	style.Theme(GossipFrame)
	style.Theme(QuestFrame)
	QuestGreetingFrameHorizontalBreak:SetAlpha(0)
	-- recompensa escolhida: contorno na cor de destaque no lugar do brilho dourado
	for _, region in ipairs({ QuestInfoItemHighlight:GetRegions() }) do region:SetAlpha(0) end
	local c = style.Accent()
	for i, line in ipairs(style.Box(QuestInfoItemHighlight, 8, -7, -105, 16, c.r, c.g, c.b, 0.18)) do
		if i > 1 then line:SetColorTexture(c.r, c.g, c.b, 1) end
	end
end

-- Atualização ---------------------------------------------------------------------------------------

local MAIN = { detail = "QuestFrameAcceptButton", progress = "QuestFrameCompleteButton", reward = "QuestFrameCompleteQuestButton" }

--- Liga ou para o teclado conforme a tela, e mostra a tecla principal ao lado do botão dela.
function M.Update()
	local screen = M.Screen()
	local on = screen ~= nil and ns.db.dialogueKeys and not InCombatLockdown()
	if keyboard:IsShown() ~= on then
		wipe(held)
		keyboard:SetShown(on)
	end
	for _, cap in pairs(caps) do cap:SetShown(on and cap.label ~= nil) end
	if not screen then return end
	local action, best = M.Main()
	local _, label = M.Key()
	if screen == "gossip" or screen == "greeting" then
		local panel, window = GossipFrame, GossipFrame
		if screen == "greeting" then panel, window = QuestFrameGreetingPanel, QuestFrame end
		SetCap(panel, action and label and ("%s: %d"):format(label, best % 10) or nil):SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 8, 7)
	else
		local button = _G[MAIN[screen]]
		SetCap(button, action and label or nil):SetPoint("LEFT", button, "RIGHT", 6, 0)
	end
end

--- Uma tela apareceu ou mudou.
local function Screen()
	if QuestFrame:IsShown() and QuestFrameGreetingPanel:IsShown() then GreetingRows() end
	M.Update()
	M.Rewards()
end

--- Ouro pedido pela missão: o jogo escreve em preto, que some no fundo escuro.
local function Money()
	QuestProgressRequiredMoneyText:SetTextColor(0.87, 0.87, 0.87)
end

function M.Init()
	if not ns.Enabled("dialogue") or not (GossipFrame and QuestFrame) then return end
	keyboard = CreateFrame("Frame", nil, UIParent)
	keyboard:Hide()
	keyboard:EnableKeyboard(true)
	keyboard:SetPropagateKeyboardInput(true)
	keyboard:SetScript("OnKeyDown", KeyDown)
	keyboard:SetScript("OnKeyUp", function(_, key) held[key] = nil end)
	M.Fonts()
	Paper()
	-- antes de o jogo criar a primeira linha: ele copia estas funções para cada uma
	for _, mixin in ipairs({ GossipOptionButtonMixin, GossipAvailableQuestButtonMixin, GossipActiveQuestButtonMixin }) do
		hooksecurefunc(mixin, "Setup", GossipRow)
	end
	hooksecurefunc(GossipFrame, "Update", M.Update)
	GossipFrame:HookScript("OnHide", M.Update)
	QuestFrame:HookScript("OnShow", Screen)
	QuestFrame:HookScript("OnHide", M.Update)
	for _, name in ipairs(PANELS) do _G[name]:HookScript("OnShow", Screen) end
	hooksecurefunc("QuestFrameGreetingPanel_OnShow", Screen)
	hooksecurefunc("QuestInfo_ShowRewards", M.Rewards)
	hooksecurefunc("QuestFrameProgressItems_Update", Money)
	QuestFrameProgressPanel:HookScript("OnShow", Money)
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE",
		"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do events:RegisterEvent(event) end
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			keyboard:Hide()
			for _, cap in pairs(caps) do cap:Hide() end
		elseif event == "PLAYER_REGEN_ENABLED" then
			M.Update()
		else
			opened = GetTime()
		end
	end)
end
