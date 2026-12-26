-- Melhoria de itens, parte da tela: seta nas bolsas, linha no tooltip e aviso ao coletar uma peça melhor.
-- Nada aqui roda em combate: o aviso espera a luta e a partida.
local _, ns = ...

local M = ns.modules.upgrade
local style = ns.modules.style
local GREEN, GREY = { 0.45, 0.9, 0.45 }, { 0.68, 0.68, 0.68 }
local WIDTH, HEIGHT, SECONDS = 320, 64, 12

local arrows = setmetatable({}, { __mode = "k" }) -- botão -> seta
local hosts = {} -- janela de bolsa do jogo -> função que marca
local known, dirty, queue = {}, {}, {} -- peças já vistas (GUID), bolsas mexidas e avisos à espera
local toast, waiting, seeded
local tries = {} -- item -> pedidos feitos ao jogo

-- Marcas -------------------------------------------------------------------------------------------

--- Ainda carregando: refaz as marcas uma vez só, quando chegar.
local function Later(link)
	if waiting then return end
	local id = C_Item.GetItemInfoInstant(link)
	tries[id] = (tries[id] or 0) + 1
	if tries[id] > 10 then return end -- o servidor não respondeu: desiste em vez de insistir com a bolsa aberta
	waiting = true
	C_Item.RequestLoadItemDataByID(id)
	C_Timer.After(0.5, function()
		waiting = nil
		M.Refresh()
	end)
end

--- Seta no canto do ícone, se o item for melhor que o equipado.
function M.Mark(slot, link)
	local on = ns.db.upBags and link and M.Better(link)
	if ns.db.upBags and link and M.Compare(link) == nil then Later(link) end
	local arrow = arrows[slot]
	if not on then
		if arrow then arrow:Hide() end
		return
	end
	if not arrow then
		arrow = slot:CreateTexture(nil, "OVERLAY", nil, 7)
		arrow:SetAtlas("bags-greenarrow")
		arrow:SetSize(14, 16)
		arrow:SetPoint("TOPLEFT", 1, -1)
		arrows[slot] = arrow
	end
	arrow:Show()
end

local function PaintBag(frame)
	if not frame:IsVisible() then return end
	for _, slot in frame:EnumerateValidItems() do
		M.Mark(slot, C_Container.GetContainerItemLink(slot:GetBagID(), slot:GetID()))
	end
end

local function PaintBank(panel)
	if not panel:IsVisible() then return end
	for slot in panel:EnumerateValidItems() do
		M.Mark(slot, C_Container.GetContainerItemLink(slot:GetBankTabID(), slot:GetContainerSlotID()))
	end
end

-- Tooltip ------------------------------------------------------------------------------------------

local function Verdict(result)
	local T = ns.T
	if result.kind == "swap" then return T("não dá para comparar: troca duas mãos por uma"), GREY end
	if result.kind == "trinket" then
		return T("berloque: %+d de nível; o efeito não entra na conta"):format(result.levels), GREY
	end
	if result.empty then return T("espaço vazio"), GREEN end
	if result.breaks then return T("%+.1f%%, mas tira uma peça de conjunto"):format(result.percent), GREY end
	if result.kind == "same" then return T("igual ao equipado"), GREY end
	return ("%+.1f%%"):format(result.percent), result.kind == "up" and GREEN or { 0.9, 0.5, 0.45 }
end

local function Tooltip(tooltip, data)
	if not ns.db.upTooltip or tooltip ~= GameTooltip and tooltip ~= ns.Tip and tooltip ~= ItemRefTooltip then return end
	if not data or not data.id or issecretvalue(data.id) then return end
	local _, link = TooltipUtil.GetDisplayedItem(tooltip)
	if not link or issecretvalue(link) then return end
	local result = M.Compare(link)
	if result and result.kind ~= "other" then
		local text, color = Verdict(result)
		local _, name = M.Role()
		tooltip:AddDoubleLine(name, text, 0.87, 0.87, 0.87, color[1], color[2], color[3])
	end
end

-- Aviso ao coletar ---------------------------------------------------------------------------------

local function Busy()
	local _, instance = IsInInstance()
	return InCombatLockdown() or instance == "pvp"
end

