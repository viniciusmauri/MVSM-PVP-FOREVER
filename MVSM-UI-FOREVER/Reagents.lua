-- Reagentes: mostra no tooltip quais profissões usam o item. O jogo só conta isso com a janela da profissão aberta:
-- o addon anota ao abrir cada uma, uma vez por versão do jogo, e guarda para todos os personagens.
local _, ns = ...

local M = {}
ns.modules.reagents = M

local HELD = { shift = IsShiftKeyDown, ctrl = IsControlKeyDown, alt = IsAltKeyDown }
local learning = false

--- Profissões que usam o reagente, pelas que você já abriu.
function M.Uses(itemID)
	local names = {}
	for profession, items in pairs(ns.db.reagentUses) do
		if items[itemID] then names[#names + 1] = C_TradeSkillUI.GetTradeSkillDisplayName(profession) end
	end
	table.sort(names)
	return names
end

--- Anota os reagentes de todas as receitas da profissão aberta, aos poucos para não travar a tela.
local function Learn()
	if learning or not C_TradeSkillUI.IsTradeSkillReady() then return end
	local info = C_TradeSkillUI.GetBaseProfessionInfo()
	local profession, build = info and info.professionID or 0, select(4, GetBuildInfo())
	if profession == 0 or ns.db.reagentBuild[profession] == build then return end
	local recipes = C_TradeSkillUI.GetAllRecipeIDs()
	if not recipes or #recipes == 0 then return end
	learning = true
	local items, at = {}, 0
	local function Step()
		for _ = 1, 40 do
			at = at + 1
			if not recipes[at] then
				ns.db.reagentUses[profession], ns.db.reagentBuild[profession], learning = items, build, false
				return
			end
			local schematic = C_TradeSkillUI.GetRecipeSchematic(recipes[at], false)
			for _, slot in ipairs(schematic and schematic.reagentSlotSchematics or {}) do
				for _, reagent in ipairs(slot.reagents) do
					if reagent.itemID then items[reagent.itemID] = true end
				end
			end
		end
		C_Timer.After(0, Step)
	end
	Step()
end

local function Tooltip(tooltip, data)
	if not data or not data.id or issecretvalue(data.id) then return end
	local held = HELD[ns.db.reagentKey]
	if held and not held() then return end
	local names = M.Uses(data.id)
	if #names > 0 then tooltip:AddLine(ns.T("Usado em: %s"):format(table.concat(names, ", ")), 0.7, 0.7, 0.7, true) end
end

function M.Init()
	if not ns.Enabled("reagents") then return end
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, Tooltip)
	local events = CreateFrame("Frame")
	events:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
	events:SetScript("OnEvent", Learn)
end
