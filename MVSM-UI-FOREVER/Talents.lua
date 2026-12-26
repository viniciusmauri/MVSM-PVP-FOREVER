-- Talentos: no Forever são dois conjuntos (o principal e o secundário, liberado no nível 40) em vez de builds salvos.
-- Lembra quando o conjunto escolhido para BG, dungeon ou mundo não é o que está ativo e troca com um clique. Só fora de combate.
local _, ns = ...

local M = {}
ns.modules.talents = M

M.PLACES = { { "pvp", "Campo de batalha" }, { "party", "Dungeon e raide" }, { "none", "Mundo" } }
local reminder

--- Escolhas deste personagem: lugar -> conjunto.
local function Mine()
	local guid = UnitGUID("player")
	ns.db.builds[guid] = ns.db.builds[guid] or {}
	return ns.db.builds[guid]
end

--- Árvore com mais pontos no conjunto; nil se nenhuma tem pontos.
local function Tree(group)
	local config = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
	local info = config and C_Traits.GetConfigInfo(config)
	local tree = info and info.treeIDs and info.treeIDs[1]
	local shown = tree and C_Traits.GetGroupDisplayInfoByTreeID(tree)
	if not shown then return end
	local names, ids = {}, {}
	for i, entry in ipairs(shown) do names[entry.groupID], ids[i] = entry.displayName, entry.groupID end
	local best, most = nil, 0
	for _, entry in ipairs(C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
		local spent = entry.currencyInfos[1] and entry.currencyInfos[1].spent or 0
		if spent > most then best, most = names[entry.traitNodeGroupID], spent end
	end
	return best
end

function M.Name(group)
	local tree = Tree(group)
	return (group == 1 and DUAL_SPEC_PRIMARY or DUAL_SPEC_SECONDARY) .. (tree and " (" .. tree .. ")" or "")
end

--- Conjuntos que o personagem tem: lista de { número, nome }.
function M.List()
	local list = {}
	for group = 1, GetNumSpecGroups() do list[group] = { group, M.Name(group) } end
	return list
end

function M.Active()
	return C_SpecializationInfo.GetActiveSpecGroup()
end

--- Lugar atual.
local function Here()
	local _, instance = IsInInstance()
	if instance == "raid" then instance = "party" end
	return instance
end

function M.Use(place)
	return Mine()[place] or 0
end

function M.SetUse(place, group)
	Mine()[place] = group ~= 0 and group or nil
end

--- Troca para um conjunto. Precisa ser chamado por um clique; o jogo mostra a barra de conjuração da troca.
function M.Apply(group)
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para trocar de talentos.")) end
	if group ~= M.Active() then C_SpecializationInfo.SetActiveSpecGroup(group) end
end

local function Create()
	reminder = CreateFrame("Frame", "MVSMPVPBuild", UIParent)
	reminder:SetSize(300, 78)
	reminder:SetFrameStrata("HIGH")
	ns.Skin(reminder)
	reminder.text = reminder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	reminder.text:SetPoint("TOP", 0, -14)
	reminder.text:SetWidth(240)
	reminder.text:SetWordWrap(false)
	ns.Font(reminder.text)
	local function Button(label, x, onClick)
		local button = ns.Flat(CreateFrame("Button", nil, reminder, "UIPanelButtonTemplate"), "button")
		button:SetSize(130, 24)
		button:SetPoint("BOTTOM", x, 10)
		button:SetText(label)
		button:SetScript("OnClick", onClick)
	end
	Button(ns.T("Trocar"), -70, function()
		reminder:Hide()
		M.Apply(reminder.group)
	end)
	Button(ns.T("Agora não"), 70, function() reminder:Hide() end)
	reminder:Hide()
	ns.modules.own.Add(reminder, { lock = { -6, -6 }, home = function() reminder:SetPoint("TOP", 0, -170) end })
end

--- Mostra o lembrete se o conjunto do lugar não é o ativo.
function M.Check()
	if reminder then reminder:Hide() end
	if InCombatLockdown() or not ns.db.talentRemind then return end
	local group = M.Use(Here())
	if group == 0 or group == M.Active() or group > GetNumSpecGroups() then return end
	if not reminder then Create() end
	reminder.group = group
	reminder.text:SetText(ns.T("Talentos deste lugar: %s"):format(M.Name(group)))
	reminder:Show()
end

function M.Init()
	if not ns.Enabled("talents") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_ENTERING_WORLD" then
			C_Timer.After(2, M.Check) -- os talentos chegam um pouco depois da tela
		elseif event == "PLAYER_REGEN_DISABLED" then
			if reminder then reminder:Hide() end
		else
			M.Check()
			ns.Print(ns.T("talentos em uso: %s."):format(M.Name(M.Active())))
		end
	end)
end
