-- Janela de lista com abas, usada pelos painéis de viagem rápida e de reputação.
-- Só trabalha aberta: os eventos e o relógio dela param ao fechar.
local _, ns = ...

local HEIGHT = 36

local function Label(parent, font, size, point, x, y, width, justify)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint(point, x, y)
	text:SetJustifyH(justify or "LEFT")
	text:SetWordWrap(false)
	if width then text:SetWidth(width) end
	return ns.Font(text, size)
end

--- Cria a janela, fechada. Opções:
-- title, tabs = { { chave, nome }, ... }, key = onde a aba aberta fica guardada em ns.db
-- rows = quantas linhas aparecem; template = modelo do botão de cada linha
-- events, seconds = quando reler; Read(aba) devolve a lista, o texto da lista vazia e o texto do rodapé
-- width, tabWidth e top = largura, largura de cada aba e onde a lista começa, quando o padrão não serve
-- Paint(linha, item) e Tip(linha, item); Setup(linha) prepara cada linha uma vez; home = lugar inicial
function ns.ListWindow(name, options)
	local window = CreateFrame("Frame", name, UIParent)
	local offset, list = 0, {}
	local WIDTH, TOP, TAB = options.width or 360, options.top or 64, options.tabWidth or 108
	window:SetSize(WIDTH, 200)
	window:SetFrameStrata("HIGH")
	ns.Skin(window)
	local title = Label(window, "GameFontNormal", 14, "TOPLEFT", 10, -12)
	ns.ClassText(title)
	title:SetText(ns.T(options.title))
	window.count = Label(window, "GameFontDisable", 12, "TOPRIGHT", -60, -13, nil, "RIGHT")
	local close = ns.Flat(CreateFrame("Button", nil, window, "UIPanelCloseButton"), "close")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() window:Hide() end)

	local function Rows()
		offset = math.max(0, math.min(offset, #list - options.rows))
		for i, row in ipairs(window.rows) do
			local item = list[offset + i]
			row.item = item
			row:SetShown(item ~= nil)
			if item then options.Paint(row, item) end
		end
		window.count:SetText(#list > options.rows and ("%d-%d / %d"):format(offset + 1, offset + options.rows, #list) or "")
	end

	--- Relê a aba aberta.
	function window.Refresh()
		if not window:IsShown() then return end
		local empty, foot
		list, empty, foot = options.Read(ns.db[options.key])
		window.empty:SetText(empty and ns.T(empty) or "")
		window.empty:SetShown(#list == 0)
		window.foot:SetText(foot or "")
		Rows()
		window:SetHeight(TOP + math.max(1, math.min(options.rows, #list)) * HEIGHT + (foot and 24 or 6))
	end

	local function Paint()
		local c = ns.modules.style.Accent()
		for i, tab in ipairs(window.tabs) do tab.line:SetColorTexture(c.r, c.g, c.b, options.tabs[i][1] == ns.db[options.key] and 1 or 0) end
	end
	window.tabs = {}
	for i, entry in ipairs(options.tabs) do
		local tab = CreateFrame("Button", nil, window)
		tab:SetSize(TAB - 8, 22)
		tab:SetPoint("TOPLEFT", 10 + (i - 1) * TAB, -34)
		Label(tab, "GameFontHighlight", 13, "LEFT", 0, 0):SetText(ns.T(entry[2]))
		tab.line = tab:CreateTexture(nil, "ARTWORK")
		tab.line:SetPoint("BOTTOMLEFT")
		tab.line:SetPoint("BOTTOMRIGHT")
		tab.line:SetHeight(2)
		ns.modules.own.Grip(tab, window)
		tab:SetScript("OnClick", function()
			ns.db[options.key], offset = entry[1], 0
			Paint()
			window.Refresh()
		end)
		window.tabs[i] = tab
	end
	Paint()

	window.rows = {}
	for i = 1, options.rows do
		local row = CreateFrame("Button", nil, window, options.template)
		row:SetSize(WIDTH - 12, HEIGHT - 2)
		row:SetPoint("TOPLEFT", 6, -TOP - (i - 1) * HEIGHT)
		ns.modules.lines.Add(row, nil, 0, 0, 0, 0)
		row.bar = row:CreateTexture(nil, "BORDER") -- progresso, atrás do texto
		row.bar:SetPoint("TOPLEFT")
		row.bar:SetPoint("BOTTOMLEFT")
		row.bar:Hide()
		local hover = row:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetColorTexture(1, 1, 1, 0.08)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(24, 24)
		row.icon:SetPoint("LEFT", 8, 0)
		row.name = Label(row, "GameFontHighlight", 13, "TOPLEFT", 40, -3, WIDTH - 148)
		row.sub = Label(row, "GameFontDisable", 11, "BOTTOMLEFT", 40, 4, WIDTH - 148)
		row.right = Label(row, "GameFontHighlight", 12, "TOPRIGHT", -6, -3, 86, "RIGHT")
		row.under = Label(row, "GameFontDisable", 11, "BOTTOMRIGHT", -6, 4, 86, "RIGHT")
		row:SetScript("OnEnter", function(self)
			if not self.item then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			options.Tip(self, self.item)
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		ns.modules.own.Grip(row, window)
		if options.Setup then options.Setup(row) end
		window.rows[i] = row
	end
	window.empty = Label(window, "GameFontDisable", 12, "TOPLEFT", 10, -TOP - 4, WIDTH - 24)
	window.empty:SetWordWrap(true)
	window.foot = Label(window, "GameFontDisable", 11, "BOTTOMLEFT", 10, 8, WIDTH - 20)
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta * 3
		Rows()
	end)

	-- os avisos chegam em rajada: uma leitura só por vez
	local waiting
	window:SetScript("OnEvent", function(_, event, ...)
		if options.OnEvent then options.OnEvent(event, ...) end
		if waiting then return end
		waiting = true
		C_Timer.After(0.5, function()
			waiting = nil
			window.Refresh()
		end)
	end)
	window:SetScript("OnShow", function(self)
		for _, event in ipairs(options.events) do self:RegisterEvent(event) end
		if options.OnShow then options.OnShow() end
		self.ticker = C_Timer.NewTicker(options.seconds, window.Refresh)
		window.Refresh()
	end)
	window:SetScript("OnHide", function(self)
		self:UnregisterAllEvents()
		if self.ticker then
			self.ticker:Cancel()
			self.ticker = nil
		end
	end)
	window:Hide()
	table.insert(UISpecialFrames, name) -- fecha com Esc
	ns.modules.own.Add(window, { lock = { -32, -8 }, home = function() window:SetPoint(unpack(options.home)) end })
	return window
end
