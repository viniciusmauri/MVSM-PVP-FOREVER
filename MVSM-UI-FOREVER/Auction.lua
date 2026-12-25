-- Casa de leilões: listas de compras, venda pelo menor preço, meus leilões e preço guardado no tooltip.
-- A compra em si é a tela do jogo; aqui nada é comprado, postado ou cancelado sem um clique seu.
local _, ns = ...

local M = {}
ns.modules.auction = M
local P = ns.prices

local ROWS, HEIGHT, SILVER, CUT = 18, 20, 100, 0.95 -- a casa fica com 5% da venda
local LISTS, TERMS, HISTORY = 20, 60, 8
local DURATIONS = { "12 h", "24 h", "48 h" }
local RED = "|cffe05545%s|r"
-- primeira linha e quantidade de linhas de cada aba
local LAYOUT = { { -204, 14 }, { -182, 15 }, { -122, 18 }, { -146, 17 } }
local QUALITY = { [0] = "Qualquer raridade", "Incomum ou melhor", "Raro ou melhor", "Épico ou melhor" }
local QUALITIES = { "UncommonQuality", "RareQuality", "EpicQuality", "LegendaryQuality", "ArtifactQuality" }
local LIVE = { "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_BROWSE_FAILURE",
	"COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "OWNED_AUCTIONS_UPDATED",
	"AUCTION_HOUSE_THROTTLED_SYSTEM_READY", "ITEM_KEY_ITEM_INFO_RECEIVED", "AUCTION_HOUSE_AUCTION_CREATED", "AUCTION_CANCELED",
	"BAG_UPDATE_DELAYED", "AUCTION_HOUSE_SHOW_ERROR", "AUCTION_HOUSE_POST_ERROR" }

local events = CreateFrame("Frame")
local panel, rows, list, offset, visible, mode, sell, isOpen
local searched -- a busca na tela: { term, waiting, found }
local sweep -- "Buscar tudo": { terms, index, waiting, hits }
local check -- conferência dos meus leilões: { keys, index, waiting }
local live, cancelled = {}, {} -- por ID de leilão: preço de quem está mais barato; cancelamento já pedido
local quality, category = 0, nil
local viewing -- o histórico de um item está na lista
local sent -- o que foi postado e ainda não foi confirmado pela casa: { chave, preço }
local SORTS, ITEMS

--- Preço de venda: 1 prata abaixo do menor; se o menor já é seu, o mesmo. Sempre em pratas inteiras.
function M.Suggest(lowest, mine)
	if not lowest then return end
	local price = mine and lowest or lowest - SILVER
	return math.max(SILVER, math.floor(price / SILVER) * SILVER)
end

--- "12,50" (ouro) -> cobre em pratas inteiras; nil se não der para vender por esse valor.
function M.Parse(text)
	local gold = tonumber(((text or ""):gsub(",", ".")))
	if not gold or gold <= 0 then return end
	local price = math.floor(gold * 100 + 0.5) * SILVER
	return price > 0 and price or nil
end

local function Money(value)
	return GetMoneyString(value or 0, true)
end

local function Name(itemKey)
	local info = C_AuctionHouse.GetItemKeyInfo(itemKey)
	return info and info.itemName or ("item " .. itemKey.itemID)
end

