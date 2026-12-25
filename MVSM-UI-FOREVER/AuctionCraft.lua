-- Custo de fabricação: quanto custam os reagentes na casa de leilões e o que sobra. Vale para a receita aberta, para o
-- pedido que você vai atender (só os reagentes que faltam, contra a comissão) e para o pedido que você vai fazer.
local _, ns = ...

local M = {}
ns.modules.auctioncraft = M

local CUT = 0.95 -- a casa fica com 5% da venda
local lines = {} -- formulário -> linha

local function Required(slot)
	return slot.required and slot.reagentType == Enum.CraftingReagentType.Basic
end

--- Soma da receita pelos preços guardados: custo, venda (já sem os 5%) e quantos reagentes estão sem preço.
-- need(índice, reagente) diz quantos contar; sem ela, tudo que a receita pede.
function M.Sum(schematic, need)
	local cost, missing = 0, 0
	for i, slot in ipairs(schematic.reagentSlotSchematics) do
		local amount = Required(slot) and (need and need(i, slot) or not need and slot.quantityRequired) or 0
		if amount > 0 then
			local best
			-- as qualidades do mesmo reagente dividem o espaço: vale a mais barata
			for _, reagent in ipairs(slot.reagents) do
				local price = ns.prices.Seen(reagent.itemID)
				if price and (not best or price < best) then best = price end
			end
			if best then cost = cost + best * amount else missing = missing + 1 end
		end
	end
	local price = ns.prices.Seen(schematic.outputItemID)
	return cost, price and math.floor(price * schematic.quantityMin * CUT), missing
end

--- Nomes dos reagentes obrigatórios, sem repetir as qualidades.
local function Reagents(schematic, need)
	local terms, seen = {}, {}
	for i, slot in ipairs(schematic.reagentSlotSchematics) do
		if Required(slot) and (not need or need(i, slot) > 0) then
			local itemID = slot.reagents[1] and slot.reagents[1].itemID
			local name = itemID and C_Item.GetItemNameByID(itemID)
			if name and not seen[name] then
				seen[name] = true
				terms[#terms + 1] = { text = '"' .. name .. '"' }
			end
		end
	end
	return terms
end

local function Money(value)
	return GetMoneyString(math.floor(value / 100) * 100, true)
end

local function Gain(value)
	local color = value >= 0 and "|cff7fbf7f" or "|cffe05545"
	return (value >= 0 and ns.T("Lucro %s") or ns.T("Prejuízo %s")):format(color .. Money(math.abs(value)) .. "|r")
end

local function Missing(count)
	return count > 0 and ns.T(" (faltam %d preços)"):format(count) or ""
end

--- Texto da linha, ou nil se não há nada a dizer.
function M.Text(schematic)
	local cost, sale, missing = M.Sum(schematic)
	if cost == 0 then return end
	local text = ns.T("Reagentes %s"):format(Money(cost)) .. Missing(missing)
	return missing == 0 and sale and text .. "   " .. Gain(sale - cost) or text
end

--- Quantos de cada reagente faltam num pedido, tirando o que o cliente já mandou.
function M.Yours(order)
	local given = {}
	for _, reagent in ipairs(order.reagents) do
		if reagent.source == Enum.CraftingOrderReagentSource.Customer then
			given[reagent.slotIndex] = (given[reagent.slotIndex] or 0) + reagent.reagentInfo.quantity
		end
	end
	return function(i, slot)
		return math.max(0, slot.quantityRequired - (given[i] or 0))
	end
end

--- Pedido que você vai atender: seus reagentes contra a comissão, já sem a parte da casa.
function M.OrderText(schematic, order)
	local cost, _, missing = M.Sum(schematic, M.Yours(order))
	local income, unknown = order.tipAmount - order.consortiumCut, false
	for _, reward in ipairs(order.npcOrderRewards or {}) do
		local price = reward.itemLink and ns.prices.Seen((C_Item.GetItemInfoInstant(reward.itemLink)))
		if price then income = income + price * reward.count * CUT else unknown = true end
	end
	local text = (cost > 0 or missing > 0) and ns.T("Seus reagentes %s"):format(Money(cost)) .. Missing(missing)
		or ns.T("O cliente mandou os reagentes")
	if missing == 0 then text = text .. "   " .. Gain(income - cost) end
	return unknown and text .. ns.T(" + recompensas") or text
end

--- Quem pede: quantos de cada reagente cabem a você, e quantos desses você ainda não tem.
function M.Customer()
	local function All(_, slot)
		return slot.orderSource ~= Enum.CraftingOrderReagentSource.Crafter and slot.quantityRequired or 0
	end
	return All, function(i, slot)
		local owned = 0
		for _, reagent in ipairs(slot.reagents) do
			-- o que está nos bancos também serve para o pedido
			if reagent.itemID then owned = owned + C_Item.GetItemCount(reagent.itemID, true, false, true, true) end
		end
		return math.max(0, All(i, slot) - owned)
	end
end

--- Pedido que você vai fazer: quanto valem os reagentes e quanto falta comprar.
function M.CustomerText(schematic)
	local all, lacking = M.Customer()
	local cost, _, missing = M.Sum(schematic, all)
	if cost == 0 then return end
	local buy, _, unknown = M.Sum(schematic, lacking)
	local text = ns.T("Reagentes %s"):format(Money(cost)) .. Missing(missing)
	if buy > 0 or unknown > 0 then return text .. "   " .. ns.T("Falta comprar %s"):format(Money(buy)) end
	return text .. "   " .. ns.T("Você já tem todos")
end

--- Linha de um formulário; right: encostada à direita, porque a esquerda já é usada pelo jogo.
local function Create(form, right)
	local line = CreateFrame("Button", nil, form)
	lines[form] = line
	if right then
		line:SetPoint("BOTTOMRIGHT", form.LeftPanelBackground, "BOTTOMRIGHT", -14, 14)
	else
		line:SetPoint("BOTTOMLEFT", 30, 4) -- faixa livre embaixo da caixa "usar a melhor qualidade"
	end
	line:SetSize(right and 270 or 420, 16)
	line.text = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	line.text:SetPoint(right and "RIGHT" or "LEFT")
	line:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:SetText(ns.T("Preços da última busca, com os reagentes mais baratos"))
		GameTooltip:AddLine(ns.T("Clique para pôr os reagentes numa lista de compras."), 0.68, 0.68, 0.68)
		GameTooltip:Show()
	end)
	line:SetScript("OnLeave", GameTooltip_Hide)
	line:SetScript("OnClick", function(self)
		local terms = Reagents(self.schematic, self.need)
		if #terms > 0 and ns.modules.auction.AddList(self.schematic.name, terms) then
			ns.Print(ns.T("lista de compras criada: %s."):format(self.schematic.name))
		end
	end)
	return line
