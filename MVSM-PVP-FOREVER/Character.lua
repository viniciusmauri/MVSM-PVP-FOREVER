-- Ideia do DejaCharacterStats: painel com os atributos ao lado da janela do personagem e, em cada peça,
-- nível de item, durabilidade e custo de reparo. Atributos podem ser secretos em combate: viram "—".
local _, ns = ...

local M = {}
ns.modules.character = M

local panel, content
local lines, overlays = {}, {}

local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Wrist", "Hands", "Waist", "Legs", "Feet",
	"Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand" }

local function Percent(value)
	return ("%." .. ns.db.statDecimals .. "f%%"):format(value)
end

--- Porcentagem com o índice (rating) ao lado, quando ligado.
local function Rated(value, rating)
	if ns.db.statRating and rating then
		return ("%s  |cff999999%d|r"):format(Percent(value), GetCombatRating(rating)), value
	end
	return Percent(value), value
end

local function Number(value)
	return BreakUpLargeNumbers(value), value
end

local function Primary(index)
	return function() return Number(select(2, UnitStat("player", index))) end
end

--- Durabilidade média (%) e custo total de reparo das peças equipadas.
function M.Repair()
	local current, maximum, cost = 0, 0, 0
	for slot = 1, 17 do
		local has, full = GetInventoryItemDurability(slot)
		if has and full then
			current, maximum = current + has, maximum + full
			local data = C_TooltipInfo.GetInventoryItem("player", slot)
			cost = cost + (data and data.repairCost or 0)
		end
	end
	return maximum > 0 and current / maximum * 100 or 100, cost
end

-- chave, nome, leitura (texto, número para saber se é zero)
M.STATS = {
	{ group = "Geral" },
	{ "ilvl", "Nível de item", function()
		local total, equipped = GetAverageItemLevel()
		local format = "%." .. ns.db.statDecimals .. "f"
		if total - equipped >= 0.01 then return (format .. " / " .. format):format(equipped, total) end
		return format:format(equipped)
	end },
	{ "health", "Vida", function() return Number(UnitHealthMax("player")) end },
	{ "power", "Recurso", function() return Number(UnitPowerMax("player")) end },
	{ "movement", "Velocidade de movimento", function() return Percent(GetUnitSpeed("player") / 7 * 100) end },
	{ "gcd", "Recarga global", function()
		return ("%.2f s"):format(math.max(0.75, 1.5 / (1 + UnitSpellHaste("player") / 100)))
	end },
	{ "durability", "Durabilidade média", function() return Percent((M.Repair())) end },
	{ "repair", "Custo de reparo", function()
		local _, cost = M.Repair()
		return GetMoneyString(cost), cost
	end },
	{ "honor", "Nível de honra", function() return Number(UnitHonorLevel("player")) end },
	{ "honorxp", "Progresso de honra", function() return ("%d / %d"):format(UnitHonor("player"), UnitHonorMax("player")) end },
	{ group = "Atributos" },
	{ "str", "Força", Primary(1), primary = 1 },
	{ "agi", "Agilidade", Primary(2), primary = 2 },
	{ "int", "Intelecto", Primary(4), primary = 4 },
	{ "stamina", "Vigor", Primary(3) },
	{ group = "Melhorias" },
	{ "crit", "Acerto crítico", function() return Rated(GetCritChance(), CR_CRIT_MELEE) end },
	{ "haste", "Aceleração", function() return Rated(UnitSpellHaste("player"), CR_HASTE_SPELL) end },
	{ "mastery", "Maestria", function() return Rated(GetMasteryEffect(), CR_MASTERY) end },
	{ "versatility", "Versatilidade", function()
		return Rated(GetCombatRatingBonus(CR_VERSATILITY_DAMAGE_DONE) + GetVersatilityBonus(CR_VERSATILITY_DAMAGE_DONE),
			CR_VERSATILITY_DAMAGE_DONE)
	end },
	{ "leech", "Sorver", function() return Rated(GetLifesteal(), CR_LIFESTEAL) end },
	{ "avoidance", "Evasiva", function() return Rated(GetAvoidance(), CR_AVOIDANCE) end },
	{ "speed", "Velocidade", function() return Rated(GetSpeed(), CR_SPEED) end },
	{ group = "Ataque" },
	{ "ap", "Poder de ataque", function()
		local base, up, down = UnitAttackPower("player")
		return Number(base + up + down)
	end },
	{ "damage", "Dano", function()
		local low, high = UnitDamage("player")
		return ("%.0f - %.0f"):format(low, high), high
	end },
	{ "attackspeed", "Velocidade de ataque", function()
		local main, off = UnitAttackSpeed("player")
		return off and ("%.2f / %.2f"):format(main, off) or ("%.2f"):format(main)
	end },
	{ "dps", "DPS da arma", function()
		local low, high = UnitDamage("player")
		local speed = UnitAttackSpeed("player")
		return ("%.0f"):format((low + high) / 2 / speed)
	end },
	{ "spellpower", "Poder mágico", function() return Number(GetSpellBonusDamage(2)) end },
	{ "manaregen", "Regeneração de mana", function()
		local base = GetManaRegen()
		return Number(math.floor(base * 5))
	end },
	{ "powerregen", "Regeneração do recurso", function()
		local regen = GetPowerRegen()
		return ("%.1f"):format(regen), regen
	end },
	{ group = "Defesa" },
	{ "armor", "Armadura", function() return Number(select(2, UnitArmor("player"))) end },
	{ "dodge", "Esquiva", function() return Rated(GetDodgeChance(), CR_DODGE) end },
	{ "parry", "Aparo", function() return Rated(GetParryChance(), CR_PARRY) end },
	{ "block", "Bloqueio", function() return Rated(GetBlockChance(), CR_BLOCK) end },
	{ "stagger", "Cambaleio", function()
		local value = C_PaperDollInfo.GetStaggerPercentage("player")
		return Percent(value), value
	end },
}

