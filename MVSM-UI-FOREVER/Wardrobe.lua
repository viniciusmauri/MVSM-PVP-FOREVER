-- Ideia do BetterWardrobe, com código próprio e só com os dados do jogo: lista de conjuntos à
-- esquerda (ícone, progresso, variantes) e, à direita, o personagem em 3D vestindo o conjunto,
-- com as peças. Filtros (inclusive PvP), busca, favoritos, lista de coleta com aviso e, no
-- transmogrificador, carregar o conjunto. As listas extras do autor não entram.
-- Nas Coleções abre dentro da própria janela, no lugar da aba Aparências, com botão para voltar à do jogo.
local _, ns = ...

local M = {}
ns.modules.wardrobe = M

local ROWS, HEIGHT, PIECES = 11, 44, 9
local rows = ROWS -- linhas que cabem: dentro das Coleções a janela é um pouco mais baixa
local STAR = "|TInterface\\Common\\FavoritesIcon:18:18|t"
local panel, class, offset, query = nil, nil, 0, ""
local groups, selected, shown = {}, nil, nil -- shown: conjunto no modelo (base ou variante)

-- Marcas de PvP nos textos do próprio jogo (o filtro PvP da Blizzard devolve vazio a addons).
local PVP_DESCRIPTION = { Gladiador = true, Gladiator = true, Combatente = true, Combatant = true,
	Aspirante = true, Aspirant = true, Elite = true, ["Modo de Guerra"] = true, ["War Mode"] = true }
local PVE_DESCRIPTION = { ["Front de Guerra"] = true, Warfront = true, Warfronts = true }
local PVP_LABEL = { "Série %d", "Séries %d", "Season %d", "Seasons %d", "JxJ", "PvP" }

--- Diz se o conjunto é de PvP pelo nome, descrição ou temporada.
function M.IsPvP(set)
	local description = set.description or ""
	if PVE_DESCRIPTION[description] then return false end -- a temporada também aparece no rótulo destes
	if PVP_DESCRIPTION[description] then return true end
	if set.name:find("Gladiad") or set.name:find("Gladiator") then return true end
	for _, pattern in ipairs(PVP_LABEL) do
		if (set.label or ""):find(pattern) then return true end
	end
	return false
end