end

--- Mostra o texto na linha do formulário; sem texto, esconde.
local function Put(form, text, schematic, need, right)
	local line = lines[form] or text and Create(form, right)
	if not line then return end
	line:SetShown(text ~= nil)
	if text then
		line.schematic, line.need = schematic, need
		line.text:SetText(text)
	end
end

local function Recipe(form, info)
	local schematic
	if ns.db.auctionCraft and info and not info.isRecraft and not ProfessionsUtil.IsCraftingMinimized() then
		schematic = C_TradeSkillUI.GetRecipeSchematic(info.recipeID, false)
	end
	Put(form, schematic and M.Text(schematic), schematic)
end

--- Pedido aberto por quem fabrica.
local function Order(view, order)
	local schematic = ns.db.auctionCraft and order and C_TradeSkillUI.GetRecipeSchematic(order.spellID, order.isRecraft)
	Put(view.OrderDetails.SchematicForm, schematic and M.OrderText(schematic, order) or nil, schematic, schematic and M.Yours(order))
end

--- Pedido sendo montado por quem compra. Um já enviado não mostra a linha.
local function Form(form)
	local order = form.order
	local schematic = ns.db.auctionCraft and order and order.spellID and not order.orderID and form.transaction
		and C_TradeSkillUI.GetRecipeSchematic(order.spellID, order.isRecraft)
	local _, lacking = M.Customer()
	Put(form, schematic and M.CustomerText(schematic) or nil, schematic, lacking, true)
end

local function Hook()
	local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
	if page and page.SchematicForm then hooksecurefunc(page.SchematicForm, "Init", Recipe) end
	local orders = ProfessionsFrame and ProfessionsFrame.OrdersPage
	if orders and orders.OrderView then hooksecurefunc(orders.OrderView, "SetOrder", Order) end
end

local function HookCustomer()
	local form = ProfessionsCustomerOrdersFrame and ProfessionsCustomerOrdersFrame.Form
	if not form then return end
	hooksecurefunc(form, "Init", Form)
	hooksecurefunc(form, "UpdateReagentSlots", Form)
end

--- As janelas de profissões e de pedidos só existem depois de abertas a primeira vez.
function M.Init()
	if not ns.Enabled("auction") then return end
	EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", Hook)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_ProfessionsCustomerOrders", HookCustomer)
end