--- Posição salva, a partir do centro da tela.
function M.Move()
	if toast then ns.modules.own.Place(toast) end
end

--- Equipa pelo clique da pessoa; o jogo ainda pergunta se a peça for ficar vinculada.
local function Equip()
	local entry = toast.entry
	if InCombatLockdown() or not entry or not entry.bag then return end
	if C_Container.GetContainerItemLink(entry.bag, entry.index) == entry.link then
		ClearCursor()
		C_Container.PickupContainerItem(entry.bag, entry.index)
		EquipCursorItem(entry.slot)
	end
	M.Next()
end

local function Create()
	if toast then return end
	toast = CreateFrame("Frame", "MVSMPVPUpgrade", UIParent)
	toast:SetSize(WIDTH, HEIGHT)
	toast:SetFrameStrata("HIGH")
	style.Box(toast, 0, 0, 0, 0)
	toast.icon = toast:CreateTexture(nil, "ARTWORK")
	toast.icon:SetSize(40, 40)
	toast.icon:SetPoint("LEFT", 12, 0)
	toast.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local function Line(font, size, y, width)
		local text = ns.Font(toast:CreateFontString(nil, "OVERLAY", font), size)
		text:SetPoint("TOPLEFT", 62, y)
		text:SetWidth(width)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		return text
	end
	toast.title = Line("GameFontHighlight", 14, -10, 208)
	toast.title:SetTextColor(1, 1, 1)
	toast.name = Line("GameFontHighlight", 13, -28, 240)
	toast.note = Line("GameFontHighlightSmall", 11, -45, 160)
	toast.note:SetTextColor(GREY[1], GREY[2], GREY[3])
	local equip = ns.Flat(CreateFrame("Button", nil, toast, "UIPanelButtonTemplate"), "button")
	equip:SetSize(76, 20)
	equip:SetPoint("BOTTOMRIGHT", -8, 8)
	equip:SetText(ns.T("Equipar"))
	equip:SetScript("OnClick", Equip)
	local close = ns.Flat(CreateFrame("Button", nil, toast, "UIPanelCloseButton"), "close")
	close:SetSize(22, 22)
	close:SetPoint("TOPRIGHT", -2, -2)
	close:SetScript("OnClick", function() M.Next() end)
	toast:SetScript("OnEnter", function(self)
		if not self.entry then return end
		ns.Tip:SetOwner(self, "ANCHOR_TOP")
		ns.Tip:SetHyperlink(self.entry.link)
		ns.Tip:Show()
	end)
	toast:SetScript("OnLeave", function() ns.Tip:Hide() end)
	toast:Hide()
	ns.modules.own.Add(toast, { lock = { -26, -3 }, x = "upX", y = "upY", start = { 0, -230 }, half = HEIGHT / 2 })
end

--- Mostra o próximo aviso da fila, ou some.
function M.Next()
	Create()
	if toast.timer then toast.timer:Cancel() end
	toast.timer, toast.entry = nil, nil
	if Busy() then return toast:Hide() end
	local T, entry, result = ns.T, nil, nil
	repeat -- a peça pode ter saído da bolsa ou deixado de ser melhor enquanto esperava
		entry = table.remove(queue, 1)
		result = entry and (entry.test or C_Container.GetContainerItemLink(entry.bag, entry.index) == entry.link and M.Better(entry.link))
	until result or not entry
	if not entry then return toast:Hide() end
	entry.slot = result.slot
	toast.entry = entry
	local _, role = M.Role()
	toast.icon:SetTexture(C_Item.GetItemIconByID(entry.link))
	toast.title:SetText(result.empty and T("Melhor para %s"):format(role)
		or T("Melhor para %s: %+.0f%%"):format(role, result.percent))
	toast.name:SetText(entry.link)
	toast.note:SetText(("%+d %s"):format(result.levels, T("de nível")))
	toast:Show()
	toast.timer = C_Timer.NewTimer(SECONDS, function() M.Next() end)
end

--- Exemplo com o que você tem no peito ou na mão.
function M.Test()
	local link = GetInventoryItemLink("player", 5) or GetInventoryItemLink("player", 16)
	if not link then return ns.Print(ns.T("equipe uma peça para ver o teste.")) end
	wipe(queue)
	queue[1] = { link = link, test = { slot = 5, percent = 6, levels = 9 } }
	M.Next()
