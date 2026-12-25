-- Melhoria de itens (ideia do Pawn), com os atributos do Forever: diz se uma peça é melhor que a equipada para a
-- função que você joga. Aqui ficam as contas; as marcas na tela estão em UpgradeUI.lua.
-- Não simula o combate: soma os atributos da peça vezes o peso de cada um. Encantamento, efeito de berloque,
-- velocidade da arma e bônus de conjunto ficam de fora da soma.
local _, ns = ...

local M = {}
ns.modules.upgrade = M

-- chave, nome e palavras das chaves de atributo do jogo que contam para ela
M.STATS = {
	{ "str", "Força", { "ITEM_MOD_STRENGTH_SHORT" } },
	{ "agi", "Agilidade", { "ITEM_MOD_AGILITY_SHORT" } },
	{ "sta", "Vigor", { "ITEM_MOD_STAMINA_SHORT" } },
	{ "int", "Intelecto", { "ITEM_MOD_INTELLECT_SHORT" } },
	{ "spi", "Espírito", { "ITEM_MOD_SPIRIT_SHORT" } },
	{ "ap", "Poder de ataque", { "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_MELEE_ATTACK_POWER_SHORT", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT",
		"ITEM_MOD_FERAL_ATTACK_POWER_SHORT" } },
	{ "spell", "Dano mágico", { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT", "ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT",
		"ITEM_MOD_FIRE_DAMAGE_DONE_SHORT", "ITEM_MOD_FROST_DAMAGE_DONE_SHORT", "ITEM_MOD_HOLY_DAMAGE_DONE_SHORT",
		"ITEM_MOD_NATURE_DAMAGE_DONE_SHORT", "ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT" } },
	{ "heal", "Cura", { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT" } },
	{ "mp5", "Mana a cada 5 s", { "ITEM_MOD_POWER_REGEN0_SHORT", "ITEM_MOD_MANA_REGENERATION_SHORT" } },
	{ "hit", "Acerto", { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_MELEE_RATING_SHORT", "ITEM_MOD_HIT_RANGED_RATING_SHORT",
		"ITEM_MOD_HIT_SPELL_RATING_SHORT" } },
	{ "crit", "Acerto crítico", { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_MELEE_RATING_SHORT", "ITEM_MOD_CRIT_RANGED_RATING_SHORT",
		"ITEM_MOD_CRIT_SPELL_RATING_SHORT" } },
	{ "haste", "Aceleração", { "ITEM_MOD_HASTE_RATING_SHORT" } },
	{ "def", "Defesa", { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", "ITEM_MOD_DODGE_RATING_SHORT", "ITEM_MOD_PARRY_RATING_SHORT",
		"ITEM_MOD_BLOCK_RATING_SHORT" } },
	{ "armor", "Armadura", { "RESISTANCE0_NAME" } },
	{ "dps", "DPS da arma", { "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" } },
}
local KEYS = {} -- chave do jogo -> chaves daqui
for _, stat in ipairs(M.STATS) do
	for _, name in ipairs(stat[3]) do
		KEYS[name] = KEYS[name] or {}
		table.insert(KEYS[name], stat[1])
	end
end

-- Pontos de partida por função, com o atributo principal valendo 1. São estimativa, não simulação nem guia.
M.ROLES = {
	str = { "Corpo a corpo (Força)", { str = 1, agi = 0.7, sta = 0.4, ap = 0.5, hit = 1, crit = 0.9, haste = 0.7, armor = 0.01, dps = 4 } },
	agi = { "Corpo a corpo (Agilidade)", { agi = 1, str = 0.6, sta = 0.4, ap = 0.5, hit = 1, crit = 0.9, haste = 0.7, armor = 0.01, dps = 4 } },
	ranged = { "À distância", { agi = 1, sta = 0.4, int = 0.2, ap = 0.5, hit = 1, crit = 0.9, haste = 0.6, armor = 0.01, dps = 3 } },
	caster = { "Dano mágico", { spell = 1, int = 0.5, sta = 0.4, spi = 0.15, mp5 = 0.6, hit = 1, crit = 0.7, haste = 0.7, armor = 0.005 } },
	healer = { "Cura", { heal = 1, int = 0.6, sta = 0.4, spi = 0.5, mp5 = 1.8, crit = 0.5, haste = 0.6, armor = 0.005 } },
	tank = { "Tanque", { sta = 1, str = 0.5, agi = 0.6, def = 1, armor = 0.05, hit = 0.4, ap = 0.15, dps = 2 } },
}
-- funções de cada classe; a primeira é a do primeiro uso (Priest e Shaman começam na cura)
M.CLASSES = { WARRIOR = { "str", "tank" }, PALADIN = { "str", "healer", "tank" }, HUNTER = { "ranged" }, ROGUE = { "agi" },
	PRIEST = { "healer", "caster" }, SHAMAN = { "healer", "caster", "str" }, MAGE = { "caster" }, WARLOCK = { "caster" },
	DRUID = { "agi", "healer", "caster", "tank" } }

-- armadura mais pesada de cada classe; placa e malha entram no nível 40
local HEAVY = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2, MAGE = 1, PRIEST = 1, WARLOCK = 1 }
local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
	INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 },
	INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }
M.LAST = 18 -- o espaço de arma à distância existe no Forever

local cache, count = {}, 0 -- link -> resultado da comparação
local parts = {} -- link -> atributos lidos

-- Função e pesos -----------------------------------------------------------------------------------

local function Class()
	return (select(2, UnitClass("player")))
end

--- Função escolhida para a classe e o nome dela.
function M.Role()
	local roles = M.CLASSES[Class()]
	local role = ns.db.upRole[Class()] or roles[1]
	return role, ns.T(M.ROLES[role][1])
end

--- Funções da classe, para o menu.
function M.Choices()
	local choices = {}
	for i, role in ipairs(M.CLASSES[Class()]) do choices[i] = { role, ns.T(M.ROLES[role][1]) } end
	return choices
end

function M.SetRole(role)
	ns.db.upRole[Class()] = role
	M.Changed()
end

--- Chave dos pesos guardados: classe e função.
local function Saved()
	return Class() .. ":" .. M.Role()
end

--- Pesos em uso e se foram mudados pela pessoa.
function M.Weights()
	local own = ns.db.upWeights[Saved()]
	return own or M.ROLES[M.Role()][2], own ~= nil
end

--- Cópia dos pesos em uso, já guardada como sua.
local function Own()
	local weights, own = M.Weights()
	if own then return weights end
	local copy = {}
	for key, value in pairs(weights) do copy[key] = value end
	ns.db.upWeights[Saved()] = copy
	return copy
end

function M.SetWeight(key, value)
	Own()[key] = math.max(0, math.floor(value * 1000 + 0.5) / 1000)
	M.Changed()
end

function M.Default()
	ns.db.upWeights[Saved()] = nil
	M.Changed()
end

-- nomes aceitos num texto colado -> chave
local PASTE = { strength = "str", agility = "agi", stamina = "sta", intellect = "int", spirit = "spi", ap = "ap", attackpower = "ap",
	spelldamage = "spell", spellpower = "spell", healing = "heal", spellhealing = "heal", mp5 = "mp5", hitrating = "hit", hit = "hit",
	critrating = "crit", crit = "crit", hasterating = "haste", haste = "haste", defenserating = "def", defense = "def", armor = "armor", dps = "dps" }

--- Aplica pesos colados ("Strength=2, Agility=1.4, Ap=1"), levados à escala em que o maior dos atributos vale 1. true se entendeu.
function M.Paste(text)
	local read, top = {}, 0
	for name, value in text:lower():gmatch("(%w+)%s*=%s*(%d+%.?%d*)") do
		local key = PASTE[name]
		if key then
			read[key] = tonumber(value)
			if key ~= "dps" and key ~= "mp5" then top = math.max(top, read[key]) end
		end
	end
	if top == 0 then return false end
	local weights = {}
	for key, value in pairs(read) do weights[key] = math.floor(value / top * 1000 + 0.5) / 1000 end
	ns.db.upWeights[Saved()] = weights
	M.Changed()
	return true
end

-- Comparação ---------------------------------------------------------------------------------------

--- O mesmo item sem encantamento, para comparar peça com peça.
local function Bare(link)
	return (link:gsub("(item:%d+):[^:|]*", "%1:", 1))
end

--- Tudo que a conta usa de uma peça, ou nil enquanto o jogo não a carregou.
local function Read(link)
	local item = parts[link]
	if item then return item end
	local id, _, _, place, _, class, subclass = C_Item.GetItemInfoInstant(link)
	local level = id and C_Item.IsItemDataCachedByID(id) and C_Item.GetDetailedItemLevelInfo(link)
	if not level then return end
	item = { id = id, place = place, class = class, subclass = subclass, level = level, values = {}, two = place == "INVTYPE_2HWEAPON" }
	item.minLevel, item.set = select(5, C_Item.GetItemInfo(link)) or 0, select(16, C_Item.GetItemInfo(link))
	for name, value in pairs(C_Item.GetItemStats(Bare(link)) or {}) do
		for _, key in ipairs(KEYS[name] or {}) do item.values[key] = (item.values[key] or 0) + value end
	end
	parts[link] = item
	return item
end

--- Atributos vezes pesos. O DPS da arma na mão secundária vale metade.
local function Score(item, weights, slot)
	local sum = 0
	for key, value in pairs(item.values) do
		local weight = weights[key] or 0
		if key == "dps" and slot == 17 then weight = weight / 2 end
		sum = sum + value * weight
	end
	return sum
