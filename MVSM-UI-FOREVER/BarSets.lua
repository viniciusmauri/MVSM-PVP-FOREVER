-- Perfil de cada personagem e conjunto de talentos, para copiar em outro: barras, teclas, macros, a configuração do addon, o layout
-- do Modo de Edição e os ajustes do jogo que o addon mexe. O perfil se atualiza sozinho; copiar parte de um clique,
-- fora de combate, e guarda antes o que havia, para o Desfazer.
-- Barras na mesma classe: cópia exata, com cada magia no rank que o personagem tem. Em outra: o kick, os defensivos, o stun e as outras funções vão para os
-- mesmos botões, trocando de lugar com o que estava lá.
local _, ns = ...

local M = {}
ns.modules.barsets = M

-- As barras de possessão, de veículo e de luta de mascote (121 a 144) não são da pessoa.
local SLOTS = {}
for slot = 1, 180 do
	if slot <= 120 or slot > 144 then SLOTS[#SLOTS + 1] = slot end
end

-- Primeiro espaço de cada barra, na ordem do jogo; a 1 muda com a forma ou postura.
local BARS = { 1, 61, 49, 25, 37, 145, 157, 169 }

-- Função -> classe -> magias, da mais comum para a menos, pelo primeiro rank. Vale o rank que o personagem tem.
local ROLE_ORDER = { "kick", "stun", "cc", "burst", "move", "dispel", "purge" }
local ROLES = {
	kick = { WARRIOR = { 6552, 72 }, ROGUE = { 1766 }, SHAMAN = { 8042 }, MAGE = { 2139 }, PRIEST = { 15487 }, DRUID = { 16979 } },
	stun = { WARRIOR = { 12809 }, PALADIN = { 853 }, DRUID = { 5211 }, HUNTER = { 19577 }, ROGUE = { 408, 1833 } },
	cc = { MAGE = { 118 }, HUNTER = { 1499 }, DRUID = { 339, 2637 }, WARLOCK = { 5782 }, PRIEST = { 8122 }, PALADIN = { 20066 },
		WARRIOR = { 5246 }, ROGUE = { 2094, 6770 }, SHAMAN = { 2484 } },
	burst = { WARRIOR = { 12328, 1719 }, MAGE = { 12042, 11129, 12043 }, HUNTER = { 3045, 19574 }, ROGUE = { 13750, 14177, 13877 },
		SHAMAN = { 16166, 16188 }, PRIEST = { 10060, 14751 }, DRUID = { 5217 }, WARLOCK = { 18288 } },
	move = { WARRIOR = { 100, 20252 }, ROGUE = { 2983 }, DRUID = { 1850 }, HUNTER = { 5118 }, MAGE = { 1953 }, SHAMAN = { 2645 },
		PALADIN = { 1044 } },
	dispel = { PRIEST = { 527, 528 }, SHAMAN = { 526 }, PALADIN = { 4987, 1152 }, DRUID = { 2782, 8946 }, MAGE = { 475 } },
	purge = { SHAMAN = { 370 }, HUNTER = { 19801 } },
}
local DEFENSIVE = { WARRIOR = { 871, 12975 }, PALADIN = { 642, 498, 1022, 633 }, HUNTER = { 5384, 19263 }, ROGUE = { 5277, 1856 },
	PRIEST = { 17, 586, 13908 }, MAGE = { 11958, 11426, 1463 }, WARLOCK = { 6789, 6229 }, DRUID = { 22812, 22842 }, SHAMAN = { 8177 } }

local function Known(id)
	return C_SpellBook.IsSpellKnown(id) or C_SpellBook.IsSpellInSpellBook(id)
end

--- A magia no rank que o personagem tem: a própria, ou a de mesmo nome no livro dele. nil se não tiver nenhuma.
local function Mine(id)
	if Known(id) then return id end
	local name = C_Spell.GetSpellName(id)
	local own = name and C_Spell.GetSpellIDForSpellIdentifier(name)
	return own and Known(own) and own or nil
end

local function Base(id)
	return C_Spell.GetBaseSpell(id) or id
end

local function Class()
	return (select(2, UnitClass("player")))
end

--- Magias de cada função que o personagem tem: { kick = { ids }, def1 = { id }, ... }.
local function MyRoles()
	local class, mine = Class(), {}
	for _, role in ipairs(ROLE_ORDER) do
		local list = {}
		for _, id in ipairs(ROLES[role][class] or {}) do list[#list + 1] = Mine(id) end
		if #list > 0 then mine[role] = list end
	end
	local count = 0
	for _, id in ipairs(DEFENSIVE[class] or {}) do
		local own = Mine(id)
		if own then
			count = count + 1
			mine["def" .. count] = { own }
		end
	end
	return mine
end

--- Tabela nome da magia -> função. Pelo nome, um rank antigo na barra também conta.
local function RoleIndex(mine)
	local index = {}
	for role, ids in pairs(mine) do
		for _, id in ipairs(ids) do
			local name = C_Spell.GetSpellName(id)
			if name then index[name] = index[name] or role end
		end
	end
	return index
end

--- Primeiro espaço da barra 1 agora: a do Warrior muda com a postura e a do Druid, com a forma.
local function Main()
	local class, offset = Class(), C_ActionBar.GetBonusBarOffset()
	if (class == "WARRIOR" or class == "DRUID") and offset >= 1 and offset <= 4 then return (5 + offset) * 12 + 1 end
	return 1
end

--- Posição da macro que está num botão. O jogo pode devolver a magia dela no lugar da posição; o nome confere.
local function MacroIndex(slot, id)
	local name = C_ActionBar.GetActionText(slot)
	if type(id) == "number" and id > 0 and GetMacroInfo(id) == name then return id end
	local index = name and GetMacroIndexByName(name) or 0
	return index > 0 and index or nil
end

--- O que há num botão, num formato que serve para outro personagem. nil se vazio.
-- k = tipo, id, n = nome para o relatório, r = função (kick, stun, def1...).
local function Read(slot, roles)
	local kind, id = GetActionInfo(slot)
	if not kind then return end
	local action = { k = kind, id = id }
	if C_ActionBar.IsAssistedCombatAction(slot) then
		return { k = "assist" }
	elseif kind == "macro" then
		local index = MacroIndex(slot, id)
		if not index then return { k = "?" } end
		local name, _, body = GetMacroInfo(index)
		action.id, action.n, action.b = nil, name, body
		action.i = C_Macro.GetSelectedMacroIcon(index)
		action.c = index > Constants.MacroConsts.MAX_ACCOUNT_MACROS or nil -- só do personagem
		local spell = GetMacroSpell(index)
		action.r = spell and roles[C_Spell.GetSpellName(spell) or ""]
	elseif kind == "spell" then
		action.id = Base(id)
		action.n = C_Spell.GetSpellName(id)
		action.r = action.n and roles[action.n]
	elseif kind == "item" then
		-- trinket equipado: vale o que estiver no mesmo lugar do outro personagem
		for equip = 13, 14 do
			if GetInventoryItemID("player", equip) == id then action.k, action.id = "trinket", equip end
		end
		action.n = C_Item.GetItemNameByID(id)
	elseif kind == "equipmentset" then
		action.n, action.id = type(id) == "string" and id or C_EquipmentSet.GetEquipmentSetInfo(id), nil
	elseif kind == "summonmount" then
		action.n = C_MountJournal.GetMountInfoByID(id)
	elseif kind == "flyout" then
		action.n = GetFlyoutInfo(id)
	end
	return action
end

local function Same(a, b)
	if not a or not b then return a == b end
	return a.k == b.k and a.id == b.id and (a.k ~= "macro" or a.n == b.n and a.b == b.b) and (a.k ~= "equipmentset" or a.n == b.n)
end

-- Macros --------------------------------------------------------------------------------------------

--- Macro igual (nome e texto) que já existe aqui.
local function FindMacro(action)
	local account, own = GetNumMacros()
	local base = Constants.MacroConsts.MAX_ACCOUNT_MACROS
	for _, range in ipairs({ { 1, account }, { base + 1, base + own } }) do
		for index = range[1], range[2] do
			local name, _, body = GetMacroInfo(index)
			if name == action.n and body == action.b then return index end
		end
	end
end

--- Cria a macro que falta, sem mexer nas que existem. nil se a lista estiver cheia.
local function MakeMacro(action, report)
	local account, own = GetNumMacros()
	local room = own < Constants.MacroConsts.MAX_CHARACTER_MACROS
	local shared = account < Constants.MacroConsts.MAX_ACCOUNT_MACROS
	if not room and not shared then return end
	local index = CreateMacro(action.n, action.i or 134400, action.b, action.c and room or not shared)
	if index then report.macros = report.macros + 1 end
	return index
end

-- Pôr no botão --------------------------------------------------------------------------------------

--- Posição de um grupo de magias (portais, pets...) no livro.
local function FlyoutSlot(id)
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
			local item = C_SpellBook.GetSpellBookItemInfo(slot, Enum.SpellBookSpellBank.Player)
			if item and item.itemType == Enum.SpellBookItemType.Flyout and item.actionID == id then return slot end
		end
	end
end

--- Põe a ação no cursor, com as funções do próprio jogo. true se pegou.
local function Take(action, report)
	local kind, id = action.k, action.id
	ClearCursor()
	if kind == "spell" then
		local own = Mine(id)
		if own then C_Spell.PickupSpell(own) end
	elseif kind == "macro" then
		local index = FindMacro(action) or (ns.db.barSetMacros and MakeMacro(action, report))
		if index then PickupMacro(index) end
	elseif kind == "trinket" then
		local item = GetInventoryItemID("player", id)
		if item then C_Item.PickupItem(item) end
	elseif kind == "item" then
		C_Item.PickupItem(id)
	elseif kind == "summonmount" then
		local _, spell = C_MountJournal.GetMountInfoByID(id)
		if spell then C_Spell.PickupSpell(spell) else C_MountJournal.Pickup(0) end -- sem montaria: a favorita ao acaso
	elseif kind == "summonpet" then
		C_PetJournal.PickupPet(id)
	elseif kind == "flyout" then
		local slot = FlyoutSlot(id)
		if slot then C_SpellBook.PickupSpellBookItem(slot, Enum.SpellBookSpellBank.Player) end
	elseif kind == "equipmentset" then
		local set = action.n and C_EquipmentSet.GetEquipmentSetID(action.n)
		if set then C_EquipmentSet.PickupEquipmentSet(set) end
	elseif kind == "outfit" then
		C_TransmogOutfitInfo.PickupOutfit(id)
	elseif kind == "assist" then
		local spell = C_AssistedCombat.GetActionSpell()
		if spell then C_Spell.PickupSpell(spell) end
	end
	return GetCursorInfo() ~= nil
end

--- Troca dois botões de lugar; o segundo pode estar vazio.
local function Swap(from, to)
	ClearCursor()
	PickupAction(from)
	PlaceAction(to)
	if GetCursorInfo() then PlaceAction(from) end
	ClearCursor()
end

--- Cópia exata: cada botão fica como no guardado. O que o personagem não tem fica como está e entra no relatório.
local function Exact(slots, report)
	local roles = RoleIndex(MyRoles())
	for _, slot in ipairs(SLOTS) do
		local want, now = slots[slot], Read(slot, roles)
		local own = want and want.k == "spell" and Mine(want.id)
		-- a mesma magia no rank que este personagem tem já é a certa
		if not Same(want, now) and not (own and now and now.k == "spell" and now.id == Base(own)) then
			if not want then
				ClearCursor()
				PickupAction(slot)
				ClearCursor()
				report.cleared = report.cleared + 1
			elseif Take(want, report) then
				PlaceAction(slot)
				ClearCursor()
				report.placed = report.placed + 1
			else
				report.missing[#report.missing + 1] = want.n or want.k
			end
		end
	end
end

--- Os botões das barras à mostra, na ordem das barras: { número lógico, espaço do jogo }.
-- O número lógico não muda com a forma ou a postura, então serve entre classes.
local function Buttons()
	local list, shown = {}, { GetActionBarToggles() }
	for bar, first in ipairs(BARS) do
		if bar == 1 or shown[bar - 1] then
			local start = bar == 1 and Main() or first
			for i = 0, 11 do list[#list + 1] = { first + i, start + i } end
		end
	end
	return list
end

--- Outra classe: cada função vai para o botão que ela ocupa no guardado. Nada se perde: o que estava lá troca de
-- lugar ou vai para um botão vazio.
local function ByRole(set, report)
	local mine = MyRoles()
	local roles = RoleIndex(mine)
	local buttons = Buttons()
	local start = set.main or 1
	local function Saved(logical)
		return set.slots[logical <= 12 and start + logical - 1 or logical]
	end
	for _, button in ipairs(buttons) do
		local want, target = Saved(button[1]), button[2]
		if want then
			local function Fits(action)
				if want.r then return action and action.r == want.r end
				return Same(action, want)
			end
			local here = Read(target, roles)
			if not Fits(here) then
				local from, free, elsewhere
				for _, other in ipairs(buttons) do
					local action = Read(other[2], roles)
					if not action then
						if not Saved(other[1]) then free = free or other[2] end
					elseif Fits(action) then
						elsewhere = true
						-- outro botão desta mesma função no guardado fica onde está
						local kept = Saved(other[1])
						if not (kept and (want.r and kept.r == want.r or Same(kept, want))) then from = from or other[2] end
					end
				end
				if from then
					Swap(from, target)
					report.placed = report.placed + 1
				elseif not elsewhere then
					local action = want
					if want.r then
						action = mine[want.r] and { k = "spell", id = mine[want.r][1] }
					elseif want.k == "macro" and not FindMacro(want) then
						action = nil -- texto de macro de outra classe não serve aqui
					end
					if action and (not here or free) then
						if here then Swap(target, free) end
						if Take(action, report) then
							PlaceAction(target)
							ClearCursor()
							report.placed = report.placed + 1
						elseif here then
							Swap(free, target)
						end
					elseif action then
						report.missing[#report.missing + 1] = C_Spell.GetSpellName(action.id) or want.n or want.k
					end
				end
			end
		end
	end
end

-- Teclas ---------------------------------------------------------------------------------------------

--- Teclas de todos os comandos: { comando = { teclas } }.
local function ReadKeys()
	local keys = {}
	for i = 1, GetNumBindings() do
		local command, _, first, second = GetBinding(i)
		if first and not command:find("^HEADER_") then keys[command] = { first, second } end
	end
	return keys
end

--- Deixa as teclas como no guardado. Devolve quantos comandos mudaram.
local function WriteKeys(keys)
	local now, changed = ReadKeys(), {}
	for command, list in pairs(now) do
		local want = keys[command]
		if not want or want[1] ~= list[1] or want[2] ~= list[2] then changed[command] = true end
	end
	for command in pairs(keys) do
		if not now[command] then changed[command] = true end
	end
	-- primeiro solta todas, para uma tecla que trocou de comando não derrubar a outra
	for command in pairs(changed) do
		for _, key in pairs(now[command] or {}) do SetBinding(key, nil, C_KeyBindings.GetBindingContextForAction(command)) end
	end
	local count = 0
	for command in pairs(changed) do
		count = count + 1
		for i = 1, 2 do
			local key = keys[command] and keys[command][i]
			if key then SetBinding(key, command, C_KeyBindings.GetBindingContextForAction(command)) end
		end
	end
	if count > 0 then
		-- teclas valiam para a conta toda: passam a ser deste personagem, e os outros ficam como estão
		SaveBindings(Enum.BindingSet.Character)
	end
	return count
end

-- Ajustes do jogo ---------------------------------------------------------------------------------------

--- O que o addon já mudou no jogo por este personagem, mais as barras ligadas e o layout do Modo de Edição.
local function ReadGame()
	local cvars = { nameplateShowSelf = true }
	for name in pairs(ns.db.cvarBackup) do cvars[name] = true end
	for name in pairs(ns.db.profileBackup and ns.db.profileBackup.game or {}) do cvars[name] = true end
	for name in pairs(cvars) do cvars[name] = C_CVar.GetCVar(name) end
	return { cvars = cvars, bars = { GetActionBarToggles() }, layout = ns.modules.unlock.ReadLayout() }
end

--- true se algo mudou.
local function WriteGame(game)
	local changed = false
	for name, value in pairs(game.cvars) do
		if C_CVar.GetCVar(name) ~= value then
			ns.modules.plates.SetCVar(name, value) -- guarda o original, para o Restaurar das nameplates
			changed = true
		end
	end
	local now = { GetActionBarToggles() }
	for i, on in ipairs(game.bars) do
		if on ~= now[i] then
			SetActionBarToggles(unpack(game.bars))
			changed = true
			break
		end
	end
	return ns.modules.unlock.UseLayout(game.layout) or changed
end

-- Guardar e aplicar ------------------------------------------------------------------------------------

local function Me()
	return ns.Me() .. " " .. ns.modules.talents.Active()
end
M.Mine = Me

--- Fotografa as barras e teclas de agora.
local function Snapshot()
	local set = { slots = {}, keys = ReadKeys(), time = time(), main = Main(), group = ns.modules.talents.Active() }
	set.class = Class()
	set.name = ns.Short(ns.Me())
	set.tree = ns.modules.talents.Name(set.group)
	set.who = ns.modules.settings.Me()
	set.game = ReadGame()
	local roles = RoleIndex(MyRoles())
	for _, slot in ipairs(SLOTS) do set.slots[slot] = Read(slot, roles) end
	return set
end

--- Atualiza o perfil do personagem e do conjunto de talentos de agora.
function M.Save(quiet)
	local set = Snapshot()
	if quiet and not next(set.slots) then return end -- barras ainda não carregadas
	ns.db.barSets[Me()] = set
	if not quiet then ns.Print(ns.T("perfil deste personagem guardado.")) end
	return true
end

function M.Delete(key)
	ns.db.barSets[key] = nil
end

--- Guardados, com os da sua classe primeiro e depois por nome: { chave, dados }.
function M.List()
	local class = Class()
	local list = {}
	for key, set in pairs(ns.db.barSets) do list[#list + 1] = { key, set } end
	table.sort(list, function(a, b)
		local mine, other = a[2].class == class, b[2].class == class
		if mine ~= other then return mine end
		return a[1] < b[1]
	end)
	return list
end

--- Há o que desfazer neste personagem e conjunto?
function M.CanUndo()
	return ns.db.barUndo[Me()] ~= nil
end

local function Finish(report, keys)
	ClearCursor()
	ns.Print(ns.T("barras prontas: %d botões postos, %d limpos, %d macros criadas, %d teclas mudadas."):format(
		report.placed, report.cleared, report.macros, keys))
	if report.interface then ns.Print(ns.T("a interface e os ajustes do jogo também foram copiados.")) end
	if #report.missing > 0 then
		local names, seen = {}, {}
		for _, name in ipairs(report.missing) do
			if not seen[name] and #names < 12 then names[#names + 1] = name end
			seen[name] = true
		end
		ns.Print(ns.T("ficou de fora, porque este personagem não tem ou não há botão livre: %s."):format(table.concat(names, ", ")))
	end
	if report.interface then
		if MVSMPVPPanel then MVSMPVPPanel:Hide() end -- ela mostra as escolhas antigas
		ns.modules.unlock.AskReload()
	end
	return report
end

local function Report()
	return { placed = 0, cleared = 0, macros = 0, missing = {} }
end

--- Aplica um guardado. Sempre por clique.
function M.Apply(key)
	local set = ns.db.barSets[key]
	if not set or not ns.Enabled("barsets") then return end
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para mudar as barras.")) end
	local db, settings = ns.db, ns.modules.settings
	-- as escolhas do que copiar são lidas antes: a configuração copiada pode trazer outras
	local bars, wantKeys, game, ui = db.barSetBars, db.barSetKeys, db.barSetGame and set.game, db.barSetUi and set.who
	local undo = Snapshot()
	undo.ui = settings.IsOwn() and settings.Of(settings.Me()) or nil
	db.barUndo[Me()] = undo
	local report, keys = Report(), 0
	if game and WriteGame(game) then report.interface = true end
	if bars and set.class == Class() then Exact(set.slots, report) elseif bars then ByRole(set, report) end
	if wantKeys then keys = WriteKeys(set.keys) end
	if ui and not settings.SameAs(ui) then
		settings.Use(settings.Of(ui))
		report.interface = true
	end
	return Finish(report, keys)
end

--- As mudanças passam a valer só neste personagem ("own") ou na conta inteira ("account").
-- "back" larga a deste personagem e volta à da conta.
function M.Scope(kind)
	local settings = ns.modules.settings
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para editar.")) end
	if kind == "own" then
		settings.SetOwn(true) -- igual ao que está em uso: nada a recarregar
	elseif settings.IsOwn() then
		local undo = { ui = settings.Of(settings.Me()) }
		if kind == "account" then
			undo.shared = settings.ToAccount()
		else
			settings.SetOwn(false)
			if MVSMPVPPanel then MVSMPVPPanel:Hide() end
			ns.modules.unlock.AskReload()
		end
		ns.db.barUndo[Me()] = undo
	end
end

--- Volta ao que havia antes do último Aplicar. As macros criadas ficam.
function M.Undo()
	local old = ns.db.barUndo[Me()]
	if not old then return end
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para mudar as barras.")) end
	local report, keys, settings = Report(), 0, ns.modules.settings
	if old.shared then
		-- só tinha mudado de quem é a configuração
		settings.FromAccount(old.shared)
		ns.db.barUndo[Me()] = nil
		return report
	end
	if old.slots then
		Exact(old.slots, report)
		keys = WriteKeys(old.keys)
	end
	if old.game and WriteGame(old.game) then report.interface = true end
	if old.ui then
		settings.Use(old.ui)
		report.interface = true
	elseif settings.IsOwn() and old.game then
		settings.SetOwn(false)
		report.interface = true
	end
	ns.db.barUndo[Me()] = nil
	return Finish(report, keys)
end

-- Atualizar sozinho -------------------------------------------------------------------------------------

local waiting

--- Uma leitura só, alguns segundos depois da última mudança e fora de combate.
local Later
function Later()
	if waiting then waiting:Cancel() end
	waiting = C_Timer.NewTimer(8, function()
		waiting = nil
		if not ns.db.barSetAuto then return end
		if InCombatLockdown() then return Later() end
		M.Save(true)
	end)
end

function M.Init()
	if not ns.Enabled("barsets") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS",
		"UPDATE_MACROS", "EDIT_MODE_LAYOUTS_UPDATED" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", Later)
end