end

--- Procura peças novas numa bolsa. quiet: só anota, sem avisar.
local function Scan(bag, quiet)
	for index = 1, C_Container.GetContainerNumSlots(bag) do
		local id = C_Container.GetContainerItemID(bag, index)
		if id and C_Item.IsEquippableItem(id) then
			local guid = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, index))
			if guid and not known[guid] then
				known[guid] = true
				if not quiet then
					local link = C_Container.GetContainerItemLink(bag, index)
					local entry = { link = link, bag = bag, index = index }
					local result = M.Compare(link)
					if result == nil then -- o jogo ainda não carregou: tenta de novo em 1 segundo
						C_Item.RequestLoadItemDataByID(id)
						C_Timer.After(1, function()
							if M.Better(link) then
								queue[#queue + 1] = entry
								if not toast or not toast.entry then M.Next() end
							end
						end)
					elseif M.Better(link) then
						queue[#queue + 1] = entry
					end
				end
			end
		end
	end
end

--- O que você tira do corpo não é novidade.
local function SeeWorn()
	for slot = 1, M.LAST do
		local where = ItemLocation:CreateFromEquipmentSlot(slot)
		if where:IsValid() then known[C_Item.GetItemGUID(where)] = true end
	end
end

local function Bags()
	if not seeded or InCombatLockdown() then return end -- a luta acaba e as bolsas mexidas são vistas
	local quiet = not ns.db.upAlert or BankPanel and BankPanel:IsVisible() -- tirar do banco não é coletar
	for bag in pairs(dirty) do Scan(bag, quiet) end
	wipe(dirty)
	if queue[1] and not (toast and toast.entry) then M.Next() end
end

--- Refaz o que estiver aberto.
function M.Refresh()
	if not ns.Enabled("upgrade") then return end
	for frame, paint in pairs(hosts) do paint(frame) end
	ns.modules.bagwindow.Refresh()
end

local pending
--- Várias mudanças seguidas (troca de conjunto, entrada no mundo) viram uma só.
local function Soon()
	if pending then return end
	pending = true
	C_Timer.After(0.3, function()
		pending = nil
		SeeWorn()
		M.Changed()
	end)
end

function M.Init()
	table.insert(ns.modules.unlock.ELEMENTS, { "Item melhor", WIDTH, HEIGHT, function() return ns.db.upX, ns.db.upY end,
		function(x, y) ns.db.upX, ns.db.upY = x, y M.Move() end, { 0, -230 } })
	if not ns.Enabled("upgrade") then return end
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, Tooltip)
	hosts[ContainerFrameCombinedBags] = PaintBag
	for i = 1, 13 do
		if _G["ContainerFrame" .. i] then hosts[_G["ContainerFrame" .. i]] = PaintBag end
	end
	for frame in pairs(hosts) do hooksecurefunc(frame, "UpdateItems", PaintBag) end
	if BankPanel then
		hosts[BankPanel] = PaintBank
		hooksecurefunc(BankPanel, "GenerateItemSlotsForSelectedTab", PaintBank)
		hooksecurefunc(BankPanel, "RefreshAllItemsForSelectedTab", PaintBank)
	end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP",
		"BAG_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED" }) do events:RegisterEvent(event) end
	events:SetScript("OnEvent", function(_, event, bag)
		if event == "BAG_UPDATE" then
			if type(bag) == "number" and bag >= 0 and bag <= 4 then dirty[bag] = true end
		elseif event == "BAG_UPDATE_DELAYED" then
			Bags()
		elseif event == "PLAYER_REGEN_ENABLED" then
			Bags()
			if queue[1] and not (toast and toast.entry) then M.Next() end
		elseif event == "PLAYER_ENTERING_WORLD" then
			C_Timer.After(3, function() -- o que já estava com você não é novidade
				if not seeded then
					SeeWorn()
					for i = 0, 4 do Scan(i, true) end
					seeded = true
				end
				wipe(dirty)
				M.Changed()
				if queue[1] and not (toast and toast.entry) then M.Next() end
			end)
		else
			Soon()
		end
	end)
end