end

--- A classe usa este tipo de peça?
local function Fits(item)
	if item.class == Enum.ItemClass.Armor and item.subclass >= 1 and item.subclass <= 4 and item.place ~= "INVTYPE_CLOAK" then
		local most = HEAVY[Class()]
		if most >= 3 and UnitLevel("player") < 40 and item.minLevel < 40 then most = most - 1 end
		return item.subclass <= most
	end
	-- o jogo sabe quem usa cada arma; peça de nível acima do seu ele também recusa, e ela é mostrada como "para depois"
	return item.minLevel > UnitLevel("player") or C_PlayerInfo.CanUseItem(item.id)
end

--- Espaços a comparar; nil quando trocaria de arma de duas mãos para uma, que não dá para comparar peça a peça.
local function Places(item, worn)
	local slots = SLOTS[item.place]
	if slots[1] ~= 16 and slots[1] ~= 17 or item.two then return slots end
	local main, off = worn(16), worn(17)
	if main and main.two then return end
	if item.place == "INVTYPE_WEAPON" and not (off and off.class == Enum.ItemClass.Weapon) then return { 16 } end
	return slots
end

local function Compute(link, id)
	local item = Read(link)
	if not item then return end
	if not Fits(item) then return { kind = "other" } end
	local pending
	local function Worn(slot)
		local now = GetInventoryItemLink("player", slot)
		local data = now and Read(now)
		if now and not data then pending = true end
		return data
	end
	local places = Places(item, Worn)
	if pending then return end
	if not places then return { kind = "swap" } end
	-- já usa uma igual: anel e berloque quase sempre só cabem um, então ela troca com a própria
	if #places == 2 and item.place ~= "INVTYPE_WEAPON" then
		for _, slot in ipairs(places) do
			if GetInventoryItemID("player", slot) == id then places = { slot } break end
		end
	end
	local weights = M.Weights()
	local trinket = item.place == "INVTYPE_TRINKET"
	local best
	for _, slot in ipairs(places) do
		local worn = Worn(slot)
		if pending then return end
		local value = worn and (trinket and worn.level or Score(worn, weights, slot)) or 0
		if slot == 16 and item.two then
			local off = Worn(17)
			value = value + (off and Score(off, weights, 17) or 0)
		end
		if not best or value < best.value then best = { value = value, slot = slot, worn = worn } end
	end
	if pending then return end
	local result = { kind = "same", slot = best.slot, levels = item.level - (best.worn and best.worn.level or 0),
		later = item.minLevel > UnitLevel("player") }
	if trinket then
		result.kind = "trinket" -- o que vale nele é o efeito, que não entra na conta
		return result
	end
	local score = Score(item, weights, best.slot)
	if best.value <= 0 then
		result.kind = score > 0 and "up" or "same"
		result.empty = true
		return result
	end
	result.percent = (score / best.value - 1) * 100
	if result.percent >= 1 then result.kind = "up" elseif result.percent <= -1 then result.kind = "down" end
	result.breaks = best.worn and best.worn.set and best.worn.set ~= item.set or nil
	return result
end

--- Compara um item com o equipado. nil: ainda carregando; false: não é equipamento ou já está em uso.
-- kind: up, down, same, trinket (só o nível), swap (duas mãos por uma) ou other (a classe não usa).
function M.Compare(link)
	if not link or issecretvalue(link) then return false end
	if cache[link] ~= nil then return cache[link] end
	local id, _, _, place = C_Item.GetItemInfoInstant(link)
	local result
	if not id or not SLOTS[place] then
		result = false
	else
		for slot = 1, M.LAST do
			if GetInventoryItemLink("player", slot) == link then result = false end
		end
		if result == nil then result = Compute(link, id) end
	end
	if result == nil then return end
	if count > 600 then
		wipe(cache) wipe(parts)
		count = 0
	end
	count = count + 1
	cache[link] = result
	return result
end

--- É melhoria de verdade, para marcar e avisar? Quem quebra bônus de conjunto fica de fora: a conta não o vê.
function M.Better(link)
	local result = M.Compare(link)
	return result and result.kind == "up" and not result.breaks and not result.later and result or nil
end

--- "6%" para a marca na recompensa; no berloque, os níveis a mais. nil se não melhora.
function M.Short(link)
	local result = M.Compare(link)
	if not result or result.later or result.breaks then return end
	if result.kind == "trinket" then return result.levels > 0 and tostring(result.levels) or nil end
	if result.kind ~= "up" then return end
	return result.empty and tostring(result.levels) or ("%d%%"):format(result.percent + 0.5)
end

--- Esquece as comparações (troca de equipamento, spec ou peso) e refaz o que estiver aberto.
function M.Changed()
	wipe(cache)
	count = 0
	if M.Refresh then M.Refresh() end
end
