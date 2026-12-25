-- Coleções: montarias e brinquedos mais limpos nas próprias telas do jogo, filtro das montarias de PvP que você já
-- tem e brinquedos favoritos primeiro. O visual segue Janelas > Coleções e transmog.
-- Cuidado com o brinquedo: usar um é ação protegida. Por isso nada aqui escreve nos botões dele em Lua; a ordem
-- muda só pelo número (ID) de cada botão, como as bolsas fazem, e quem monta a página continua sendo o jogo.
local _, ns = ...

local M = {}
ns.modules.collections = M
local style = ns.modules.style

local GOLD = { 1, 0.78, 0.2 }

-- Montarias de PvP ----------------------------------------------------------------------------------

-- Item que ensina cada uma: vale em qualquer idioma. As do Honor e as de Alterac.
M.MOUNTS = { 29465, 29466, 29467, 29468, 29469, 29470, 29471, 29472, 19029, 19030 }

local FILTERS = { { "off", "PvP: desligado" }, { "all", "PvP: só as suas" } }

local pvp -- mountID -> true
local filter = "off"
local empty

--- Diz se a montaria passa no filtro: de PvP, já obtida e desta facção.
local function Passes(mountID)
	if not pvp then
		pvp = {}
		for _, item in ipairs(M.MOUNTS) do
			local id = C_MountJournal.GetMountFromItem(item)
			if id then pvp[id] = true end
		end
	end
	if not pvp[mountID] then return false end
	local hidden, collected = select(10, C_MountJournal.GetMountInfoByID(mountID))
	return collected and not hidden
end

--- Quantas você tem.
function M.Count()
	local count = 0
	for _, mountID in ipairs(C_MountJournal.GetMountIDs()) do
		if Passes(mountID) then count = count + 1 end
	end
	return count
end

--- Tira da lista o que não é do filtro. A lista já vem do jogo com a busca e os filtros dele.
local function FilterList()
	empty:Hide()
	if filter == "off" then return end
	local list = CreateDataProvider()
	for index = 1, C_MountJournal.GetNumDisplayedMounts() do
		local mountID = C_MountJournal.GetDisplayedMountID(index)
		if Passes(mountID) then list:Insert({ index = index, mountID = mountID }) end
	end
	empty:SetShown(list:IsEmpty())
	MountJournal.ScrollBox:SetDataProvider(list, ScrollBoxConstants.RetainScrollPosition)
end

--- Troca o filtro de PvP das montarias.
function M.Filter(value)
	filter = value
	MountJournal_UpdateMountList()
end

local function PvpFilter()
	local button = ns.Flat(CreateFrame("DropdownButton", nil, MountJournal, "WowStyle1DropdownTemplate"), "dropdown")
	button:SetPoint("TOPLEFT", 206, -33)
	button:SetWidth(130)
	button:SetupMenu(function(_, root)
		for _, choice in ipairs(FILTERS) do
			local label = ns.T(choice[2])
			if choice[1] ~= "off" and MountJournal:IsVisible() then label = ("%s (%d)"):format(label, M.Count()) end
			root:CreateRadio(label, function() return filter == choice[1] end, function() M.Filter(choice[1]) end, choice[1])
		end
	end)
	button:HookScript("OnShow", button.GenerateMenu) -- os números mudam quando você ganha uma
	empty = MountJournal:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	empty:SetPoint("TOP", MountJournal.ScrollBox, "TOP", 0, -40)
	empty:SetWidth(220)
	empty:SetText(ns.T("Nenhuma montaria de PvP aqui. Confira a busca e o Filtrar do jogo."))
	empty:Hide()
	hooksecurefunc("MountJournal_UpdateMountList", FilterList)
end

-- Visual --------------------------------------------------------------------------------------------

