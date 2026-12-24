-- Janela única de bolsas (ideia do Bagnon): suas bolsas clicáveis, busca, e o banco, a Brigada e os itens
-- dos outros personagens para consulta, mesmo longe do banco.
local _, ns = ...

local M = {}
ns.modules.bagwindow = M

local SIZE, STEP, COLUMNS, ROWS = 37, 41, 12, 14
local frame, search, footer, empty
local live, saved, holders = {}, {}, {} -- botões do jogo (clicáveis), botões de consulta, um dono por bolsa
local owner, place = nil, "bags" -- personagem e lugar em exibição

--- Apaga o que não bate com a busca.
local function Filter(button, link)
	local term = strtrim(search:GetText() or ""):lower()
	local name = link and link:match("%[(.-)%]")
	button:SetAlpha((term == "" or (name and name:lower():find(term, 1, true))) and 1 or 0.2)
end

local function Position(button, i, columns)
	button:ClearAllPoints()
	button:SetPoint("TOPLEFT", frame, "TOPLEFT", 12 + (i - 1) % columns * STEP, -72 - math.floor((i - 1) / columns) * STEP)
	button:Show()
end

--- Bolsas do personagem logado, com os botões do próprio jogo (usar, vender, arrastar).
local function ShowLive()
	local count, free = 0, 0
	for bag = 0, 5 do
		local slots = C_Container.GetContainerNumSlots(bag)
		if slots > 0 and not holders[bag] then
			holders[bag] = CreateFrame("Frame", nil, frame)
			holders[bag]:SetID(bag) -- o botão do jogo descobre a bolsa pelo dono
			holders[bag]:SetAllPoints()
		end
		for slot = 1, slots do
			count = count + 1
			local key = bag * 100 + slot
			local button = live[key]
			if not button then
				button = CreateFrame("ItemButton", nil, holders[bag], "ContainerFrameItemButtonTemplate")
				button:SetID(slot)
				live[key] = button
			end
			local info = C_Container.GetContainerItemInfo(bag, slot)
			SetItemButtonTexture(button, info and info.iconFileID)
			SetItemButtonCount(button, info and info.stackCount or 0)
			SetItemButtonQuality(button, info and info.quality, info and info.hyperlink)
			SetItemButtonDesaturated(button, info and info.isLocked)
			button:UpdateCooldown(info ~= nil)
			ns.Glow(button, info and info.quality)
			Position(button, count, COLUMNS)
			Filter(button, info and info.hyperlink)
			if not info then free = free + 1 end
		end
	end
	return count, COLUMNS, ("%s: %d/%d"):format(ns.T("Livres"), free, count)
end

--- Botão de consulta: ícone, quantidade, borda de qualidade e tooltip.
local function SavedButton()
	local button = CreateFrame("Button", nil, frame)
	button:SetSize(SIZE, SIZE)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints()
	button.border = button:CreateTexture(nil, "BACKGROUND")
	button.border:SetPoint("TOPLEFT", -1, 1)
	button.border:SetPoint("BOTTOMRIGHT", 1, -1)
	button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	button.count:SetPoint("BOTTOMRIGHT", -2, 2)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(self.link)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button:SetScript("OnClick", function(self) HandleModifiedItemClick(self.link) end)
	return button
end

