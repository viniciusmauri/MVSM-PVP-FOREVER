-- Venda em lote: marque os itens, confira o preço de todos de uma vez e poste um a um, sempre no mesmo botão.
-- O jogo exige um clique por postagem, então o lote não posta sozinho. Preço estranho fica de fora até você vender à mão.
local _, ns = ...

local M = {}
ns.modules.auctionbatch = M
local P = ns.prices

local FRESH, WAIT = 300, 10 -- segundos em que um preço conferido vale; espera pela resposta de uma postagem
local CHECK = "|TInterface\\Buttons\\UI-CheckBox-Check:16|t "
local BLANK = "|TInterface\\Common\\spacer:16|t "

local panel, status, verify, post, duration, toggle
local entries = {}
local quotes = {} -- item exato -> { price, why, at }: o preço conferido ou por que ele fica de fora
local check -- conferência em andamento: { list, index, waiting }
local pending -- postagem enviada, sem resposta: { entry, confirm }
local posted, failed = 0, {} -- já postados; peças que a casa recusou, por GUID

local function kit()
	return ns.modules.auction.kit
end

--- O item exato, com o sufixo.
local function Exact(key)
	return P.Key(key) .. "/" .. (key.itemSuffix or 0)
end

local function Quote(entry)
	local quote = quotes[Exact(entry.key)]
	return quote and time() - quote.at < FRESH and quote or nil
end

local function Marked(entry)
	return ns.db.auctionBatch[P.Key(entry.key)] and not failed[entry.guid]
end

--- Próxima postagem pronta, quantas são e quanto rendem.
local function Ready()
	local first, count, total = nil, 0, 0
	for _, entry in ipairs(entries) do
		local quote = Marked(entry) and not (pending and pending.entry.guid == entry.guid) and Quote(entry)
		if quote and quote.price then
			first, count, total = first or entry, count + 1, total + quote.price * entry.count
		end
	end
	return first, count, total
end