local function Shade(texture, side, r1, g1, b1, a1, r2, g2, b2, a2)
	texture:SetTexture("Interface\\Buttons\\WHITE8X8")
	texture:SetGradient(side, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
end

local function Fill(frame, layer, level, alpha)
	local texture = frame:CreateTexture(nil, layer, nil, level)
	texture:SetColorTexture(1, 1, 1, alpha)
	return texture
end

local rows = setmetatable({}, { __mode = "k" }) -- linha -> traço de favorita

--- Linha de lista das Coleções com ícone à esquerda (nome, icon, background, selectedTexture, favorite).
local function Row(button)
	local c = style.Accent()
	button.background:SetTexture(nil) -- o jogo repinta esta de vermelho e branco; a nossa fica por baixo
	Fill(button, "BACKGROUND", -5, 0.05):SetAllPoints()
	Shade(button.selectedTexture, "HORIZONTAL", c.r, c.g, c.b, 0.55, c.r, c.g, c.b, 0.08)
	button.selectedTexture:SetAllPoints()
	button.selectedTexture:SetDrawLayer("BACKGROUND", 2)
	button.HighlightTexture:SetColorTexture(1, 1, 1, 0.07)
	button.icon:SetSize(44, 44)
	button.icon:SetPoint("LEFT", -44, 0)
	button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.DragButton:SetSize(44, 44)
	style.Box(button.DragButton, 0, 0, 0, 0, 0, 0, 0, 0)
	button.factionIcon:SetAlpha(0.4)
	local mark = button:CreateTexture(nil, "ARTWORK")
	mark:SetPoint("TOPRIGHT")
	mark:SetPoint("BOTTOMRIGHT")
	mark:SetWidth(3)
	mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
	rows[button] = mark
	return mark
end

--- Depois de o jogo preencher a linha: favorita com traço dourado, nome claro no lugar do amarelo.
local function MountRow(button)
	local mark = rows[button] or Row(button)
	mark:SetShown(button.favorite:IsShown())
	if button.DragButton:IsEnabled() then button.name:SetTextColor(1, 1, 1) else button.name:SetTextColor(0.5, 0.5, 0.5) end
end

local function Mounts()
	local c = style.Accent()
	hooksecurefunc("MountJournal_InitMountButton", MountRow)
	MountJournal.ScrollBox:ForEachFrame(MountRow)

	-- palco do modelo: escuro em cima, com a cor de destaque subindo do chão
	local stage = MountJournal.MountDisplay
	Shade(stage.YesMountsTex, "VERTICAL", c.r * 0.35, c.g * 0.35, c.b * 0.35, 1, 0.04, 0.04, 0.05, 1)
	stage.ShadowOverlay:SetAlpha(0)
	style.Box(stage, 0, 0, 0, 0, 0, 0, 0, 0)
	local floor = stage:CreateTexture(nil, "BORDER")
	floor:SetPoint("BOTTOMLEFT")
	floor:SetPoint("BOTTOMRIGHT")
	floor:SetHeight(2)
	floor:SetColorTexture(c.r, c.g, c.b, 1)

	-- nome e origem legíveis por cima do modelo
	local info = stage.InfoButton
	local veil = info:CreateTexture(nil, "BACKGROUND")
	veil:SetPoint("TOPLEFT", stage)
	veil:SetPoint("TOPRIGHT", stage)
	veil:SetHeight(150)
	Shade(veil, "VERTICAL", 0, 0, 0, 0, 0, 0, 0, 0.75)
	info.Icon:SetSize(44, 44)
	info.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	ns.Font(info.Name, 20)
	info.Name:SetTextColor(style.Light())
	ns.Font(info.Source, 14)
	info.Source:SetTextColor(1, 1, 1)
	info.Lore:SetTextColor(0.72, 0.72, 0.72)

	-- botão de montar cheio na cor de destaque enquanto dá para usar
	local mount = MountJournal.MountButton
	local fill = mount:CreateTexture(nil, "BACKGROUND", nil, -5)
	fill:SetPoint("TOPLEFT", 1, -1)
	fill:SetPoint("BOTTOMRIGHT", -1, 1)
	fill:SetColorTexture(c.r, c.g, c.b, 0.5)
	local function Usable() fill:SetShown(mount:IsEnabled()) end
	mount:HookScript("OnEnable", Usable)
	mount:HookScript("OnDisable", Usable)
	Usable()
end

--- Um brinquedo: cartão com ícone de borda fina, nome claro e traço dourado no favorito.
local function Toy(button)
	button.slotFrameCollected:SetTexture(nil)
	button.slotFrameUncollected:SetTexture(nil)
	button.slotFrameUncollectedInnerGlow:SetTexture(nil)
	button.iconTexture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.iconTextureUncollected:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.iconTextureUncollected:SetAlpha(0.35)
	local card = Fill(button, "BACKGROUND", -7, 0.05)
	card:SetPoint("TOPLEFT", -4, 4)
	card:SetPoint("BOTTOMRIGHT", 148, -4)
	style.Box(button, 0, 0, 0, 0, 0, 0, 0, 0.4)
	local star = button.cooldownWrapper.slotFavorite
	local mark = button.cooldownWrapper:CreateTexture(nil, "OVERLAY")
	mark:SetPoint("TOPRIGHT", card)
	mark:SetPoint("BOTTOMRIGHT", card)
	mark:SetWidth(3)
	mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
	mark:SetShown(star:IsShown())
	hooksecurefunc(star, "Show", function() mark:Show() end)
	hooksecurefunc(star, "Hide", function() mark:Hide() end)
	-- o jogo pinta de marrom, sobre papel, o nome do que falta; aqui o fundo é escuro
	local name = button.name
	local Paint = getmetatable(name).__index.SetTextColor
	local function Color(_, r)
		local shade = r and r < 0.5 and 0.5 or 1
		Paint(name, shade, shade, shade)
	end
	hooksecurefunc(name, "SetTextColor", Color)
	Color(nil, (name:GetTextColor()))
end

local TOYS = 18 -- lugares por página na tela do jogo

local function EachToy(action)
	for i = 1, TOYS do action(ToyBox.iconsFrame["spellButton" .. i], i) end
end

local function Toys()
	for _, region in ipairs({ ToyBox.iconsFrame:GetRegions() }) do
		if region:GetObjectType() == "Texture" then region:SetAlpha(0) end
	end
	if ToyBox.iconsFrame.NineSlice then ToyBox.iconsFrame.NineSlice:SetAlpha(0) end
	style.Box(ToyBox.iconsFrame, 0, 0, 0, 0, 0.04, 0.04, 0.05, 1)
	EachToy(Toy)
end

-- Brinquedos favoritos primeiro ----------------------------------------------------------------------

local fighting = false -- liga no aviso de combate, um instante antes de o jogo travar os botões
local order = {} -- lugar na tela -> lugar na lista do jogo; vazio quando a ordem do jogo já serve

--- Refaz a ordem: favoritos na frente, cada grupo na ordem em que o jogo traz (já com busca e filtros).
function M.Order()
	wipe(order)
	if not C_ToyBox.HasFavorites() then return end
	local rest, moved = {}, false
	for index = 1, C_ToyBox.GetNumFilteredToys() do
		if C_ToyBox.GetIsFavorite(C_ToyBox.GetToyFromIndex(index)) then
			order[#order + 1] = index
			moved = moved or #order ~= index
		else
			rest[#rest + 1] = index
		end
	end
	if not moved then return wipe(order) end
	for _, index in ipairs(rest) do order[#order + 1] = index end
end

--- Numera os botões da página. O jogo lê esse número ao preencher cada um, logo depois.
local function Number()
	if InCombatLockdown() then return end
	local first = (ToyBox.PagingFrame:GetCurrentPage() - 1) * TOYS
	EachToy(function(button, i) button:SetID((order[first + i] or first + i) - first) end)
end

local function Reorder()
	if fighting or InCombatLockdown() then return end
	M.Order()
	Number()
end

local function Favorites()
	hooksecurefunc("ToyBox_UpdatePages", Reorder) -- o jogo a chama antes de preencher, em toda mudança de lista
	hooksecurefunc(ToyBox.PagingFrame, "Update", Number)
	Reorder()
	-- em combate os números não podem mudar: volta à ordem do jogo, que vale em qualquer página
	local combat = CreateFrame("Frame")
	combat:RegisterEvent("PLAYER_REGEN_DISABLED")
	combat:RegisterEvent("PLAYER_REGEN_ENABLED")
	combat:SetScript("OnEvent", function(_, event)
		fighting = event == "PLAYER_REGEN_DISABLED"
		if fighting then
			wipe(order)
			Number()
		else
			Reorder()
		end
		if ToyBox:IsVisible() then C_ToyBox.ForceToyRefilter() end -- o jogo refaz a página aberta
	end)
end

----------------------------------------------------------------------------------------------------------

local function Attach()
	if not MountJournal or not ToyBox then return end
	PvpFilter()
	if ns.modules.windows.Running() and not ns.db.windowsOff.collections then
		Mounts()
		Toys()
	end
	if ns.db.toyFavorites then Favorites() end
end

function M.Init()
	if not ns.Enabled("collections") then return end
	EventUtil.ContinueOnAddOnLoaded("Blizzard_Collections", function()
		-- botões de brinquedo são protegidos: em combate só depois dele
		if not InCombatLockdown() then return Attach() end
		local wait = CreateFrame("Frame")
		wait:RegisterEvent("PLAYER_REGEN_ENABLED")
		wait:SetScript("OnEvent", function()
			wait:UnregisterAllEvents()
			Attach()
		end)
	end)
end
