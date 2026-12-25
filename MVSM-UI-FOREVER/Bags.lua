-- Ideia do Bagnon: o que cada personagem tem nas bolsas e no banco, com busca e contagem no tooltip.
-- A bolsa única o jogo já tem (bolsas combinadas), então a janela de itens continua sendo a dele.
local _, ns = ...

local M = {}
ns.modules.bags = M

local me
local bankOpen = false

--- Soma o conteúdo de um conjunto de bolsas: itemID -> { quantidade, link }.
local function Read(bags)
	local items = {}
	for _, bag in ipairs(bags) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				local item = items[info.itemID] or { count = 0, link = info.hyperlink }
				item.count = item.count + (info.stackCount or 1)
				items[info.itemID] = item
			end
		end
	end
	return items
end

--- Índices das abas de banco que o cliente tiver.
local function BankBags(prefix)
	local bags = {}
	for name, index in pairs(Enum.BagIndex) do
		if name:find("^" .. prefix) then bags[#bags + 1] = index end
	end
	return bags
end

--- "Nome-Reino" do personagem logado; nil com o módulo desligado.
function M.Me()
	return me
end

--- Grava as bolsas e o ouro; o banco só quando está aberto (o jogo não informa fechado).
local function Save()
	local mine = ns.db.inventory[me] or {}
	ns.db.inventory[me] = mine
	mine.bags = Read({ 0, 1, 2, 3, 4, 5 })
	mine.money = GetMoney()
	if bankOpen then
		mine.bank = Read(BankBags("CharacterBankTab"))
		ns.db.warband = Read(BankBags("AccountBankTab"))
	end
end

--- Quem tem o item: lista de { nome, quantidade }.
function M.Owners(itemID)
	local owners = {}
	for name, data in pairs(ns.db.inventory) do
		local count = 0
		for _, place in pairs({ data.bags, data.bank }) do
			if place[itemID] then count = count + place[itemID].count end
		end
		if count > 0 then owners[#owners + 1] = { name, count } end
	end
	if ns.db.warband[itemID] then owners[#owners + 1] = { ns.T("Banco da Brigada"), ns.db.warband[itemID].count } end
	table.sort(owners, function(a, b) return a[1] < b[1] end)
	return owners
end

--- Texto da busca por nome; sem termo, mostra o ouro de cada personagem.
function M.Search(term)
	term = strtrim(term or ""):lower()
	local lines = {}
	if term == "" then
		local total = 0
		for name, data in pairs(ns.db.inventory) do
			total = total + (data.money or 0)
			lines[#lines + 1] = ("%s: %d g"):format(ns.Short(name), (data.money or 0) / 10000)
		end
		table.sort(lines)
		lines[#lines + 1] = ns.T("Total: %d g"):format(total / 10000)
		return table.concat(lines, "\n")
	end
	local found = {}
	local function Look(items)
		for itemID, item in pairs(items or {}) do
			local name = item.link and item.link:match("%[(.-)%]")
			if name and name:lower():find(term, 1, true) then found[itemID] = item.link end
		end
	end
	for _, data in pairs(ns.db.inventory) do
		Look(data.bags)
		Look(data.bank)
	end
	Look(ns.db.warband)
	for itemID, link in pairs(found) do
		local parts = {}
		for _, owner in ipairs(M.Owners(itemID)) do
			parts[#parts + 1] = (owner[1]:match("^[^-]+") or owner[1]) .. " " .. owner[2]
		end
		lines[#lines + 1] = link .. "  " .. table.concat(parts, ", ")
	end
	table.sort(lines)
	return #lines > 0 and table.concat(lines, "\n") or ns.T("Nada encontrado.")
end

--- Passa a guardar o inventário e a mostrar a contagem no tooltip.
function M.Init()
	if not ns.Enabled("bags") then return end
	me = ns.Me()
	-- até a 1.0 a chave saía sem o reino, porque o Forever não diz o nome dele
	local old = UnitNameUnmodified("player") .. "-"
	if ns.db.inventory[old] then ns.db.inventory[me], ns.db.inventory[old] = ns.db.inventory[old], nil end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_MONEY", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
		"PLAYER_ENTERING_WORLD" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event)
		if event == "BANKFRAME_OPENED" then bankOpen = true end
		if event == "BANKFRAME_CLOSED" then bankOpen = false return end
		Save()
	end)
	Save()
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
		if not ns.db.bagTooltip or not data or not data.id or issecretvalue(data.id) then return end
		for _, owner in ipairs(M.Owners(data.id)) do
			if owner[1] ~= me then tooltip:AddDoubleLine(owner[1]:match("^[^-]+") or owner[1], owner[2], 0.6, 0.8, 1, 1, 1, 1) end
		end
	end)
end
