-- Itens da sessão de farm: o que foi saqueado, quantos e quanto vale, do mais valioso para o menos.
local _, ns = ...

local M = ns.modules.gold

local ROWS, HEIGHT = 8, 20
local list
local offset = 0

--- Soma um saque à lista. Itens que empilham valem pelo id; equipamento, pelo link inteiro.
function M.AddItem(items, link, count, value)
	local _, _, _, _, _, _, _, stack = C_Item.GetItemInfo(link)
	local key = stack and stack > 1 and link:match("item:(%d+)") or link
	local item = items[key]
	if not item then
		item = { link = link, count = 0, value = 0 }
		items[key] = item
	end
	item.count = item.count + count
	item.value = item.value + value
end

--- Lista em ordem de valor; empate fica pela quantidade e depois pelo link, para não trocar de lugar sozinho.
function M.Sorted(items)
	local sorted = {}
	for _, item in pairs(items) do sorted[#sorted + 1] = item end
	table.sort(sorted, function(a, b)
		if a.value ~= b.value then return a.value > b.value end
		if a.count ~= b.count then return a.count > b.count end
		return a.link < b.link
	end)
	return sorted
end

--- Valor curto: ouro inteiro a partir de 1g, prata abaixo disso.
function M.Coin(copper)
	if copper <= 0 then return "-" end
	if copper >= 10000 then return BreakUpLargeNumbers(math.floor(copper / 10000)) .. "g" end
	if copper >= 100 then return math.floor(copper / 100) .. "s" end
	return math.floor(copper) .. "c"
end

local function Tooltip(row)
	local item = row.item
	if not item then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetHyperlink(item.link)
	GameTooltip:AddDoubleLine(ns.T("Quantidade"), item.count, 0.7, 0.7, 0.7, 1, 1, 1)
	GameTooltip:AddDoubleLine(ns.T("Valor somado"), M.Coin(item.value), 0.7, 0.7, 0.7, 1, 1, 1)
	GameTooltip:Show()
end

local function Row(index)
	local row = CreateFrame("Frame", nil, list)
	row:SetSize(194, HEIGHT)
	row:SetPoint("TOPLEFT", 8, -8 - (index - 1) * HEIGHT)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(16, 16)
	row.icon:SetPoint("LEFT")
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.value:SetPoint("RIGHT")
	row.value:SetJustifyH("RIGHT")
	ns.Font(row.value, 13)
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
	row.name:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	ns.Font(row.name, 13)
	row:EnableMouse(true)
	row:SetScript("OnEnter", Tooltip)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

--- Prende a lista à janela da sessão: embaixo dela ou, sem espaço na tela, em cima.
function M.PlaceItems(window)
	if not list then
		list = CreateFrame("Frame", "MVSMPVPGoldItems", window)
		ns.Skin(list)
		list.rows = {}
		for i = 1, ROWS do list.rows[i] = Row(i) end
		list.note = list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
		list.note:SetPoint("BOTTOMLEFT", 8, 8)
		ns.Font(list.note, 12)
		ns.modules.own.Grip(list, window) -- as duas andam juntas
		for _, row in ipairs(list.rows) do ns.modules.own.Grip(row, window) end
		list:EnableMouseWheel(true)
		list:SetScript("OnMouseWheel", function(_, delta)
			offset = offset - delta
			M.DrawItems()
		end)
		list:Hide()
	end
	list:ClearAllPoints()
	local below = UIParent:GetHeight() / 2 + ns.db.goldY - 75 -- 75: metade da altura da janela
	if below >= ROWS * HEIGHT + 40 then
		list:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 0, -4)
	else
		list:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 0, 4)
	end
end

--- Redesenha a lista; só trabalha com ela aberta.
function M.DrawItems()
	if not list then return end
	list:SetShown(ns.db.goldItems)
	if not list:IsVisible() then return end
	local items = M.Sorted(M.SessionItems())
	offset = math.max(0, math.min(offset, #items - ROWS))
	local shown = math.min(#items, ROWS)
	for i, row in ipairs(list.rows) do
		local item = items[i + offset]
		row.item = item
		row:SetShown(item ~= nil)
		if item then
			row.icon:SetTexture(C_Item.GetItemIconByID(item.link))
			-- tira o link e os colchetes, mantém a cor da raridade
			row.name:SetText(item.count .. "  " .. item.link:gsub("|H.-|h%[(.-)%]|h", "%1"))
			row.value:SetText(M.Coin(item.value))
		end
	end
	local note = #items == 0 and ns.T("Nada saqueado ainda")
		or #items > ROWS and ns.T("%d de %d itens, role para ver mais"):format(shown, #items) or ""
	list.note:SetText(note)
	list:SetSize(210, 16 + shown * HEIGHT + (note ~= "" and 16 or 0))
end

function M.ToggleItems()
	ns.db.goldItems = not ns.db.goldItems
	offset = 0
	M.DrawItems()
end