--- Texto de um atributo; nil se deve sumir (escondido, zerado ou de outra classe).
local function Value(stat)
	if ns.db.statHidden[stat[1]] then return end
	if ns.forever and (stat[1] == "mastery" or stat[1] == "versatility") then return end -- não existem no Forever
	if stat.primary and ns.db.statRelevant then
		local spec = C_SpecializationInfo.GetSpecialization()
		local primary = spec and select(6, C_SpecializationInfo.GetSpecializationInfo(spec))
		if primary and primary ~= stat.primary then return end
	end
	local ok, text, number = pcall(stat[3])
	if not ok or not text then return "—" end
	if ns.db.statRelevant and number and not issecretvalue(number) and number == 0 then return end
	return text
end

local function Line(i)
	if not lines[i] then
		local name = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		local value = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		name:SetPoint("TOPLEFT", 6, -(i - 1) * 15)
		value:SetPoint("TOPRIGHT", -4, -(i - 1) * 15)
		lines[i] = { name, value }
	end
	return lines[i]
end

local function RefreshStats()
	local count, pendingGroup = 0, nil
	local _, class = UnitClass("player")
	local color = C_ClassColor.GetClassColor(class)
	local function Add(name, value, header)
		count = count + 1
		local line = Line(count)
		line[1]:SetText(name)
		line[2]:SetText(value)
		if header and ns.db.statClassColor then
			line[1]:SetTextColor(color.r, color.g, color.b)
		elseif header then
			line[1]:SetTextColor(1, 0.82, 0)
		else
			line[1]:SetTextColor(0.85, 0.85, 0.85)
		end
		line[1]:Show()
		line[2]:Show()
	end
	for _, stat in ipairs(M.STATS) do
		if stat.group then
			pendingGroup = stat.group
		else
			local value = Value(stat)
			if value then
				if pendingGroup then
					Add(ns.T(pendingGroup), "", true)
					pendingGroup = nil
				end
				Add(ns.T(stat[2]), value)
			end
		end
	end
	for i = count + 1, #lines do
		lines[i][1]:Hide()
		lines[i][2]:Hide()
	end
	content:SetHeight(math.max(1, count * 15))
end