--- Desenha a parte visível da lista. O nome só é pedido ao jogo para as linhas na tela.
local function Draw()
	offset = math.max(0, math.min(offset, #list - visible))
	for i, row in ipairs(rows) do
		local entry = i <= visible and list[i + offset] or nil
		row.entry = entry
		row:SetShown(entry ~= nil)
		if entry then
			row.left:SetText(entry.text or Name(entry.key))
			row.right:SetText(entry.note or "")
			local shade = entry.head and 0.68 or 1
			row.left:SetTextColor(shade, shade, shade)
		end
	end
end

local function Fill(entries, empty)
	list = entries
	panel.empty:SetText(#entries == 0 and empty or "")
	Draw()
end

local redraw
--- Os nomes chegam um a um: junta todos num desenho só.
local function DrawSoon()
	if redraw then return end
	redraw = true
	C_Timer.After(0.1, function()
		redraw = nil
		if panel:IsShown() then Draw() end
	end)
end

--- Lista de compras escolhida. Sempre existe pelo menos uma.
function M.List()
	local lists = ns.db.auctionLists
	if #lists == 0 then lists[1] = { name = ns.T("Compras"), terms = {} } end
	ns.db.auctionListIndex = math.max(1, math.min(ns.db.auctionListIndex, #lists))
	return lists[ns.db.auctionListIndex]
end

--- Passa a lista única da versão anterior para o novo formato.
local function Migrate()
	local old = ns.db.auctionList
	if not old or #old == 0 then return end
	local terms = {}
	for i, text in ipairs(old) do terms[i] = { text = text } end
	table.insert(ns.db.auctionLists, 1, { name = ns.T("Compras"), terms = terms })
	ns.db.auctionList = {}
end

--- A busca como texto: nome e filtros.
local function Describe(term)
	local text = term.text
	if term.cat then text = (text ~= "" and text .. ", " or "") .. term.cat.name end
	if term.level then text = text .. ns.T(", nível %d+"):format(term.level) end
	if (term.quality or 0) > 0 then text = text .. ", " .. ns.T(QUALITY[term.quality]) end
	return text
end

--- Põe uma busca guardada nos campos.
local function Restore(term)
	panel.search:SetText(term.text)
	panel.max:SetText(term.max and ("%g"):format(term.max / 10000) or "")
	panel.level:SetText(term.level and tostring(term.level) or "")
	quality = term.quality or 0
	panel.quality:SetText(ns.T(QUALITY[quality]))
	category = term.cat
	panel.category:SetText(category and category.name or ns.T("Todas as categorias"))
end

--- Lê os campos; nil sem nome nem categoria.
local function Read()
	local text = strtrim(panel.search:GetText() or "")
	if text == "" and not category then return end
	return { text = text, cat = category, max = M.Parse(panel.max:GetText()), level = tonumber(panel.level:GetText()), quality = quality > 0 and quality or nil }
end

--- Monta a consulta do jogo. Nome entre aspas procura o nome exato.
function M.Build(term)
	local exact = term.text:match('^"(.+)"$')
	local filters = {}
	if exact then filters[1] = Enum.AuctionHouseFilter.ExactMatch end
	if (term.quality or 0) > 0 then
		for i = term.quality, #QUALITIES do filters[#filters + 1] = Enum.AuctionHouseFilter[QUALITIES[i]] end
	end
	if term.cat and term.cat.implicit then filters[#filters + 1] = term.cat.implicit end
	return { searchString = exact or term.text, minLevel = term.level, sorts = SORTS, filters = filters,
		itemClassFilters = term.cat and term.cat.filters or {} }
end

--- Põe as categorias da casa no menu, com as subcategorias dentro de cada uma.
local function Categories(root, list, path, pick)
	for _, entry in ipairs(list) do
		if not entry:HasFlag("WOW_TOKEN_FLAG") then
			local name = path and path .. " > " .. entry.name or entry.name
			local item = root:CreateButton(entry.name, function()
				-- cópia: o que é do jogo não vai para o arquivo salvo nem é mudado aqui
				local filters = {}
				for i, filter in ipairs(entry.filters or {}) do
					filters[i] = { classID = filter.classID, subClassID = filter.subClassID, inventoryType = filter.inventoryType }
				end
				pick({ name = name, filters = filters, implicit = entry.implicitFilter })
				return MenuResponse and MenuResponse.CloseAll
			end)
			if entry.subCategories then
				if #entry.subCategories > 18 then item:SetScrollMode(400) end
				Categories(item, entry.subCategories, name, pick)
			end
		end
	end
end

--- Menu de categorias: as mesmas da tela do jogo, que só existem depois de ela abrir.
local function PickCategory(button)
	if not AuctionCategories then return ns.Print(ns.T("abra a casa de leilões para ver as categorias.")) end
	MenuUtil.CreateContextMenu(button, function(_, root)
		local function Pick(value)
			category = value
			button:SetText(value and value.name or ns.T("Todas as categorias"))
		end
		root:CreateButton(ns.T("Todas as categorias"), function() Pick() end)
		Categories(root, AuctionCategories, nil, Pick)
	end)
end

local function Idle()
	searched, sweep, viewing = nil, nil, nil
	P.Drop("browse")
end

--- Lista de compras salva e, embaixo, as últimas buscas.
local function ShowSaved()
	Idle()
	local current = M.List()
	panel.name:SetText(current.name)
	panel.status:SetText("")
	local entries = {}
	for i, term in ipairs(current.terms) do
		entries[i] = { text = Describe(term), note = term.max and ns.T("até %s"):format(Money(term.max)) or "", click = function(button)
			if button == "RightButton" then
				table.remove(current.terms, i)
				ShowSaved()
			else
				Restore(term)
				M.Search(term)
			end
		end }
	end
	panel.empty:SetText("")
	if #entries == 0 then
		entries[1] = { text = ns.T("Lista vazia: busque um item e clique em Salvar."), head = true }
	end
	if #ns.db.auctionHistory > 0 then
		entries[#entries + 1] = { text = ns.T("Últimas buscas"), head = true }
		for _, term in ipairs(ns.db.auctionHistory) do
			entries[#entries + 1] = { text = Describe(term), note = term.max and ns.T("até %s"):format(Money(term.max)) or "", click = function()
				Restore(term)
				M.Search(term)
			end }
		end
	end
	Fill(entries)
end

--- Histórico de um item na lista: preço por dia, o comum e o que você já postou. back refaz a lista de antes.
function M.History(itemKey, name, back)
	local key, entries = P.Key(itemKey), {}
	local first = offset
	viewing = true
	entries[1] = { text = "< " .. ns.T("Voltar"), click = function()
		viewing = nil
		offset = first
		back()
	end }
	entries[2] = { text = name, head = true }
	local common, days = P.Common(key)
	if common then entries[3] = { text = ns.T("Preço comum em %d dias"):format(days), note = Money(common) } end
	local function Add(points, compare)
		for _, point in ipairs(points) do
			local note = Money(point[2])
			if compare then note = ("%+d%%   "):format((point[2] / compare - 1) * 100 + 0.5) .. note end
			entries[#entries + 1] = { text = date("%d/%m", point[1] * 86400 + 43200), note = note }
		end
	end
	local seen, posts = P.History(key), P.Posts(key)
	entries[#entries + 1] = { text = #seen > 0 and ns.T("Menor preço de cada dia") or ns.T("Nenhum preço guardado ainda."), head = true }
	Add(seen, common)
	if #posts > 0 then
		entries[#entries + 1] = { text = ns.T("Você postou"), head = true }
		Add(posts)
	end
	offset = 0
	Fill(entries)
end

--- Linha de um resultado: clicar abre a compra na tela do jogo, com a confirmação dela.
local function Result(result)
	return { key = result.itemKey, note = result.totalQuantity .. "x  " .. Money(result.minPrice), click = function(button)
		if button == "RightButton" then
			local before = list
			return M.History(result.itemKey, Name(result.itemKey), function() Fill(before) end)
		end
		if AuctionHouseFrame and AuctionHouseFrame:IsShown() and C_AuctionHouse.GetItemKeyInfo(result.itemKey) then
			AuctionHouseFrame:SelectBrowseResult(result)
		end
	end }
end

--- O resultado serve para esta busca?
local function Fits(result, term)
	return result.totalQuantity > 0 and (not term.max or result.minPrice <= term.max)
end

local function ShowResults()
	if viewing then return end
	local entries, hidden = {}, 0
	for _, result in ipairs(searched.found) do
		if Fits(result, searched.term) then
			entries[#entries + 1] = Result(result)
		elseif result.totalQuantity > 0 then
			hidden = hidden + 1
		end
	end
	panel.status:SetText(hidden > 0 and ns.T("%d acima do seu preço"):format(hidden)
		or #entries > 0 and ns.T("Clique direito num item: histórico de preço") or "")
	Fill(entries, ns.T("Nada encontrado."))
end

--- Guarda a busca nas últimas, sem repetir.
local function Remember(term)
	local history, text = ns.db.auctionHistory, Describe(term)
	for i = #history, 1, -1 do
		if Describe(history[i]) == text then table.remove(history, i) end
	end
	table.insert(history, 1, term)
	history[HISTORY + 1] = nil
end

--- Procura na casa de leilões; vazio volta para a lista salva.
function M.Search(term)
	if not term or not isOpen then return ShowSaved() end
	Idle()
	P.Stop()
	Remember(term)
	local mine = { term = term, found = {} }
	searched = mine
	panel.status:SetText("")
	Fill({}, ns.T("Procurando..."))
	P.Query("browse", function()
		if searched ~= mine then return end
		mine.waiting = true
		P.Browse(M.Build(term))
	end)
end

--- Procura o próximo item de "Buscar tudo", ou mostra o resultado.
local function SweepNext()
	local mine = sweep
	mine.index = mine.index + 1
	local term = mine.terms[mine.index]
	local entries = {}
	for _, hit in ipairs(mine.hits) do entries[#entries + 1] = hit end
	if not term then
		sweep = nil
		panel.status:SetText(ns.T("%d de %d itens à venda no seu preço."):format(mine.sold, #mine.terms))
		return Fill(entries, ns.T("Nada encontrado."))
	end
	panel.status:SetText(ns.T("Procurando %d de %d..."):format(mine.index, #mine.terms))
	Fill(entries)
	P.Query("browse", function()
		if sweep ~= mine then return end
		mine.waiting = true
		P.Browse(M.Build(term))
	end)
	-- sem resposta em 15 s, segue para o próximo
	local index = mine.index
	C_Timer.After(15, function()
		if sweep == mine and mine.index == index then
			table.insert(mine.hits, { text = Describe(term), note = ns.T("sem resposta"), head = true })
			SweepNext()
		end
	end)
end

--- Procura a lista inteira, um item por vez, e fica com o mais barato de cada um.
function M.Sweep()
	local terms = M.List().terms
	if not isOpen or #terms == 0 then return end
	Idle()
	P.Stop()
	offset = 0
	sweep = { terms = { unpack(terms) }, index = 0, hits = {}, sold = 0 }
	SweepNext()
end

local function Swept()
	local term, best = sweep.terms[sweep.index], nil
	for _, result in ipairs(C_AuctionHouse.GetBrowseResults()) do
		if Fits(result, term) and (not best or result.minPrice < best.minPrice) then best = result end
	end
	sweep.waiting = nil
	if best then
		sweep.sold = sweep.sold + 1
		table.insert(sweep.hits, Result(best))
	else
		table.insert(sweep.hits, { text = Describe(term), note = ns.T("nada no seu preço"), head = true })
	end
	SweepNext()
end

--- Chegaram resultados de uma busca por nome.
local function Browsed(added)
	if P.OnBrowse(added) then return end
	local wanted = sweep or searched
	if not (wanted and wanted.waiting) then return end
	local page = added or C_AuctionHouse.GetBrowseResults()
	wanted.seen = not sweep and wanted.seen or {}
	P.Page(page, wanted.seen)
	if sweep then return Swept() end
	if added then
		for _, result in ipairs(added) do searched.found[#searched.found + 1] = result end
	else
		searched.found = page
	end
	ShowResults()
end

--- Itens das bolsas que a casa de leilões aceita; os empilháveis do mesmo item somam numa linha.
function M.Bags()
	local entries, seen = {}, {}
	for bag = 0, 5 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local location = info and ItemLocation:CreateFromBagAndSlot(bag, slot)
			if location and C_Item.DoesItemExist(location) and C_AuctionHouse.IsSellItemValid(location, false) then
				local commodity = C_AuctionHouse.GetItemCommodityStatus(location) == Enum.ItemCommodityStatus.Commodity
				local entry = commodity and seen[info.itemID]
				if entry then
					entry.count = entry.count + info.stackCount
				else
					entry = { text = info.hyperlink, count = info.stackCount, id = info.itemID, location = location,
						commodity = commodity, key = C_AuctionHouse.GetItemKeyFromItem(location) }
					if commodity then seen[info.itemID] = entry end
					entries[#entries + 1] = entry
				end
			end
		end
	end
	return entries
end

local function ShowBags()
	if viewing then return end
	local entries = M.Bags()
	for _, entry in ipairs(entries) do
		entry.click = function(button)
			if button == "RightButton" then return M.History(entry.key, entry.text, ShowBags) end
			M.Pick(entry.location, entry, entry.commodity)
		end
		local price = P.Seen(P.Key(entry.key))
		entry.note = (entry.count > 1 and entry.count .. "x  " or "") .. (price and Money(price) or "")
	end
	Fill(entries, ns.T("Nada nas bolsas que dê para leiloar."))
end

--- Total, depósito e o que sobra; mudou algo, a confirmação pendente cai.
local function Total()
	local price, quantity = M.Parse(panel.price:GetText()), tonumber(panel.quantity:GetText())
	local text = ""
	if sell then
		if sell.sure then panel.lowest:SetText(sell.text or "") end
		sell.confirm, sell.sure = nil, nil
		if price and quantity and quantity >= 1 and quantity % 1 == 0 then
			local deposit
			if sell.commodity then
				deposit = C_AuctionHouse.CalculateCommodityDeposit(sell.itemID, ns.db.auctionDuration, quantity)
			elseif C_Item.DoesItemExist(sell.location) then
				deposit = C_AuctionHouse.CalculateItemDeposit(sell.location, ns.db.auctionDuration, quantity)
			end
			text = ns.T("Você recebe %s"):format(Money(math.floor(price * quantity * CUT)))
			if deposit then text = text .. "   " .. ns.T("Depósito %s"):format(Money(deposit)) end
		end
	end
	panel.post:SetText(ns.T("Postar"))
	panel.total:SetText(text)
end

--- Último preço guardado deste item, se for recente. Equipamento usa o do mesmo nível.
function M.Before(key)
	local before, days = P.Seen(P.Key(key))
	return before and days <= 14 and before or nil
end

--- Escolhe um item das bolsas e pergunta o preço atual à casa.
function M.Pick(location, entry, commodity)
	if not isOpen then return end
	local key = C_AuctionHouse.GetItemKeyFromItem(location)
	local mine = { location = location, itemID = key.itemID, key = key, commodity = commodity }
	sell = mine
	mine.vendor = select(11, C_Item.GetItemInfo(entry.text)) or 0
	mine.before = M.Before(key)
	panel.history:SetEnabled(true)
	mine.text = ns.T("Procurando...")
	panel.item:SetText(entry.text)
	panel.price:SetText("")
	panel.quantity:SetText(tostring(commodity and entry.count or 1))
	panel.lowest:SetText(mine.text)
	Total()
	P.Query("item", function()
		if sell ~= mine then return end
		mine.waiting = true
		C_AuctionHouse.SendSearchQuery(key, commodity and SORTS or ITEMS, true)
	end)
end

local function Same(a, b)
	return a and b and a.itemID == b.itemID and (a.itemLevel or 0) == (b.itemLevel or 0) and (a.itemSuffix or 0) == (b.itemSuffix or 0)
		and (a.battlePetSpeciesID or 0) == (b.battlePetSpeciesID or 0)
end

--- Percorre os resultados já carregados de um item: call(preço por unidade, é meu, resultado).
local function Each(key, commodity, call)
	local count = commodity and C_AuctionHouse.GetNumCommoditySearchResults(key.itemID) or C_AuctionHouse.GetNumItemSearchResults(key)
	for i = 1, count do
		local result
		if commodity then
			result = C_AuctionHouse.GetCommoditySearchResultInfo(key.itemID, i)
		else
			result = C_AuctionHouse.GetItemSearchResultInfo(key, i)
		end
		local price = result and (result.unitPrice or result.buyoutAmount)
		if price then call(price, result.containsOwnerItem or result.containsAccountItem or false, result) end
	end
end

--- Chegou o resultado da busca do item escolhido: preenche o preço sugerido.
local function Priced(commodity, id)
	if not (sell and sell.waiting) or sell.priced or sell.commodity ~= commodity then return end
	if commodity and id ~= sell.itemID or not commodity and not Same(id, sell.key) then return end
	local lowest, mine
	Each(sell.key, commodity, function(price, own)
		if not lowest or price < lowest or price == lowest and own then lowest, mine = price, own end
	end)
	sell.priced, sell.lowest = true, lowest -- não apaga depois o preço que você digitar
	P.Put(sell.key, lowest)
	sell.text = lowest and ns.T("Menor preço: %s"):format(Money(lowest)) or ns.T("Ninguém vendendo: escolha o preço.")
	panel.lowest:SetText(sell.text)
	-- sem ninguém vendendo, vale o último preço guardado
	local price = M.Suggest(lowest, mine) or sell.before
	if price then panel.price:SetText(("%.2f"):format(price / 10000)) end
	Total()
end

--- Motivo para estranhar um preço, ou nil.
function M.Risk(price, vendor, lowest, before)
	if vendor > 0 and price * CUT < vendor then return ns.T("O vendedor paga mais: %s."):format(Money(vendor)) end
	if lowest and price < lowest / 2 then return ns.T("Menos da metade do menor preço à venda.") end
	if before and price < before / 2 then return ns.T("Menos da metade do último preço visto: %s."):format(Money(before)) end
end

--- Envia uma postagem; precisa de um clique seu. confirm: a segunda etapa, quando o jogo pede. Devolve se ele pediu.
function M.Send(item, quantity, price, confirm)
	local house, days = C_AuctionHouse, ns.db.auctionDuration
	local needs
	if item.commodity then
		needs = (confirm and house.ConfirmPostCommodity or house.PostCommodity)(item.location, days, quantity, price)
	else
		needs = (confirm and house.ConfirmPostItem or house.PostItem)(item.location, days, quantity, nil, price)
	end
	sent = not needs and { P.Key(item.key), price } or nil
	return needs
end

--- Posta o item escolhido. Preço estranho ou pedido do jogo: o segundo clique confirma.
function M.Post()
	if not (sell and isOpen) then return end
	if not C_Item.DoesItemExist(sell.location) or C_Item.GetItemID(sell.location) ~= sell.itemID then
		return ns.Print(ns.T("o item mudou de lugar: escolha de novo."))
	end
	local price, quantity = M.Parse(panel.price:GetText()), tonumber(panel.quantity:GetText())
	if not price or not quantity or quantity < 1 or quantity % 1 ~= 0 then return ns.Print(ns.T("preencha preço e quantidade.")) end
	local args = sell.confirm
	if args then
		M.Send(sell, args[1], args[2], true)
		sell.confirm = nil
		panel.post:SetText(ns.T("Postar"))
		return
	end
	local risk = not sell.sure and M.Risk(price, sell.vendor, sell.lowest, sell.before)
	if risk then
		sell.sure = true
		panel.lowest:SetText(RED:format(risk))
		panel.post:SetText(ns.T("Postar assim"))
		return
	end
	if M.Send(sell, quantity, price) then
		sell.confirm = { quantity, price }
		panel.post:SetText(ns.T("Confirmar"))
	end
end

--- Meus leilões ativos.
local function Owned()
	local owned = {}
	for i = 1, C_AuctionHouse.GetNumOwnedAuctions() do
		local auction = C_AuctionHouse.GetOwnedAuctionInfo(i)
		if auction and auction.status == Enum.AuctionStatus.Active and not cancelled[auction.auctionID] then owned[#owned + 1] = auction end
	end
	return owned
end

--- Próximo leilão superado que dá para cancelar sem pagar (quem já tem lance fica de fora), e quantos são.
local function Beaten()
	local first, count = nil, 0
	for _, auction in ipairs(Owned()) do
		if live[auction.auctionID] and (auction.bidAmount or 0) == 0 and not auction.bidder then
			first, count = first or auction, count + 1
		end
	end
	return first, count
end

--- Lista dos meus leilões, com quem foi superado.
local function ShowOwned()
	local entries = {}
	for _, auction in ipairs(Owned()) do
		local price = auction.buyoutAmount or auction.bidAmount
		local below = live[auction.auctionID]
		local note = Money(price)
		if below then
			note = RED:format(ns.T("superado")) .. " " .. Money(below) .. " / " .. note
		elseif below == nil and price then
			-- ainda não conferido: pista pelo preço guardado
			local seen = P.Seen(P.Key(auction.itemKey))
			if seen and seen < price then note = ns.T("superado?") .. " " .. note end
		end
		local entry = { text = (auction.itemLink or Name(auction.itemKey)) .. (auction.quantity > 1 and " x" .. auction.quantity or ""), note = note }
		-- cancelar perde o depósito: o primeiro clique só arma
		entry.click = function()
			if not isOpen or not C_AuctionHouse.CanCancelAuction(auction.auctionID) then return end
			if entry.armed then
				C_AuctionHouse.CancelAuction(auction.auctionID)
			else
				entry.armed, entry.note = true, RED:format(ns.T("clique de novo para cancelar"))
				Draw()
			end
		end
		entries[#entries + 1] = entry
	end
	Fill(entries, ns.T("Você não tem leilões ativos."))
	local _, count = Beaten()
	panel.next:SetText(count > 0 and ns.T("Cancelar próximo (%d)"):format(count) or ns.T("Cancelar próximo"))
	panel.next:SetEnabled(count > 0 and not check)
	panel.verify:SetText(check and ns.T("Conferindo %d de %d"):format(check.index, #check.keys) or ns.T("Conferir preços"))
end

local function QueryOwned()
	P.Query("owned", function() C_AuctionHouse.QueryOwnedAuctions(SORTS) end)
end

local function CheckNext()
	local mine = check
	mine.index, mine.waiting = mine.index + 1, nil
	local key = mine.keys[mine.index]
	if not key then
		check = nil
		return mode == 3 and ShowOwned()
	end
	if mode == 3 then ShowOwned() end
	-- o jogo aceita até 100 buscas de item por minuto: 0,7 s entre elas fica abaixo disso
	C_Timer.After(0.7, function()
		if check ~= mine then return end
		P.Query("check", function()
			if check ~= mine then return end
			mine.waiting = true
			C_AuctionHouse.SendSearchQuery(key, mine.commodity[mine.index] and SORTS or ITEMS, true)
		end)
	end)
	local index = mine.index
	C_Timer.After(12, function()
		if check == mine and mine.index == index then CheckNext() end
	end)
end

--- Confere, item por item, se alguém está vendendo mais barato que eu.
function M.Check()
	if not isOpen or check then return end
	check = { keys = {}, commodity = {}, index = 0 }
	for _, auction in ipairs(Owned()) do
		local known
		for _, key in ipairs(check.keys) do known = known or Same(key, auction.itemKey) end
		local info = not known and C_AuctionHouse.GetItemKeyInfo(auction.itemKey)
		if info then
			check.keys[#check.keys + 1] = auction.itemKey
			check.commodity[#check.keys] = info.isCommodity
		end
	end
	wipe(live)
	CheckNext()
end

--- Resposta da conferência de um item.
local function Checked(commodity, id)
	local key = check and check.waiting and check.keys[check.index]
	if not key or check.commodity[check.index] ~= commodity then return end
	if commodity and id ~= key.itemID or not commodity and not Same(id, key) then return end
	local low, own = nil, {}
	Each(key, commodity, function(price, mine, result)
		if mine then
			own[result.auctionID] = price
		elseif not low or price < low then
			low = price
		end
	end)
	for _, auction in ipairs(Owned()) do
		if Same(auction.itemKey, key) then
			local price = own[auction.auctionID] or auction.buyoutAmount
			live[auction.auctionID] = low and price and low < price and low or false
		end
	end
	CheckNext()
end

--- Um clique, um leilão superado cancelado.
function M.CancelNext()
	local auction = isOpen and not check and Beaten()
	if not auction or not C_AuctionHouse.CanCancelAuction(auction.auctionID) then return end
	C_AuctionHouse.CancelAuction(auction.auctionID)
	cancelled[auction.auctionID] = true
	ShowOwned()
end

--- Rodapé: andamento ou hora da busca completa.
local function Footer()
	if not panel then return end
	local count, last = P.Scanning(), P.LastScan()
	panel.scan:SetText(count and ns.T("Parar") or ns.T("Busca completa"))
	if count then
		panel.scanned:SetText(ns.T("Lendo: %d resultados"):format(count))
	elseif P.last and not P.last.done then
		panel.scanned:SetText(ns.T("Parou em %d resultados (guardados)."):format(P.last.count))
	elseif last then
		panel.scanned:SetText(ns.T("Preços de %s"):format(date("%d/%m %H:%M", last)))
	else
		panel.scanned:SetText(ns.T("Guarda o preço de tudo à venda."))
	end
end

--- Botão da busca completa: começa, ou para a que está rodando.
function M.Scan()
	if P.Scanning() then return P.Stop() end
	if not isOpen then return end
	local wait = P.Cooldown()
	if wait > 0 then return ns.Print(ns.T("busca completa de novo em %d min."):format(math.ceil(wait / 60))) end
	-- a busca completa usa a mesma lista de resultados do jogo: a busca por nome sai da tela
	if mode == 1 then ShowSaved() else Idle() end
	P.Start()
end

--- Troca de aba: 1 comprar, 2 vender, 3 meus leilões, 4 vender em lote.
function M.Show(tab)
	mode, offset, sell, visible = tab, 0, nil, LAYOUT[tab][2]
	Idle()
	rows[1]:SetPoint("TOPLEFT", 12, LAYOUT[tab][1])
	for i, button in ipairs(panel.tabs) do button:SetEnabled(i ~= tab) end
	for i, widgets in ipairs(panel.parts) do
		for _, widget in ipairs(widgets) do widget:SetShown(tab == i) end
	end
	panel.empty:SetPoint("TOPLEFT", 16, LAYOUT[tab][1] - 4)
	if tab == 1 then
		ShowSaved()
	elseif tab == 2 then
		panel.item:SetText(ns.T("Clique num item abaixo."))
		panel.lowest:SetText("")
		panel.total:SetText("")
		panel.history:SetEnabled(false)
		ShowBags()
	elseif tab == 4 then
		ns.modules.auctionbatch.Show()
	else
		ShowOwned()
		if isOpen then QueryOwned() end
	end
	Footer()
end

local function Button(parent, label, width, point, x, y, onClick)
	local button = ns.Flat(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"), "button")
	button:SetSize(width, 22)
	button:SetPoint(point, x, y)
	button:SetText(label)
	button:SetScript("OnClick", onClick)
	return button
end

local function Input(parent, width, x, y)
	local box = ns.Flat(CreateFrame("EditBox", nil, parent, "InputBoxTemplate"), "input")
	box:SetSize(width, 22)
	box:SetPoint("TOPLEFT", x, y)
	box:SetAutoFocus(false)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	return box
end

local function Label(parent, font, x, y, text)
	local label = parent:CreateFontString(nil, "OVERLAY", font)
	label:SetPoint("TOPLEFT", x, y)
	label:SetText(text or "")
	return label
end

--- Salva a busca dos campos na lista escolhida; a mesma busca troca os filtros.
function M.Save(term)
	term = term or Read()
	if not term then return end
	local terms = M.List().terms
	for i, saved in ipairs(terms) do
		if saved.text == term.text and (saved.cat and saved.cat.name) == (term.cat and term.cat.name) then
			terms[i] = term
			return ShowSaved()
		end
	end
	if #terms >= TERMS then return ns.Print(ns.T("a lista já tem %d itens."):format(TERMS)) end
	terms[#terms + 1] = term
	ShowSaved()
end

--- Cria uma lista (até 20) e a deixa escolhida. Uma com o mesmo nome é trocada.
function M.AddList(name, terms)
	local lists = ns.db.auctionLists
	M.List()
	for i, saved in ipairs(lists) do
		if name and saved.name == name then
			saved.terms, ns.db.auctionListIndex = terms, i
			return true
		end
	end
	if #lists >= LISTS then
		ns.Print(ns.T("já são %d listas: apague uma."):format(LISTS))
		return false
	end
	lists[#lists + 1] = { name = name or ns.T("Lista %d"):format(#lists + 1), terms = terms or {} }
	ns.db.auctionListIndex = #lists
	return true
end

local function CreateBuy()
	local T = ns.T
	local function Go() M.Search(Read()) end
	local function Enter(box)
		box:ClearFocus()
		Go()
	end
	panel.search = Input(panel, 180, 18, -66)
	panel.search:SetScript("OnEnterPressed", Enter)
	local find = Button(panel, T("Buscar"), 58, "TOPLEFT", 204, -66, Go)
	local save = Button(panel, T("Salvar"), 54, "TOPLEFT", 264, -66, function() M.Save() end)

	local upTo = Label(panel, "GameFontDisableSmall", 12, -99, T("Até (ouro)"))
	panel.max = Input(panel, 52, 72, -94)
	panel.max:SetScript("OnEnterPressed", Enter)
	local from = Label(panel, "GameFontDisableSmall", 132, -99, T("Nível"))
	panel.level = Input(panel, 34, 164, -94)
	panel.level:SetScript("OnEnterPressed", Enter)
	panel.quality = Button(panel, T(QUALITY[0]), 116, "TOPLEFT", 202, -94, function(self)
		quality = (quality + 1) % 4
		self:SetText(T(QUALITY[quality]))
	end)

	panel.category = Button(panel, T("Todas as categorias"), 306, "TOPLEFT", 12, -122, PickCategory)

	local function Turn(step)
		return function()
			ns.db.auctionListIndex = (ns.db.auctionListIndex - 1 + step) % #ns.db.auctionLists + 1
			ShowSaved()
		end
	end
	local back = Button(panel, "<", 22, "TOPLEFT", 12, -150, Turn(-1))
	panel.name = Input(panel, 104, 42, -150)
	panel.name:SetMaxLetters(30)
	panel.name:SetScript("OnEnterPressed", function(box)
		local name = strtrim(box:GetText() or "")
		if name ~= "" then M.List().name = name end
		box:SetText(M.List().name)
		box:ClearFocus()
	end)
	local forward = Button(panel, ">", 22, "TOPLEFT", 150, -150, Turn(1))
	local add = Button(panel, "+", 22, "TOPLEFT", 176, -150, function()
		if M.AddList() then
			ShowSaved()
			panel.name:SetFocus()
			panel.name:HighlightText()
		end
	end)
	-- apagar uma lista com itens pede o segundo clique
	local armed
	local remove = Button(panel, "x", 22, "TOPLEFT", 200, -150, function()
		local current = M.List()
		if #current.terms > 0 and armed ~= current then
			armed = current
			panel.status:SetText(RED:format(T("Clique de novo para apagar a lista.")))
			return
		end
		table.remove(ns.db.auctionLists, ns.db.auctionListIndex)
		ShowSaved()
	end)
	local all = Button(panel, T("Buscar tudo"), 92, "TOPLEFT", 226, -150, M.Sweep)
	panel.status = Label(panel, "GameFontDisableSmall", 14, -182)
	return { panel.search, find, save, upTo, panel.max, from, panel.level, panel.quality, panel.category, back, panel.name, forward, add, remove, all, panel.status }
end

local function CreateSell()
	local T = ns.T
	panel.item = Label(panel, "GameFontHighlight", 12, -68)
	panel.lowest = Label(panel, "GameFontDisableSmall", 12, -86)
	local priceName = Label(panel, "GameFontDisableSmall", 12, -108, T("Preço (ouro)"))
	panel.price = Input(panel, 90, 92, -102)
	local countName = Label(panel, "GameFontDisableSmall", 194, -108, T("Qtd."))
	panel.quantity = Input(panel, 80, 230, -102)
	panel.price:SetScript("OnTextChanged", Total)
	panel.quantity:SetScript("OnTextChanged", Total)
	local duration
	duration = Button(panel, DURATIONS[ns.db.auctionDuration], 60, "TOPLEFT", 12, -130, function()
		ns.db.auctionDuration = ns.db.auctionDuration % 3 + 1
		duration:SetText(DURATIONS[ns.db.auctionDuration])
		Total()
	end)
	duration:SetScript("OnShow", function(self) self:SetText(DURATIONS[ns.db.auctionDuration]) end) -- a aba Lote também muda
	panel.history = Button(panel, T("Histórico"), 90, "TOPLEFT", 78, -130, function()
		if sell then M.History(sell.key, panel.item:GetText(), ShowBags) end
	end)
	panel.post = Button(panel, T("Postar"), 110, "TOPRIGHT", -12, -130, M.Post)
	panel.total = Label(panel, "GameFontHighlightSmall", 12, -160)
	return { panel.item, panel.lowest, priceName, panel.price, countName, panel.quantity, duration, panel.history, panel.total, panel.post }
end

local function CreateOwned()
	local T = ns.T
	panel.verify = Button(panel, T("Conferir preços"), 150, "TOPLEFT", 12, -66, M.Check)
	panel.next = Button(panel, T("Cancelar próximo"), 150, "TOPLEFT", 168, -66, M.CancelNext)
	local hint = Label(panel, "GameFontDisableSmall", 12, -96, T("Cancelar perde o depósito. Um clique cancela um superado."))
	return { panel.verify, panel.next, hint }
end

--- Monta o painel uma vez.
local function Create()
	local T = ns.T
	panel = CreateFrame("Frame", "MVSMPVPAuction", UIParent)
	ns.Skin(panel)
	panel:SetSize(330, 538) -- a mesma altura da casa de leilões
	panel:SetFrameStrata("HIGH")
	panel:Hide()
	ns.Flat(CreateFrame("Button", nil, panel, "UIPanelCloseButton"), "close"):SetPoint("TOPRIGHT", -4, -4)
	local title = Label(panel, "GameFontNormal", 12, -12, T("Leilões"))
	ns.ClassText(title)
	ns.Font(title, 16)

	panel.tabs = {}
	for place, tab in ipairs({ { 1, T("Comprar") }, { 2, T("Vender") }, { 4, T("Lote") }, { 3, T("Meus") } }) do
		panel.tabs[tab[1]] = Button(panel, tab[2], 75, "TOPLEFT", 12 + (place - 1) * 77, -36, function() M.Show(tab[1]) end)
	end
	panel.parts = { CreateBuy(), CreateSell(), CreateOwned(), ns.modules.auctionbatch.Create(panel, Button, Label) }

	panel.scan = Button(panel, T("Busca completa"), 110, "BOTTOMRIGHT", -12, 12, M.Scan)
	panel.scanned = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	panel.scanned:SetPoint("BOTTOMLEFT", 14, 18)

	panel.empty = Label(panel, "GameFontDisable", 16, -180)
	panel.empty:SetWidth(298)
	rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, panel)
		row:SetSize(306, HEIGHT)
		if i > 1 then row:SetPoint("TOPLEFT", rows[i - 1], "BOTTOMLEFT") end
		ns.modules.lines.Add(row, nil, -4, -1, 4, 1)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		local light = row:CreateTexture(nil, "HIGHLIGHT")
		light:SetAllPoints()
		light:SetColorTexture(1, 1, 1, 0.08)
		row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.right:SetPoint("RIGHT", -2, 0)
		row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		row.left:SetPoint("LEFT", 2, 0)
		row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
		row.left:SetJustifyH("LEFT")
		row.left:SetWordWrap(false)
		ns.modules.own.Grip(row, panel)
		row:SetScript("OnClick", function(self, button) if self.entry and self.entry.click then self.entry.click(button) end end)
		rows[i] = row
	end
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta * 3
		Draw()
	end)
	list, offset, visible = {}, 0, ROWS
	P.onChange = Footer
	ns.modules.own.Add(panel, { lock = { -32, -8 }, home = function()
		if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
			panel:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 4, 0)
		else
			panel:SetPoint("CENTER")
		end
	end })
	-- uma busca feita na tela do jogo troca os resultados: os da tela daqui ficam como estão
	P.onForeign = function()
		if searched then
			if searched.waiting and #searched.found == 0 then Fill({}, ns.T("Parou: outra busca foi feita na tela do jogo.")) end
			searched.waiting = nil
		end
		if sweep then
			Idle()
			panel.status:SetText(ns.T("Parou: outra busca foi feita na tela do jogo."))
		end
	end
end

--- Mostra o painel onde você o deixou, ao lado da casa de leilões ou, no teste, no meio da tela.
function M.Open()
	if not panel then Create() end
	ns.modules.own.Place(panel)
	panel:Show()
	M.Show(mode or 1)
end

local function Opened()
	if isOpen then return end
	isOpen = true
	for _, event in ipairs(LIVE) do events:RegisterEvent(event) end
	-- a janela do jogo é carregada nesta mesma hora: um quadro depois ela já existe
	C_Timer.After(0, function() if isOpen then M.Open() end end)
	-- busca automática, se ligada: depois das buscas que o jogo faz ao abrir, e só com preços de mais de 6 horas
	C_Timer.After(2, function()
		if isOpen and ns.db.auctionAutoScan and not searched and not sweep and time() - (P.LastScan() or 0) > 6 * 3600 then P.Start() end
	end)
end

local function Closed()
	isOpen, sell, check, sent = false, nil, nil, nil
	ns.modules.auctionbatch.Stop()
	Idle()
	P.Stop()
	P.Drop()
	wipe(live)
	wipe(cancelled)
	for _, event in ipairs(LIVE) do events:UnregisterEvent(event) end
	if panel then panel:Hide() end
	P.Trim()
end

local function OnEvent(_, event, arg1)
	if event == "AUCTION_HOUSE_SHOW" then
		-- o Auctionator monta as abas neste mesmo evento: meio segundo depois elas já existem
		if ns.db.auctionSkin and C_AddOns.IsAddOnLoaded("Auctionator") then C_Timer.After(0.5, M.SkinAuctionator) end
		if ns.Enabled("auction") then Opened() end
		return
	end
	if event == "AUCTION_HOUSE_CLOSED" then return Closed() end
	if event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then return P.Flush() end
	if event == "AUCTION_HOUSE_BROWSE_FAILURE" then return P.Stop() end
	if not panel then return end
	if event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then return Browsed() end
	if event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then return Browsed(arg1) end
	if event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_UPDATED" then
		local commodity = event == "COMMODITY_SEARCH_RESULTS_UPDATED"
		Checked(commodity, arg1)
		ns.modules.auctionbatch.Answer(commodity, arg1)
		return Priced(commodity, arg1)
	end
	if event == "AUCTION_HOUSE_AUCTION_CREATED" and sent then
		P.Posted(sent[1], sent[2])
		sent = nil
	elseif event == "AUCTION_HOUSE_SHOW_ERROR" or event == "AUCTION_HOUSE_POST_ERROR" then
		sent = nil
	end
	ns.modules.auctionbatch.OnEvent(event)
	if not panel:IsShown() then return end
	if event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
		if mode == 1 or mode == 3 then DrawSoon() end
	elseif mode == 2 then
		if event == "BAG_UPDATE_DELAYED" or event == "AUCTION_HOUSE_AUCTION_CREATED" then ShowBags() end
	elseif mode == 3 then
		if event == "OWNED_AUCTIONS_UPDATED" then
			ShowOwned()
		elseif event == "AUCTION_CANCELED" then
			QueryOwned()
		end
	end
end

-- as abas que o Auctionator cria dentro da casa de leilões
local AUCTIONATOR = { "AuctionatorShoppingFrame", "AuctionatorSellingFrame", "AuctionatorCancellingFrame", "AuctionatorConfigFrame" }
local skinned = setmetatable({}, { __mode = "k" })

--- Que componente clássico é este, se for um.
local function Kind(frame)
	local kind = frame:GetObjectType()
	if kind == "CheckButton" then return frame:GetNormalTexture() and "check" end
	if kind == "Button" and frame.Left and frame.Middle and frame.Right then return "button" end
	if kind == "EditBox" and frame.Left and frame.Right then return "input" end
	if frame.Background and frame.Arrow then return "dropdown" end
	if kind == "Frame" and frame.NineSlice then return "inset" end
end

local function Walk(frame)
	for _, child in ipairs({ frame:GetChildren() }) do
		if not child:IsForbidden() then
			if not skinned[child] then
				skinned[child] = true
				local kind = Kind(child)
				if kind then ns.Flat(child, kind) end
			end
			Walk(child)
		end
	end
end

--- Aplica o visual do addon nas telas do Auctionator (uma vez por componente; as linhas das listas ficam como estão).
function M.SkinAuctionator()
	for _, name in ipairs(AUCTIONATOR) do
		if _G[name] then Walk(_G[name]) end
	end
end

--- Botão de teste das opções: o painel no meio da tela, sem precisar ir à casa de leilões.
function M.Test()
	M.Open()
end

--- O preço de hoje perto do comum: "12g (+20%)"; nil sem dias suficientes.
local function Usual(key, price)
	local common, days = P.Common(key)
	if not common then return end
	return ns.T("Preço comum em %d dias"):format(days), Money(common) .. (" (%+d%%)"):format((price / common - 1) * 100 + 0.5)
end

local function Age(days)
	return days == 0 and ns.T("hoje") or ns.T("há %d dia(s)"):format(days)
end

--- Preço guardado no tooltip e, se você tem mais de um nas bolsas, quanto vale tudo. Equipamento usa o do nível dele.
local function Tooltip(tooltip, data)
	if not ns.db.auctionTooltip or not data or not data.id or issecretvalue(data.id) then return end
	local key, label = data.id, ns.T("Leilão, menor preço visto")
	local _, link = TooltipUtil.GetDisplayedItem(tooltip)
	if link and not issecretvalue(link) and C_Item.IsEquippableItem(link) then
		local level = C_Item.GetDetailedItemLevelInfo(link)
		local exact = level and ("g:%d:%d"):format(data.id, level)
		if exact and P.Seen(exact) then key, label = exact, ns.T("Leilão, menor preço no nível %d"):format(level) end
	end
	local price, days = P.Seen(key)
	if not price then return end
	tooltip:AddDoubleLine(label, Money(price) .. " (" .. Age(days) .. ")", 0.6, 0.8, 1, 1, 1, 1)
	local name, usual = Usual(key, price)
	if name then tooltip:AddDoubleLine(name, usual, 0.6, 0.8, 1, 1, 1, 1) end
	local count = C_Item.GetItemCount(data.id)
	if count and not issecretvalue(count) and count > 1 and key == data.id then
		tooltip:AddDoubleLine(ns.T("Os %d das bolsas"):format(count), Money(price * count), 0.6, 0.8, 1, 1, 1, 1)
	end
end

--- Mascotes têm outro tooltip.
local function PetTooltip(species)
	if not ns.db.auctionTooltip or not species or issecretvalue(species) or species <= 0 then return end
	local price, days = P.Seen("p:" .. species)
	if price then
		BattlePetTooltipTemplate_AddTextLine(BattlePetTooltip, ns.T("Leilão, menor preço visto") .. "  " .. Money(price) .. " (" .. Age(days) .. ")", 0.6, 0.8, 1)
	end
end

-- peças que o lote usa
M.kit = { Fill = Fill, Draw = Draw, Money = Money, Same = Same, Each = Each, DURATIONS = DURATIONS, RED = RED,
	IsOpen = function() return isOpen end, Mode = function() return mode end,
	Viewing = function() return viewing end,
	Ask = function(key, commodity) C_AuctionHouse.SendSearchQuery(key, commodity and SORTS or ITEMS, true) end }

--- Escuta a casa de leilões e mostra o preço guardado no tooltip.
function M.Init()
	SORTS = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
	ITEMS = { { sortOrder = Enum.AuctionHouseSortOrder.Buyout, reverseSort = false } }
	events:RegisterEvent("AUCTION_HOUSE_SHOW")
	events:SetScript("OnEvent", OnEvent)
	Migrate()
	P.Migrate()
	if not ns.Enabled("auction") then return end
	P.Init(SORTS)
	events:RegisterEvent("AUCTION_HOUSE_CLOSED")
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, Tooltip)
	if BattlePetToolTip_Show then hooksecurefunc("BattlePetToolTip_Show", PetTooltip) end
end