--- Conjuntos base da classe que passam nos filtros, com as variantes de cada um.
--- f: collected, uncollected, pve, pvp, favorites, listed, text. list é um conjunto de setID.
function M.Group(sets, classID, f, faction, list, sort)
	local flag = 2 ^ (classID - 1)
	local bases, variants = {}, {}
	for _, set in ipairs(sets) do
		if (set.classMask == 0 or set.classMask % (flag * 2) >= flag)
			and (not set.requiredFaction or not faction or set.requiredFaction == faction) then
			if set.baseSetID then
				variants[set.baseSetID] = variants[set.baseSetID] or {}
				table.insert(variants[set.baseSetID], set)
			elseif not set.hiddenUntilCollected or set.collected then
				bases[#bases + 1] = set
			end
		end
	end
	-- Sem o base visível (outra facção, escondido), a primeira variante faz as vezes dele.
	local seen, orphans = {}, {}
	for _, base in ipairs(bases) do seen[base.setID] = true end
	for baseID in pairs(variants) do
		if not seen[baseID] then orphans[#orphans + 1] = baseID end
	end
	for _, baseID in ipairs(orphans) do
		local others = variants[baseID]
		table.sort(others, function(a, b) return a.uiOrder < b.uiOrder end)
		local first = table.remove(others, 1)
		bases[#bases + 1] = first
		variants[first.setID] = others
	end
	local text = f.text and f.text ~= "" and f.text:lower()
	local out = {}
	for _, base in ipairs(bases) do
		local others = variants[base.setID] or {}
		local complete, favorite, listed, found, pvp = true, false, false, not text, false
		for i = 0, #others do
			local set = others[i] or base
			complete = complete and set.collected
			favorite = favorite or set.favorite
			listed = listed or list[set.setID]
			pvp = pvp or M.IsPvP(set)
			if not found then
				local all = (set.name .. " " .. (set.label or "") .. " " .. (set.description or "")):lower()
				found = all:find(text, 1, true) ~= nil
			end
		end
		if found and ((complete and f.collected) or (not complete and f.uncollected))
			and ((pvp and f.pvp) or (not pvp and f.pve))
			and (favorite or not f.favorites) and (listed or not f.listed) then
			table.sort(others, function(a, b) return a.uiOrder < b.uiOrder end)
			out[#out + 1] = { set = base, variants = others, pvp = pvp, favorite = favorite, listed = listed, complete = complete }
		end
	end
	table.sort(out, function(a, b)
		local x, y = a.set, b.set
		if sort == "name" then
			if x.name ~= y.name then return x.name < y.name end
		else
			local older = sort == "old"
			if x.expansionID ~= y.expansionID then return (x.expansionID < y.expansionID) == older end
			if x.uiOrder ~= y.uiOrder then return (x.uiOrder < y.uiOrder) == older end
		end
		return x.setID < y.setID
	end)
	return out
end

--- Peças do conjunto: { appearanceID (fonte do item), collected }.
local function Pieces(setID)
	return C_TransmogSets.GetSetPrimaryAppearances(setID) or {}
end

--- Peças obtidas e total de um conjunto.
local function Progress(setID)
	local have, total = 0, 0
	for _, piece in ipairs(Pieces(setID)) do
		total = total + 1
		if piece.collected then have = have + 1 end
	end
	return have, total
end

--- De onde vem uma peça, só com o que o jogo informa: lista de textos (um por chefe) ou nil.
function M.Origin(sourceID)
	local info = C_TransmogCollection.GetSourceInfo(sourceID)
	local kind = info and info.sourceType
	local lines = {}
	for _, drop in ipairs((not kind or kind == TRANSMOG_SOURCE_BOSS_DROP) and C_TransmogCollection.GetAppearanceSourceDrops(sourceID) or {}) do
		local text = drop.encounter .. ", " .. drop.instance
		if #drop.difficulties > 0 then text = ("%s (%s)"):format(text, table.concat(drop.difficulties, ", ")) end
		lines[#lines + 1] = text
	end
	-- sem o chefe, fica o tipo: vendedor, missão, profissão, queda no mundo...
	if #lines == 0 and kind then lines[1] = _G["TRANSMOG_SOURCE_" .. kind] end
	return lines[1] and lines
end

local function Sources(setID)
	local ids = {}
	for _, piece in ipairs(Pieces(setID)) do ids[#ids + 1] = piece.appearanceID end
	return ids
end

--- A tela do transmog do jogo só carrega conjuntos desta lista.
local function Offered(setID)
	for _, set in ipairs(C_TransmogSets.GetAvailableSets() or {}) do
		if set.setID == setID then return true end
	end
end

local function AtVendor()
	return TransmogFrame and TransmogFrame:IsShown()
end

--- No transmogrificador carrega o conjunto (quem aplica e cobra é o botão do jogo); senão, abre o provador.
function M.Use(set)
	if AtVendor() then
		if Offered(set.setID) then return C_TransmogOutfitInfo.SetOutfitToSet(set.setID) end
		ns.Print(ns.T("o transmogrificador do jogo não oferece este conjunto; abrindo a prévia."))
	end
	DressUpTransmogSet(Sources(set.setID))
end

--- Veste o conjunto no modelo; o mesmo conjunto não é vestido de novo.
local function Dress(view, setID)
	if view.worn == setID then return end
	view.worn = setID
	view.model:Undress()
	for _, piece in ipairs(Pieces(setID)) do view.model:TryOn(piece.appearanceID) end
end

--- Recarrega o personagem no modelo (como o guarda-roupa do jogo, na forma certa de druida e afins).
local function LoadModel()
	local view = panel.detail
	view.worn, view.loading = nil, true
	view.model:SetUnit("player", false, PlayerUtil.ShouldUseNativeFormInModelScene())
end

--- Lista de peças com nome e origem; as que faltam ficam em destaque.
local function PieceRows()
	local view = panel.detail
	local pieces = Pieces(shown.setID)
	local c = ns.modules.style.Accent()
	for i, row in ipairs(view.pieces) do
		local piece = pieces[i]
		row.piece = piece
		row:SetShown(piece ~= nil)
		if piece then
			local info = C_TransmogCollection.GetSourceInfo(piece.appearanceID)
			local origin = M.Origin(piece.appearanceID)
			local text = origin and origin[1] or ns.T("origem não informada pelo jogo")
			if origin and #origin > 1 then text = ("%s +%d"):format(text, #origin - 1) end
			row.icon:SetTexture(C_TransmogCollection.GetSourceIcon(piece.appearanceID))
			row.icon:SetDesaturated(not piece.collected)
			row.name:SetText(info and info.name or "...")
			row.origin:SetText(text)
			row.mark:SetColorTexture(c.r, c.g, c.b, piece.collected and 0 or 1)
			row.back:SetColorTexture(1, 1, 1, piece.collected and 0.02 or 0.08)
			if piece.collected then row.name:SetTextColor(0.36, 0.68, 0.34) else row.name:SetTextColor(1, 1, 1) end
			local shade = piece.collected and 0.45 or 0.8
			row.origin:SetTextColor(shade, shade, shade)
		end
	end
end

--- Personagem vestindo o conjunto escolhido, nome, temporada, peças e variantes.
local function Detail()
	local set = shown
	panel.detail:SetShown(set ~= nil)
	if not set then return end
	local view = panel.detail
	view.name:SetText(set.name)
	view.label:SetText(set.label or "")
	local have, total = Progress(set.setID)
	view.count:SetText(("%d/%d"):format(have, total))
	PieceRows()
	Dress(view, set.setID)
	view.variants:SetShown(selected ~= nil and #selected.variants > 0)
	view.variants:GenerateMenu()
end

--- Redesenha a lista.
local function List()
	offset = math.max(0, math.min(offset, #groups - rows))
	panel.empty:SetShown(#groups == 0)
	for i, row in ipairs(panel.rows) do
		local group = i <= rows and groups[offset + i] or nil
		row.group = group
		row:SetShown(group ~= nil)
		if group then
			local set = group.set
			local have, total = Progress(set.setID)
			local first = Pieces(set.setID)[1]
			row.icon:SetTexture(first and C_TransmogCollection.GetSourceIcon(first.appearanceID) or 134400)
			local name = set.name
			if group.favorite then name = STAR .. name end
			if group.listed then name = "|cff55bbff*|r " .. name end
			row.name:SetText(name)
			local done = total > 0 and have == total
			row.name:SetTextColor(done and 0.3 or 0.93, done and 0.9 or 0.89, done and 0.3 or 0.80)
			row.label:SetText((group.pvp and "|cffd9a441PvP|r  " or "") .. (set.label or ""))
			row.variants:SetText(#group.variants > 0 and #group.variants + 1 or "")
			row.bar:SetWidth(math.max(1, 190 * (total > 0 and have / total or 0)))
			row.bar:SetShown(have > 0)
			row.selected:SetShown(selected ~= nil and selected.set.setID == set.setID)
		end
	end
end

--- Relê os conjuntos do jogo e aplica os filtros.
local function Refresh()
	if not (panel and panel:IsShown()) then return end
	local kind, owned, saved = ns.db.wardrobeKind, ns.db.wardrobeOwned, ns.db.wardrobeFilters
	local f = { pvp = kind ~= "pve", pve = kind ~= "pvp", collected = owned ~= "missing", uncollected = owned ~= "done",
		favorites = saved.favorites, listed = saved.listed, text = query }
	groups = M.Group(C_TransmogSets.GetAllSets(), class, f, UnitFactionGroup("player"), ns.db.wardrobeList, ns.db.wardrobeSort)
	-- mantém a escolha se ela ainda está na lista; senão, a primeira
	local keep, keepSet = nil, nil
	for _, group in ipairs(groups) do
		for i = 0, #group.variants do
			local set = group.variants[i] or group.set
			if shown and set.setID == shown.setID then keep, keepSet = group, set end
		end
	end
	selected = keep or groups[1]
	shown = keepSet or (selected and selected.set)
	local complete = 0
	for _, group in ipairs(groups) do
		if group.complete then complete = complete + 1 end
	end
	panel.total:SetMinMaxValues(0, math.max(1, #groups))
	panel.total:SetValue(complete)
	panel.total.text:SetText(("%d/%d"):format(complete, #groups))
	List()
	Detail()
end

--- Avisa e tira da lista de coleta o que ficou completo.
function M.CheckList()
	for setID in pairs(ns.db.wardrobeList) do
		local have, total = Progress(setID)
		if total > 0 and have == total then
			local set = C_TransmogSets.GetSetInfo(setID)
			ns.db.wardrobeList[setID] = nil
			ns.Print(ns.T("conjunto completo: %s"):format(set and set.name or setID))
		end
	end
end

--- Sorteia um conjunto completo e usável pelo personagem.
function M.Random()
	local ready = {}
	for _, set in ipairs(C_TransmogSets.GetAllSets()) do
		if set.collected and set.validForCharacter then ready[#ready + 1] = set end
	end
	if #ready == 0 then return ns.Print(ns.T("nenhum conjunto completo para sortear.")) end
	shown = ready[math.random(#ready)]
	ns.Print(shown.name)
	if AtVendor() then M.Use(shown) end
	if panel and panel:IsShown() then
		selected = { set = shown, variants = {} }
		Detail()
		List()
	end
end

--- Favorita como o jogo faz: um só favorito entre o conjunto base e as variantes.
local function Favorite(set)
	if not set.favorite then
		local baseID = C_TransmogSets.GetBaseSetID(set.setID)
		C_TransmogSets.SetIsFavorite(baseID, false)
		for _, variant in ipairs(C_TransmogSets.GetVariantSets(baseID) or {}) do
			C_TransmogSets.SetIsFavorite(variant.setID, false)
		end
	end
	C_TransmogSets.SetIsFavorite(set.setID, not set.favorite)
end

--- Clique numa linha: esquerdo escolhe, direito favorita, Shift põe na lista de coleta.
local function Click(row, mouse)
	local group = row.group
	if not group then return end
	if IsShiftKeyDown() then
		if group.listed then
			for i = 0, #group.variants do ns.db.wardrobeList[(group.variants[i] or group.set).setID] = nil end
		else
			local set = selected and selected.set.setID == group.set.setID and shown or group.set
			ns.db.wardrobeList[set.setID] = true
		end
		return Refresh()
	elseif mouse == "RightButton" then
		for i = 0, #group.variants do
			local set = group.variants[i] or group.set
			if set.favorite then return C_TransmogSets.SetIsFavorite(set.setID, false) end
		end
		return Favorite(group.set)
	else
		selected, shown = group, group.set
		if AtVendor() then M.Use(shown) end
		Detail()
	end
	List()
end

--- Dica da linha, com o que cada clique faz.
local function RowTooltip(row)
	if not row.group then return end
	local set = row.group.set
	GameTooltip:SetOwner(row, "ANCHOR_LEFT")
	GameTooltip:SetText(set.name)
	if set.label then GameTooltip:AddLine(set.label, 1, 0.82, 0) end
	GameTooltip:AddLine(ns.T("Clique: ver. Direito: favorito. Shift: lista de coleta."), 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

--- Menu de filtros e ordem. Em cada grupo vale uma opção só, para a lista nunca zerar por engano.
local function Menu(_, root)
	local f = ns.db.wardrobeFilters
	local function Radios(key, choices)
		for _, choice in ipairs(choices) do
			root:CreateRadio(ns.T(choice[2]), function() return ns.db[key] == choice[1] end, function()
				ns.db[key], offset = choice[1], 0
				Refresh()
			end, choice[1])
		end
		root:CreateDivider()
	end
	Radios("wardrobeKind", { { "all", "PvP e PvE" }, { "pvp", "Só PvP" }, { "pve", "Só PvE" } })
	Radios("wardrobeOwned", { { "all", "Coletados e incompletos" }, { "done", "Só completos" }, { "missing", "Só incompletos" } })
	for _, check in ipairs({ { "favorites", "Só favoritos" }, { "listed", "Só a lista de coleta" } }) do
		root:CreateCheckbox(ns.T(check[2]), function() return f[check[1]] end, function()
			f[check[1]] = not f[check[1]]
			offset = 0
			Refresh()
		end, check[1])
	end
	root:CreateDivider()
	Radios("wardrobeSort", { { "new", "Mais novos" }, { "old", "Mais antigos" }, { "name", "Por nome" } })
end

local function Button(parent, label, width, onClick)
	local button = ns.Flat(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"), "button")
	button:SetSize(width, 22)
	button:SetText(label)
	button:SetScript("OnClick", onClick)
	return button
end

local function Label(parent, font, width)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetJustifyH("LEFT")
	text:SetWordWrap(false)
	if width then text:SetWidth(width) end
	return text
end

--- Uma linha da lista.
local function Row(i)
	local row = CreateFrame("Button", nil, panel)
	row:SetSize(268, HEIGHT - 2)
	row:SetPoint("TOPLEFT", 12, -96 - (i - 1) * HEIGHT)
	row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
	ns.modules.lines.Add(row, nil, 0, 0, 0, 0)
	row.selected = row:CreateTexture(nil, "BORDER")
	row.selected:SetAllPoints()
	local c = ns.modules.style.Accent()
	row.selected:SetColorTexture(c.r, c.g, c.b, 0.3)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(36, 36)
	row.icon:SetPoint("LEFT", 3, 0)
	row.name = Label(row, "GameFontHighlightSmall", 200)
	row.name:SetPoint("TOPLEFT", 45, -6)
	row.label = Label(row, "GameFontDisableSmall", 210)
	row.label:SetPoint("TOPLEFT", 45, -21)
	row.variants = Label(row, "GameFontNormalSmall")
	row.variants:SetPoint("TOPRIGHT", -6, -6)
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetPoint("BOTTOMLEFT", 45, 3)
	row.bar:SetHeight(3)
	row.bar:SetColorTexture(0.36, 0.68, 0.34, 1)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetScript("OnClick", Click)
	row:SetScript("OnEnter", RowTooltip)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return row
end

--- Uma peça: ícone, nome e origem. A dica traz todas as origens, sem corte.
local function Piece(view, i)
	local button = CreateFrame("Button", nil, view)
	button:SetSize(224, 40)
	button:SetPoint("TOPLEFT", 8, -84 - (i - 1) * 42)
	ns.modules.lines.Add(button, nil, 0, 0, 0, 0)
	button.back = button:CreateTexture(nil, "BACKGROUND")
	button.back:SetAllPoints()
	button.mark = button:CreateTexture(nil, "BORDER")
	button.mark:SetPoint("TOPLEFT")
	button.mark:SetPoint("BOTTOMLEFT")
	button.mark:SetWidth(3)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetSize(34, 34)
	button.icon:SetPoint("LEFT", 6, 0)
	button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.name = Label(button, "GameFontHighlightSmall", 176)
	button.name:SetPoint("TOPLEFT", 45, -2)
	button.origin = Label(button, "GameFontHighlightSmall", 176)
	button.origin:SetPoint("TOPLEFT", 45, -14)
	button.origin:SetHeight(25)
	button.origin:SetJustifyV("TOP")
	button.origin:SetWordWrap(true)
	ns.Font(button.origin, 10)
	button:SetScript("OnEnter", function(self)
		local piece = self.piece
		if not piece then return end
		local info = C_TransmogCollection.GetSourceInfo(piece.appearanceID)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(info and info.name or "...")
		GameTooltip:AddLine(ns.T(piece.collected and "Coletado" or "Falta coletar"),
			piece.collected and 0.3 or 0.9, piece.collected and 0.9 or 0.3, 0.3)
		for _, line in ipairs(M.Origin(piece.appearanceID) or { ns.T("origem não informada pelo jogo") }) do
			GameTooltip:AddLine(line, 0.8, 0.8, 0.8, true)
		end
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return button
end

--- Lado direito: variantes, título, peças, modelo 3D (arraste para girar) e botões.
local function CreateDetail()
	local view = CreateFrame("Frame", nil, panel)
	view:SetPoint("TOPLEFT", 292, -36)
	view:SetPoint("BOTTOMRIGHT", -12, 12)
	local back = view:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0, 0, 0, 0.45)

	view.variants = ns.Flat(CreateFrame("DropdownButton", nil, view, "WowStyle1DropdownTemplate"), "dropdown")
	view.variants:SetPoint("TOPRIGHT", -6, -6)
	view.variants:SetWidth(150)
	view.variants:SetupMenu(function(_, root)
		if not selected then return end
		for i = 0, #selected.variants do
			local set = selected.variants[i] or selected.set
			root:CreateRadio(set.description or set.name, function() return shown == set end, function()
				shown = set
				if AtVendor() then M.Use(set) end
				Detail()
			end, set.setID)
		end
	end)
	view.name = view:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	view.name:SetPoint("TOP", 0, -40)
	view.name:SetWidth(370)
	view.name:SetWordWrap(false)
	ns.Font(view.name, 18)
	view.label = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	view.label:SetPoint("TOP", 0, -64)

	view.pieces = {}
	for i = 1, PIECES do view.pieces[i] = Piece(view, i) end

	local model = CreateFrame("DressUpModel", nil, view)
	model:SetPoint("TOPLEFT", 236, -84)
	model:SetPoint("BOTTOMRIGHT", -4, 40)
	model:EnableMouse(true)
	model:SetAutoDress(false)
	model:SetScript("OnModelLoaded", function()
		if not view.loading then return end
		view.loading, view.worn = false, nil
		if shown then Dress(view, shown.setID) end
	end)
	local turn, last = 0, nil
	model:SetScript("OnMouseDown", function() last = GetCursorPosition() end)
	model:SetScript("OnMouseUp", function() last = nil end)
	model:SetScript("OnUpdate", function(self)
		if not last then return end
		local x = GetCursorPosition()
		turn, last = turn + (x - last) * 0.01, x
		self:SetFacing(turn)
	end)
	view.model = model

	view.count = view:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	view.count:SetPoint("BOTTOM", 0, 14)
	Button(view, ns.T("Aleatório"), 100, M.Random):SetPoint("BOTTOMLEFT", 8, 8)
	Button(view, ns.T("Provador"), 100, function()
		if shown then DressUpTransmogSet(Sources(shown.setID)) end
	end):SetPoint("BOTTOMRIGHT", -8, 8)
	return view
end

--- Monta o painel uma vez.
local function Create()
	panel = CreateFrame("Frame", "MVSMPVPWardrobe", UIParent)
	ns.Skin(panel)
	ns.modules.style.done[panel] = true -- já nasce no visual do addon: o das janelas do jogo não passa por aqui
	panel.close = ns.Flat(CreateFrame("Button", nil, panel, "UIPanelCloseButton"), "close")
	panel.close:SetPoint("TOPRIGHT", -4, -4)
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta * 3
		List()
	end)
	panel:Hide()
	table.insert(UISpecialFrames, "MVSMPVPWardrobe")
	ns.modules.own.Add(panel, { lock = { -32, -8 }, fixed = function() return panel.docked end, home = function()
		-- Ao lado da janela do jogo que estiver aberta, para não cobrir o botão de aplicar.
		local host = (AtVendor() and TransmogFrame) or (CollectionsJournal and CollectionsJournal:IsShown() and CollectionsJournal)
		if host then panel:SetPoint("TOPLEFT", host, "TOPRIGHT", 4, 0) else panel:SetPoint("CENTER") end
	end })

	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	ns.ClassText(title)
	title:SetPoint("TOPLEFT", 16, -12)
	ns.Font(title, 18)
	title:SetText(ns.T("Conjuntos"))
	panel.title = title
	panel.back = Button(panel, ns.T("Aparências do jogo"), 160, function() M.Native() end)
	panel.back:SetPoint("TOPLEFT", 64, -8)

	local classes = ns.Flat(CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate"), "dropdown")
	panel.classes = classes
	classes:SetWidth(150)
	classes:SetupMenu(function(_, root)
		for i = 1, 13 do -- ids com buracos no Forever; o if abaixo pula
			local info = C_CreatureInfo.GetClassInfo(i)
			if info then
				root:CreateRadio(info.className, function() return class == i end, function()
					class, offset, shown = i, 0, nil
					Refresh()
				end, i)
			end
		end
	end)

	-- quantos conjuntos da lista estão completos
	local total = CreateFrame("StatusBar", nil, panel)
	total:SetSize(180, 14)
	total:SetPoint("TOP", 40, -12)
	total:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	total:SetStatusBarColor(0.36, 0.68, 0.34)
	local under = total:CreateTexture(nil, "BACKGROUND")
	under:SetAllPoints()
	under:SetColorTexture(0, 0, 0, 0.6)
	total.text = total:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	total.text:SetPoint("CENTER")
	panel.total = total

	local search = ns.Flat(CreateFrame("EditBox", nil, panel, "InputBoxTemplate"), "input")
	search:SetSize(146, 20)
	search:SetPoint("TOPLEFT", 20, -62)
	search:SetAutoFocus(false)
	search:SetScript("OnTextChanged", function(self)
		query, offset = self:GetText() or "", 0
		Refresh()
	end)
	search:SetScript("OnEscapePressed", search.ClearFocus)
	local filters = ns.Flat(CreateFrame("DropdownButton", nil, panel, "WowStyle1FilterDropdownTemplate"), "dropdown")
	filters:SetPoint("TOPLEFT", 176, -60)
	filters:SetWidth(104)
	filters:SetupMenu(Menu)

	panel.rows = {}
	for i = 1, ROWS do panel.rows[i] = Row(i) end
	panel.detail = CreateDetail()
	panel.empty = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	panel.empty:SetPoint("TOPLEFT", 24, -130)
	panel.empty:SetWidth(244)
	panel.empty:SetText(ns.T("Nenhum conjunto com esses filtros. Troque em Filtrar."))

	local events = CreateFrame("Frame")
	events:RegisterEvent("TRANSMOG_COLLECTION_UPDATED")
	events:RegisterEvent("TRANSMOG_SETS_UPDATE_FAVORITE")
	events:RegisterEvent("TRANSMOG_COLLECTION_ITEM_UPDATE") -- nome e origem chegam depois do pedido
	local waiting
	events:SetScript("OnEvent", function(_, event)
		if event == "TRANSMOG_COLLECTION_ITEM_UPDATE" then
			if waiting or not panel:IsShown() then return end
			waiting = true
			C_Timer.After(0.2, function() -- chega um aviso por item
				waiting = nil
				if shown and panel:IsShown() then PieceRows() end
			end)
			return
		end
		shown = shown and C_TransmogSets.GetSetInfo(shown.setID) or shown
		Refresh()
	end)
end

--- Cria o painel no primeiro uso, começando na classe do personagem.
local function Ready()
	if panel then return end
	class = select(3, UnitClass("player")) or 1
	Create()
end

--- Encaixa o painel dentro das Coleções ou o deixa solto.
local function Dock(journal)
	panel.docked = journal ~= nil
	panel:SetParent(journal or UIParent)
	panel:ClearAllPoints()
	panel.title:SetShown(not journal)
	panel.close:SetShown(not journal)
	panel.lock:SetShown(not journal)
	panel.classes:SetPoint("TOPRIGHT", journal and -36 or -60, -7)
	panel.back:SetShown(journal ~= nil)
	if journal then
		panel:SetFrameStrata(journal:GetFrameStrata())
		panel:SetFrameLevel(journal:GetFrameLevel() + 20)
		panel:SetPoint("TOPLEFT", 3, -24)
		panel:SetSize(697, 579) -- a janela do jogo menos o título e a borda
		rows = 10
	else
		panel:SetFrameStrata("FULLSCREEN_DIALOG")
		panel:SetSize(700, 108 + ROWS * HEIGHT)
		rows = ROWS
	end
end

local native = false -- você pediu as aparências do jogo; vale até trocar de aba ou fechar

--- Nossa tela no lugar das aparências do jogo.
local function Embed()
	Ready()
	Dock(CollectionsJournal)
	WardrobeCollectionFrame:Hide()
	panel:Show()
	LoadModel()
	Refresh()
end

--- Volta às aparências do jogo (itens soltos e busca), na mesma aba.
function M.Native()
	native = true
	panel:Hide()
	WardrobeCollectionFrame:Show()
end

--- A cada troca de aba das Coleções, e ao abrir a janela.
local function OnTab()
	if not WardrobeCollectionFrame:IsShown() then
		native = false
		if panel and panel.docked then panel:Hide() end
	elseif ns.db.wardrobeTab and not native then
		Embed()
	end
end

--- Aba Aparências: só ganchos depois do jogo. Links de um item ou conjunto continuam indo para a tela dele.
local function HookTab()
	hooksecurefunc("CollectionsJournal_UpdateSelectedTab", OnTab)
	CollectionsJournal:HookScript("OnHide", function() native = false end)
	for _, name in ipairs({ "OpenTransmogLink", "GoToItem", "GoToSet" }) do
		hooksecurefunc(WardrobeCollectionFrame, name, function(self, target)
			if not (panel and panel.docked and panel:IsShown()) then return end
			M.Native()
			self[name](self, target) -- a tela estava escondida na primeira vez
		end)
	end
end

--- Abre ou fecha o painel.
function M.Toggle()
	Ready()
	local open = not (panel:IsVisible() and not panel.docked)
	panel:SetShown(open)
	if open then
		Dock()
		ns.modules.own.Place(panel)
		LoadModel()
		Refresh()
	end
end

--- Abre o painel se estiver fechado (clique no menu do addon).
function M.Open()
	if not (panel and panel:IsVisible()) then M.Toggle() end
end

-- Telas do jogo que ganham o botão "Conjuntos" quando carregam (são addons sob demanda).
local hosts = {
	Blizzard_Collections = function() return WardrobeCollectionFrame, "TOPRIGHT", -28, 0 end,
	Blizzard_Transmog = function() return TransmogFrame, "TOPRIGHT", -40, 0 end,
}
local attached = {}

local function Attach(addon)
	if attached[addon] or not hosts[addon] then return end
	local host, point, x, y = hosts[addon]()
	if not host then return end
	attached[addon] = true
	local inside = addon == "Blizzard_Collections"
	if inside then HookTab() end
	local button = Button(host, ns.T("Conjuntos MVSM"), 130, function()
		if inside and ns.db.wardrobeTab then return Embed() end
		M.Toggle()
	end)
	button:SetPoint(point, host, point, x, y)
	button:SetFrameStrata("HIGH")
end

--- Espera as telas do jogo para pôr o botão.
function M.Init()
	ns.db.wardrobeDebug = nil -- diagnóstico da 0.41.1
	if not ns.Enabled("wardrobe") then return end
	local events = CreateFrame("Frame")
	events:RegisterEvent("ADDON_LOADED")
	events:RegisterEvent("TRANSMOG_COLLECTION_UPDATED")
	events:SetScript("OnEvent", function(_, event, addon)
		if event == "ADDON_LOADED" then Attach(addon) else M.CheckList() end
	end)
	for addon in pairs(hosts) do
		if C_AddOns.IsAddOnLoaded(addon) then Attach(addon) end
	end
end