--- Nível, durabilidade, barra e custo de reparo sobre cada peça.
local function RefreshSlots()
	for _, name in ipairs(SLOTS) do
		local button = _G["Character" .. name .. "Slot"]
		if button then
			local slot = button:GetID()
			local set = overlays[name]
			if not set then
				local holder = CreateFrame("Frame", nil, button)
				holder:SetAllPoints()
				holder:SetFrameLevel(button:GetFrameLevel() + 5)
				set = {}
				for key, point in pairs({ level = "TOP", percent = "BOTTOM", cost = "CENTER" }) do
					set[key] = holder:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
					set[key]:SetPoint(point, 0, point == "TOP" and -1 or (point == "BOTTOM" and 2 or 0))
				end
				set.bar = holder:CreateTexture(nil, "OVERLAY")
				set.bar:SetPoint("BOTTOMLEFT")
				set.bar:SetHeight(3)
				overlays[name] = set
			end
			local link = GetInventoryItemLink("player", slot)
			local level = link and C_Item.GetDetailedItemLevelInfo(link)
			set.level:SetText(ns.db.slotLevel and level or "")
			ns.Glow(button, link and GetInventoryItemQuality("player", slot))
			local has, full = GetInventoryItemDurability(slot)
			local part = has and full and full > 0 and has / full
			set.percent:SetText(ns.db.slotDurability and part and part < 1 and ("%d%%"):format(part * 100) or "")
			set.bar:SetShown(ns.db.slotBar and part and true or false)
			if part then
				set.bar:SetWidth(math.max(1, button:GetWidth() * part))
				set.bar:SetColorTexture(1 - part, part, 0, 0.9)
			end
			local data = ns.db.slotRepair and part and part < 1 and C_TooltipInfo.GetInventoryItem("player", slot)
			local cost = data and data.repairCost or 0
			set.cost:SetText(cost > 0 and ("%dg"):format(math.ceil(cost / 10000)) or "")
		end
	end
end

local arrow

--- Abre a janela de personagem do jogo (clique no menu do addon).
function M.Open()
	if InCombatLockdown() then return end
	if not (PaperDollFrame and PaperDollFrame:IsVisible()) then ToggleCharacter("PaperDollFrame") end
end

--- Redesenha a tela, o painel e as peças, se a janela do personagem estiver aberta.
function M.Refresh()
	if not panel or not PaperDollFrame:IsVisible() then return end
	panel:SetShown(ns.db.statPanel)
	if ns.db.statPanel then RefreshStats() end
	RefreshSlots()
end

--- Botão da aba de opções.
function M.Test()
	M.Open()
end

--- Monta o painel lateral e o botão dele na janela do personagem.
function M.Init()
	-- quem vem da tela sobreposta (até a 0.48) começa com o painel fechado, para não ver tudo duas vezes
	if ns.db.characterModern ~= nil then ns.db.statPanel, ns.db.characterModern = false, nil end
	if not ns.Enabled("character") or not PaperDollFrame then return end
	panel = CreateFrame("Frame", "MVSMPVPStats", PaperDollFrame)
	panel:SetPoint("TOPLEFT", CharacterFrame, "TOPRIGHT", 4, 0)
	panel:SetPoint("BOTTOMLEFT", CharacterFrame, "BOTTOMRIGHT", 4, 0)
	panel:SetWidth(240)
	local back = panel:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0.04, 0.05, 0.06, 0.94)
	local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -8)
	scroll:SetPoint("BOTTOMRIGHT", -26, 8)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(208, 1)
	scroll:SetScrollChild(content)
	arrow = ns.ClassButton(CreateFrame("Button", nil, PaperDollFrame, "UIPanelButtonTemplate"))
	arrow:SetSize(26, 20)
	arrow:SetPoint("TOPRIGHT", CharacterFrame, "TOPRIGHT", -26, -1) -- na barra de título, ao lado do X
	arrow:SetFrameStrata("HIGH")
	arrow:SetText("»")
	arrow:SetScript("OnClick", function()
		ns.db.statPanel = not ns.db.statPanel
		M.Refresh()
	end)
	PaperDollFrame:HookScript("OnShow", M.Refresh)
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_DURABILITY", "UNIT_STATS",
		"COMBAT_RATING_UPDATE", "PLAYER_SPECIALIZATION_CHANGED", "UNIT_MAXHEALTH", "PLAYER_REGEN_ENABLED" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event, unit)
		if (event == "UNIT_STATS" or event == "UNIT_MAXHEALTH") and unit ~= "player" then return end
		M.Refresh()
	end)
end