local function Paint()
	if not panel or kit().Mode() ~= 4 or kit().Viewing() then return end
	local T, marked = ns.T, 0
	for _, entry in ipairs(entries) do
		local on = Marked(entry)
		if on then marked = marked + 1 end
		local quote = on and Quote(entry)
		entry.text = (on and CHECK or BLANK) .. entry.link .. (entry.count > 1 and " x" .. entry.count or "")
		entry.head = not on
		if failed[entry.guid] then
			entry.note = kit().RED:format(T("recusado"))
		elseif quote then
			entry.note = quote.price and kit().Money(quote.price) or kit().RED:format(quote.why)
		else
			local seen = P.Seen(P.Key(entry.key))
			entry.note = seen and "|cff999999" .. kit().Money(seen) .. "|r" or ""
		end
	end
	kit().Fill(entries, T("Nada nas bolsas que dê para leiloar."))
	local _, count, total = Ready()
	verify:SetText(check and T("Conferindo %d de %d"):format(check.index, #check.list) or T("Conferir preços"))
	verify:SetEnabled(marked > 0 and not check)
	toggle:SetText(marked > 0 and T("Desmarcar") or T("Marcar tudo"))
	post:SetText(pending and pending.confirm and T("Confirmar") or T("Postar próximo (%d)"):format(count))
	post:SetEnabled(pending and pending.confirm and true or not pending and not check and count > 0)
	if pending and not pending.confirm then
		status:SetText(T("Postando..."))
	elseif count > 0 then
		status:SetText(T("%d prontos: você recebe %s"):format(count, kit().Money(math.floor(total * 0.95))))
	elseif posted > 0 then
		status:SetText(T("%d postados."):format(posted))
	else
		status:SetText(marked > 0 and T("%d marcados. Confira os preços."):format(marked) or T("Clique nos itens que quer vender."))
	end
end

--- Relê as bolsas; marcas e preços conferidos continuam.
local function Reload()
	entries = ns.modules.auction.Bags()
	for _, entry in ipairs(entries) do
		entry.link, entry.guid = entry.text, C_Item.GetItemGUID(entry.location)
		entry.click = function(button)
			if button == "RightButton" then return ns.modules.auction.History(entry.key, entry.link, M.Show) end
			if pending and pending.confirm then pending = nil end -- mudou de ideia
			local key = P.Key(entry.key)
			ns.db.auctionBatch[key] = not Marked(entry) or nil
			failed[entry.guid] = nil
			Paint()
		end
	end
	Paint()
end

--- Aba Lote.
function M.Show()
	posted = 0
	if pending and pending.confirm then pending = nil end
	Reload()
end

--- Preço para postar, ou o motivo de ficar de fora.
local function Judge(entry, lowest, mine)
	local T, auction = ns.T, ns.modules.auction
	local before = auction.Before(entry.key)
	local price = auction.Suggest(lowest, mine) or before
	if not price then return { why = T("sem preço"), at = time() } end
	local vendor = select(11, C_Item.GetItemInfo(entry.link)) or 0
	if vendor > 0 and price * 0.95 < vendor then return { why = T("vendedor paga mais"), at = time() } end
	if auction.Risk(price, vendor, lowest, before) then return { why = T("preço caiu demais"), at = time() } end
	return { price = price, at = time() }
end

local function Next()
	local mine = check
	mine.index, mine.waiting = mine.index + 1, nil
	local entry, index = mine.list[mine.index], mine.index
	if not entry then
		check = nil
		return Paint()
	end
	Paint()
	-- até 100 buscas por minuto, como na conferência dos seus leilões
	C_Timer.After(0.7, function()
		if check ~= mine then return end
		P.Query("batch", function()
			if check ~= mine or mine.index ~= index then return end
			mine.waiting = true
			kit().Ask(entry.key, entry.commodity)
		end)
	end)
	C_Timer.After(12, function()
		if check == mine and mine.index == index then
			quotes[Exact(entry.key)] = { why = ns.T("sem resposta"), at = time() }
			Next()
		end
	end)
end

--- Pergunta à casa o preço de cada item marcado, um por vez.
function M.Check()
	if check or pending and not pending.confirm or not kit().IsOpen() then return end
	pending = nil
	local seen = {}
	check = { list = {}, index = 0 }
	for _, entry in ipairs(entries) do
		local exact = Exact(entry.key)
		if Marked(entry) and not seen[exact] then
			seen[exact], quotes[exact] = true, nil
			table.insert(check.list, entry)
		end
	end
	Next()
end

--- Chegou a resposta de uma busca de item.
function M.Answer(commodity, id)
	local entry = check and check.waiting and check.list[check.index]
	if not entry or entry.commodity ~= commodity then return end
	if commodity and id ~= entry.key.itemID or not commodity and not kit().Same(id, entry.key) then return end
	local lowest, mine
	kit().Each(entry.key, commodity, function(price, own)
		if not lowest or price < lowest or price == lowest and own then lowest, mine = price, own end
	end)
	-- a comparação usa o preço de antes desta busca
	quotes[Exact(entry.key)] = Judge(entry, lowest, mine)
	P.Put(entry.key, lowest)
	Next()
end

--- Um clique, uma postagem.
function M.Post()
	if not kit().IsOpen() or check then return end
	local again = pending and pending.confirm
	if pending and not again then return end
	local entry = again and pending.entry or Ready()
	if not entry then return end
	-- a peça pode ter mudado de lugar desde a última leitura
	if not C_Item.DoesItemExist(entry.location) or C_Item.GetItemGUID(entry.location) ~= entry.guid then
		pending = nil
		return Reload()
	end
	if not C_AuctionHouse.IsThrottledMessageSystemReady() then return status:SetText(ns.T("Espere um instante e clique de novo.")) end
	local quote = again and pending.quote or Quote(entry)
	local mine = { entry = entry, quote = quote }
	pending = mine
	mine.confirm = ns.modules.auction.Send(entry, entry.count, quote.price, again) and not again
	Paint()
	if mine.confirm then return end
	-- sem resposta: não posta a mesma peça de novo sozinho
	C_Timer.After(WAIT, function()
		if pending == mine then
			failed[entry.guid], pending = true, nil
			Paint()
		end
	end)
end

--- Respostas da casa e mudanças nas bolsas.
function M.OnEvent(event)
	if not panel then return end
	if event == "AUCTION_HOUSE_AUCTION_CREATED" then
		if pending then posted, pending = posted + 1, nil end
	elseif event == "AUCTION_HOUSE_SHOW_ERROR" or event == "AUCTION_HOUSE_POST_ERROR" then
		if not pending then return end
		failed[pending.entry.guid], pending = true, nil
		return Paint()
	elseif event ~= "BAG_UPDATE_DELAYED" then
		return
	end
	if kit().Mode() == 4 and panel:IsShown() then Reload() end
end

--- A casa fechou: preços conferidos não valem para a próxima visita.
function M.Stop()
	check, pending = nil, nil
	wipe(quotes)
	wipe(failed)
end

--- Monta a aba; Button e Label são os do painel de leilões.
function M.Create(parent, Button, Label)
	local T = ns.T
	panel = parent
	toggle = Button(panel, T("Marcar tudo"), 96, "TOPLEFT", 12, -66, function()
		local any
		for _, entry in ipairs(entries) do any = any or Marked(entry) end
		for _, entry in ipairs(entries) do ns.db.auctionBatch[P.Key(entry.key)] = not any or nil end
		wipe(failed)
		Paint()
	end)
	verify = Button(panel, T("Conferir preços"), 150, "TOPLEFT", 112, -66, M.Check)
	duration = Button(panel, kit().DURATIONS[ns.db.auctionDuration], 50, "TOPLEFT", 266, -66, function(self)
		ns.db.auctionDuration = ns.db.auctionDuration % 3 + 1
		self:SetText(kit().DURATIONS[ns.db.auctionDuration])
	end)
	duration:SetScript("OnShow", function(self) self:SetText(kit().DURATIONS[ns.db.auctionDuration]) end)
	post = Button(panel, T("Postar próximo (%d)"):format(0), 304, "TOPLEFT", 12, -92, M.Post)
	status = Label(panel, "GameFontDisableSmall", 14, -124)
	return { toggle, verify, duration, post, status }
end