--- Itens guardados de outro lugar ou personagem.
local function ShowSaved()
	local data = ns.db.inventory[owner] or {}
	local items = (place == "warband" and ns.db.warband or data[place]) or {}
	local list = {}
	for itemID, item in pairs(items) do list[#list + 1] = { itemID, item.count, item.link } end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	local columns = math.max(COLUMNS, math.ceil(#list / ROWS))
	for i, entry in ipairs(list) do
		local button = saved[i] or SavedButton()
		saved[i] = button
		button.link = entry[3]
		button.icon:SetTexture(C_Item.GetItemIconByID(entry[1]))
		local r, g, b = C_Item.GetItemQualityColor(C_Item.GetItemQualityByID(entry[1]) or 1)
		button.border:SetColorTexture(r, g, b, 1)
		ns.Glow(button, C_Item.GetItemQualityByID(entry[1]))
		button.count:SetText(entry[2] > 1 and entry[2] or "")
		Position(button, i, columns)
		Filter(button, entry[3])
	end
	return #list, columns, ("%s: %d"):format(ns.T("Itens"), #list)
end

--- Redesenha a janela inteira.
function M.Refresh()
	if not frame or not frame:IsShown() then return end
	for _, button in pairs(live) do button:Hide() end
	for _, button in pairs(saved) do button:Hide() end
	local mine = owner == ns.modules.bags.Me()
	local show = (mine and place == "bags") and ShowLive or ShowSaved
	local count, columns, info = show()
	local rows = math.max(3, math.ceil(count / columns))
	empty:SetShown(count == 0)
	frame:SetSize(columns * STEP + 20, rows * STEP + 112)
	local data = ns.db.inventory[owner]
	footer:SetText(("%s    %s"):format(info, GetMoneyString and GetMoneyString((data and data.money) or 0) or ""))
end

--- Menu de escolha do próprio jogo.
local function Dropdown(x, width, choices, get, set)
	local dropdown = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	dropdown:SetPoint("TOPLEFT", x, -34)
	dropdown:SetWidth(width)
	dropdown:SetupMenu(function(_, root)
		for _, choice in ipairs(choices()) do
			root:CreateRadio(choice[2], function() return get() == choice[1] end, function()
				set(choice[1])
				M.Refresh()
			end, choice[1])
		end
	end)
end

local function Build()
	local T = ns.T
	frame = CreateFrame("Frame", "MVSMPVPBags", UIParent)
	frame:SetPoint("BOTTOMRIGHT", -80, 120)
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	if ns.Enabled("modern") then
		ns.modules.style.Theme(frame)
	else
		local back = frame:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(0.04, 0.05, 0.06, 0.96)
	end
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	ns.ClassText(title)
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText(T("Bolsas"))
	Dropdown(12, 170, function()
		local choices = {}
		for name in pairs(ns.db.inventory) do choices[#choices + 1] = { name, name } end
		table.sort(choices, function(a, b) return a[1] < b[1] end)
		return choices
	end, function() return owner end, function(value) owner = value end)
	Dropdown(190, 110, function()
		return { { "bags", T("Bolsas") }, { "bank", T("Banco") }, { "warband", T("Brigada") } }
	end, function() return place end, function(value) place = value end)
	search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
	search:SetSize(130, 22)
	search:SetPoint("TOPLEFT", 312, -35)
	search:SetAutoFocus(false)
	search:SetScript("OnTextChanged", function() M.Refresh() end)
	search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)
	local sort = ns.ClassButton(CreateFrame("Button", nil, frame, "UIPanelButtonTemplate"))
	sort:SetSize(100, 22)
	sort:SetPoint("BOTTOMRIGHT", -10, 8)
	sort:SetText(T("Organizar"))
	sort:SetScript("OnClick", function() C_Container.SortBags() end)
	footer = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	footer:SetPoint("BOTTOMLEFT", 12, 13)
	empty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	empty:SetPoint("CENTER")
	empty:SetText(T("Nada guardado. Abra o banco ou logue o personagem uma vez."))
	frame:SetScript("OnShow", M.Refresh)
	for _, event in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "ITEM_LOCK_CHANGED", "PLAYER_MONEY" }) do
		frame:RegisterEvent(event)
	end
	frame:SetScript("OnEvent", M.Refresh)
	-- fechar pelo X ou Esc fecha também as do jogo, senão a próxima tecla só "fecharia" o que já sumiu
	frame:SetScript("OnHide", function()
		if M.hooked and IsAnyBagOpen() then CloseAllBags() end
	end)
	table.insert(UISpecialFrames, "MVSMPVPBags")
	frame:Hide()
end

--- Abre ou fecha a janela, sempre começando nas bolsas do personagem atual.
function M.Toggle()
	if not ns.modules.bags.Me() then return end
	if not frame then Build() end
	if frame:IsShown() then
		frame:Hide()
	else
		owner, place = ns.modules.bags.Me(), "bags"
		frame:Show()
		M.Refresh()
	end
end

--- Abre a janela se estiver fechada (clique no menu do addon), por cima das outras.
function M.Open()
	if not (frame and frame:IsShown()) then M.Toggle() end
	if frame then frame:Raise() end
end

local pending = false

--- Mostra ou esconde a nossa janela conforme o jogo considera as bolsas abertas.
local function Sync(gameBags)
	pending = false
	local open = false
	for _, bag in ipairs(gameBags) do
		if bag:IsShown() then open = true end
	end
	if open and not (frame and frame:IsShown()) then
		M.Toggle()
	elseif not open and frame and frame:IsShown() then
		frame:Hide()
	end
end

--- Qualquer forma de abrir a bolsa (tecla, botão, vendedor, correio) abre a janela única: as do jogo
-- ficam dentro de um dono escondido e a nossa acompanha quando elas abrem e fecham.
function M.Init()
	if not ns.Enabled("bags") or not ns.db.bagWindow or InCombatLockdown() then return end
	local hidden = CreateFrame("Frame")
	hidden:Hide()
	local gameBags = {}
	gameBags[#gameBags + 1] = ContainerFrameCombinedBags
	for i = 1, 13 do gameBags[#gameBags + 1] = _G["ContainerFrame" .. i] end
	local function Later()
		if pending then return end
		pending = true
		C_Timer.After(0, function() Sync(gameBags) end) -- o jogo abre várias de uma vez
	end
	for _, bag in ipairs(gameBags) do
		bag:SetParent(hidden)
		hooksecurefunc(bag, "Show", Later)
		hooksecurefunc(bag, "Hide", Later)
	end
	M.hooked = true
end
