-- Ideia do BetterBlizzAddons, com código próprio: lista de addons sem categorias,
-- ligados em cima, desligados embaixo, em ordem alfabética.
local _, ns = ...

local M = {}
ns.modules.addonlist = M

--- Título sem cores nem ícones, para ordenar.
local function Key(title)
	return (title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):lower())
end

--- Ligados antes dos desligados; depois, alfabética.
function M.Less(a, b)
	if a.enabled ~= b.enabled then return a.enabled end
	if a.key ~= b.key then return a.key < b.key end
	return a.addonIndex < b.addonIndex
end

--- Remonta a árvore do jogo, mantendo os grupos (pai e filhos) e a busca.
local function Rebuild()
	if not ns.db.addonlist then return end
	local filter = AddonList.SearchBox:GetText():lower()
	-- shortcut: segue o personagem atual, não o dropdown da lista (a escolha é local no jogo).
	local me = UnitGUID("player")
	local parents, rows = {}, {}
	for i = 1, C_AddOns.GetNumAddOns() do
		local name, title = C_AddOns.GetAddOnName(i), C_AddOns.GetAddOnTitle(i) or ""
		local group = C_AddOns.GetAddOnMetadata(i, "Group") or name
		if filter == "" or title:lower():find(filter, 1, true) or group:lower():find(filter, 1, true) then
			local row = { addonIndex = i, key = Key(title ~= "" and title or name), group = group,
				enabled = C_AddOns.GetAddOnEnableState(i, me) > 0 }
			rows[#rows + 1] = row
			if name == group then parents[group] = row end
		end
	end

	local provider = CreateTreeDataProvider()
	for _, row in pairs(parents) do row.node = provider:Insert(row) end
	for _, row in ipairs(rows) do
		if not row.node then
			local parent = parents[row.group]
			-- Com a opção ligada, dependência que não está carregada sai do grupo e desce.
			local drop = ns.db.addonHideDeps and parent and not C_AddOns.IsAddOnLoaded(row.addonIndex)
			if drop then row.enabled = false end
			if parent and not drop then parent.node:Insert(row) else provider:Insert(row) end
		end
	end
	provider:SetSortComparator(function(a, b) return M.Less(a:GetData(), b:GetData()) end)
	AddonList.ScrollBox:SetDataProvider(provider, ScrollBoxConstants.RetainScrollPosition)
end

--- Engancha na lista do jogo e põe a caixa de dependências na própria janela.
function M.Init()
	if not ns.Enabled("addonlist") or not (AddonList and AddonList_Update) then return end
	-- O "Improved AddonList" do BetterBlizzFrames faz o mesmo: se ligado, fica com ele.
	if BetterBlizzFramesDB and BetterBlizzFramesDB.removeAddonListCategories then return end
	hooksecurefunc("AddonList_Update", Rebuild)
	-- A busca guardou a função original no carregamento, então precisa do próprio gancho.
	AddonList.SearchBox:HookScript("OnTextChanged", Rebuild)

	local check = CreateFrame("CheckButton", nil, AddonList, "UICheckButtonTemplate")
	check:SetSize(22, 22)
	check:SetPoint("BOTTOMLEFT", AddonList, "BOTTOMLEFT", 248, 4)
	check:SetChecked(ns.db.addonHideDeps)
	check:SetScript("OnClick", function(self)
		ns.db.addonHideDeps = self:GetChecked() and true or false
		AddonList_Update()
	end)
	local label = check:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("LEFT", check, "RIGHT", 2, 0)
	label:SetText(ns.T("Descer dependências inativas"))
end
