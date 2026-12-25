-- Filtro de grupos: painel ao lado da lista do Group Finder. Apaga (ou esconde) o que não serve.
-- Informação que o jogo esconder conta como "serve": melhor mostrar demais do que sumir com um grupo.
local _, ns = ...

local M = {}
ns.modules.lfg = M

local panel, count
local ROLE = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" } -- vaga no grupo -> função marcada no Group Finder

--- Valor legível, ou nil se o jogo o esconder.
local function Read(value)
	if value ~= nil and not issecretvalue(value) then return value end
end

--- Há vaga para uma das funções que você marcou? Sem função marcada ou sem saber, conta como sim.
local function Vacancy(counts)
	local mine, asked = C_LFGListRoles.GetRoles(), false
	for role, key in pairs(ROLE) do
		if mine and mine[key] then
			asked = true
			if Read(counts[role .. "_REMAINING"]) ~= 0 then return true end
		end
	end
	return not asked
end

--- Diz se um grupo passa pelos filtros.
function M.Fits(id)
	local db = ns.db
	if not C_LFGList.HasSearchResultInfo(id) then return true end
	local info = C_LFGList.GetSearchResultInfo(id)
	if not info or Read(info.hasSelf) then return true end -- o seu próprio anúncio fica sempre à vista
	if db.lfgAge > 0 then
		local age = Read(info.age)
		if age and age > db.lfgAge * 60 then return false end
	end
	if db.lfgGroups and Read(info.numMembers) == 1 then return false end
	local counts = Read(C_LFGList.GetSearchResultMemberCounts(id))
	if counts then
		if db.lfgHealer and Read(counts.HEALER) == 0 then return false end
		if db.lfgTank and Read(counts.TANK) == 0 then return false end
		if db.lfgRole and not Vacancy(counts) then return false end
	end
	if db.lfgClass then
		local _, mine = UnitClass("player")
		for i = 1, Read(info.numMembers) or 0 do
			local member = C_LFGList.GetSearchResultPlayerInfo(id, i)
			if member and Read(member.classFilename) == mine then return false end
		end
	end
	return true
end

local function Active()
	local db = ns.db
	return db.lfgAge > 0 or db.lfgGroups or db.lfgHealer or db.lfgTank or db.lfgRole or db.lfgClass
end

local function Total(fit)
	count:SetText(Active() and ns.T("Servem: %d"):format(fit) or "")
end

--- Apaga a linha que não serve.
local function Row(button)
	if not button.resultID then return end
	button:SetAlpha((ns.db.lfgHide or M.Fits(button.resultID)) and 1 or 0.25)
end

--- Conta os que servem e, no modo "esconder", tira os outros da lista que o jogo vai mostrar.
local function Sort(results)
	local fit = 0
	for i = #results, 1, -1 do
		if M.Fits(results[i]) then
			fit = fit + 1
		elseif ns.db.lfgHide then
			table.remove(results, i)
		end
	end
	Total(fit)
end

--- Repinta as linhas à vista. Não refaz a lista do jogo.
function M.Refresh()
	if not panel or not LFGBrowseFrame:IsVisible() then return end
	LFGBrowseFrame.ScrollBox:ForEachFrame(Row)
	local fit = 0
	for _, id in ipairs(LFGBrowseFrame.results) do
		if M.Fits(id) then fit = fit + 1 end
	end
	Total(fit)
end

--- Painel com os filtros, encostado na janela de grupos.
local function Create()
	local T, kit = ns.T, ns.modules.options.kit
	panel = CreateFrame("Frame", "MVSMPVPGroupFilter", LFGBrowseFrame)
	panel:SetSize(290, 366)
	ns.Skin(panel)
	ns.modules.own.Add(panel, { lock = { -10, -9 }, home = function() panel:SetPoint("TOPLEFT", LFGParentFrame, "TOPRIGHT", 4, 0) end })
	kit.Section(panel, 14, -14, T("Filtro de grupos"))
	kit.Stepper(panel, 14, -40, T("Idade (min)"), "lfgAge", 5, 0, 120, M.Refresh)
	kit.Toggle(panel, "lfgRole", 14, -76, T("Tem vaga para mim"), T("Pelas funções marcadas no jogo"), M.Refresh)
	kit.Toggle(panel, "lfgHealer", 14, -116, T("Já tem healer"), nil, M.Refresh)
	kit.Toggle(panel, "lfgTank", 14, -152, T("Já tem tank"), nil, M.Refresh)
	kit.Toggle(panel, "lfgClass", 14, -188, T("Sem a minha classe"), nil, M.Refresh)
	kit.Toggle(panel, "lfgGroups", 14, -224, T("Só grupos, sem jogador sozinho"), nil, M.Refresh)
	kit.Toggle(panel, "lfgHide", 14, -262, T("Esconder em vez de apagar"), T("Vale na próxima busca"), M.Refresh)
	count = kit.Text(panel, "GameFontHighlight", 14, -308, "")
	kit.Text(panel, "GameFontDisableSmall", 14, -334, T("0 = sem limite"))
end

function M.Init()
	if not ns.Enabled("lfg") then return end
	EventUtil.ContinueOnAddOnLoaded("Blizzard_GroupFinder_VanillaStyle", function()
		Create()
		hooksecurefunc("LFGBrowseUtil_SortSearchResults", Sort)
		hooksecurefunc("LFGBrowseSearchEntry_Update", Row)
	end)
end
