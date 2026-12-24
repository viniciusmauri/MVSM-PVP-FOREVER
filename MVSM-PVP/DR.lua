-- Diminishing returns (ideia do ArenaDR Nameplates, código próprio). O jogo entrega o DR dos inimigos em
-- valores secretos e só o mostra nos frames de arena dele; aqui esses ícones são copiados, conforme o
-- jogo os desenha, para as placas, o alvo e o foco. "Meus DRs" sai do controle aplicado em você.
local _, ns = ...

local M = {}
ns.modules.dr = M

local WINDOW = 20 -- segundos da janela quando o jogo não deixa ler o tempo
local TRINKET = 1322720
local CVAR = "spellDiminishPVPEnemiesEnabled"
local RED = { 0.9, 0.1, 0.1 }

-- tipo de perda de controle -> categoria de DR, e as magias que fogem da regra
M.LOC = { STUN_MECHANIC = "stun", STUN = "incapacitate", CONFUSE = "incapacitate", FEAR = "disorient",
	FEAR_MECHANIC = "disorient", CHARM = "disorient", POSSESS = "disorient", CYCLONE = "disorient",
	ROOT = "root", SILENCE = "silence", DISARM = "disarm" }
M.SPELLS = { [2094] = "disorient", [31661] = "disorient", [33786] = "disorient", [51514] = "incapacitate" }

local enemy = setmetatable({}, { __mode = "k" }) -- item do jogo -> estado copiado dele
local hooked = setmetatable({}, { __mode = "k" })
local mine, rows, bound, trinkets = {}, {}, {}, {}
local seq, testing, testRun = 0, false, 0

local function Secret(value)
	return issecretvalue and issecretvalue(value) or false
end

local function Entry(item, arena)
	local e = enemy[item]
	if not e then
		seq = seq + 1
		e = { arena = arena, seq = seq }
		enemy[item] = e
	end
	return e
end

--- Começa a copiar um ícone de DR do jogo.
function M.Track(item, arena)
	if hooked[item] then return end
	hooked[item] = true
	local function On(object, method, fn)
		if object and object[method] then hooksecurefunc(object, method, fn) end
	end
	On(item.Icon, "SetTexture", function(_, texture)
		Entry(item, arena).texture = texture
		M.Render()
	end)
	-- o jogo só liga a contagem quando o controle acaba
	On(item.Cooldown, "SetCooldown", function(_, start, duration)
		local e = Entry(item, arena)
		if Secret(start) or Secret(duration) then
			e.start, e.duration = GetTime(), WINDOW
		else
			e.start, e.duration = start, duration
		end
		M.Render()
	end)
	On(item.Cooldown, "Clear", function()
		local e = Entry(item, arena)
		e.start, e.duration = nil, nil
		M.Render()
	end)
	On(item.ImmunityIndicator, "SetShown", function(_, immune)
		Entry(item, arena).immune = immune
		M.Render()
	end)
	On(item, "Hide", function()
		enemy[item] = nil
		M.Render()
	end)
	Entry(item, arena).texture = item.Icon:GetTexture()
end

local function HookTrays()
	for i = 1, 3 do
		local member = _G["CompactArenaFrameMember" .. i]
			or (CompactArenaFrame and CompactArenaFrame.memberUnitFrames and CompactArenaFrame.memberUnitFrames[i])
		local tray = member and member.SpellDiminishStatusTray
		if tray and not hooked[tray] then
			hooked[tray] = true
			hooksecurefunc(tray, "CreateTrayItemForCategory", function(self)
				for item in self.trayItemPool:EnumerateActive() do M.Track(item, i) end
			end)
		end
	end
end

--- Lê o controle aplicado em você e conta os estágios.
function M.ReadSelf()
	local now, present = GetTime(), {}
	for i = 1, C_LossOfControl.GetActiveLossOfControlDataCount() do
		local data = C_LossOfControl.GetActiveLossOfControlData(i)
		if data and not Secret(data.locType) then
			local spell = data.spellID
			local kind = (not Secret(spell) and M.SPELLS[spell]) or M.LOC[data.locType]
			if kind then present[kind] = data end
		end
	end
	for kind, data in pairs(present) do
		local e = mine[kind]
		if not e or (e.ends and e.ends <= now) then
			seq = seq + 1
			e = { count = 0, seq = seq }
			mine[kind] = e
		end
		local aura = data.auraInstanceID
		if Secret(aura) then aura = nil end
		if not e.active or (aura and e.aura ~= aura) then e.count = e.count + 1 end
		e.active, e.aura, e.ends, e.texture = true, aura, nil, data.iconTexture
		e.start, e.duration, e.immune = nil, nil, e.count >= 2
	end
	for kind, e in pairs(mine) do
		if e.active and not present[kind] then
			e.active, e.ends, e.start, e.duration = false, now + WINDOW, now, WINDOW
		end
	end
	M.Render()
end

--- Qual inimigo de arena é a unidade (nil se o jogo esconder).
local function Index(unit)
	return ns.modules.plates.ArenaNumber(unit)
end

--- Placas visíveis por inimigo de arena. O jogo não aceita "arena1" para pedir a placa: é o contrário,
--- cada placa na tela diz de quem é.
local function ArenaPlates()
	local found = {}
	for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
		local token = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
		local i = token and Index(token)
		if i then found[i] = plate end
	end
	return found
end

local function Row(key)
	local row = rows[key]
	if not row then
		row = CreateFrame("Frame", nil, UIParent)
		row:SetFrameStrata("MEDIUM")
		row.icons = {}
		rows[key] = row
	end
	return row
end

local function Icon(row, n)
	local f = row.icons[n]
	if f then return f end
	f = CreateFrame("Frame", nil, row)
	local back = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	back:SetPoint("TOPLEFT", -1, 1)
	back:SetPoint("BOTTOMRIGHT", 1, -1)
	back:SetColorTexture(0, 0, 0, 0.9)
	f.red = f:CreateTexture(nil, "BORDER")
	f.red:SetPoint("TOPLEFT", -2, 2)
	f.red:SetPoint("BOTTOMRIGHT", 2, -2)
	f.red:SetColorTexture(RED[1], RED[2], RED[3], 1)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.cooldown = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
	f.cooldown:SetAllPoints()
	f.cooldown:SetReverse(true)
	f.cooldown:SetScript("OnCooldownDone", function() M.Render() end)
	local top = CreateFrame("Frame", nil, f)
	top:SetAllPoints()
	top:SetFrameLevel(f.cooldown:GetFrameLevel() + 1)
	f.half = top:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	f.half:SetPoint("BOTTOMRIGHT", 3, -3)
	f.half:SetText("½")
	f.half:SetTextColor(0.3, 1, 0.3)
	f.im = top:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	f.im:SetPoint("TOP", 0, 6)
	f.im:SetText("IM")
	f.im:SetTextColor(1, 0.3, 0.3)
	row.icons[n] = f
	return f
end

--- ½ enquanto não está imune; borda vermelha e "IM" quando está. O jogo pode mandar o dado secreto.
local function Stage(f, immune)
	local show = ns.db.drStage
	f.half:SetShown(show)
	f.im:SetShown(show)
	if Secret(immune) then
		f.red:SetAlphaFromBoolean(immune, 1, 0)
		f.im:SetAlphaFromBoolean(immune, 1, 0)
		f.half:SetAlphaFromBoolean(immune, 0, 1)
	else
		f.red:SetAlpha(immune and 1 or 0)
		f.im:SetAlpha(immune and 1 or 0)
		f.half:SetAlpha(immune and 0 or 1)
	end
end

--- Desenha a lista numa fileira (ou coluna).
local function Fill(row, list)
	local size, gap, vertical = ns.db.drSize, ns.db.drGap, ns.db.drVertical
	for n, e in ipairs(list) do
		local f = Icon(row, n)
		f:SetSize(size, size)
		f:ClearAllPoints()
		local offset = (n - 1) * (size + gap)
		if vertical then f:SetPoint("TOP", row, "TOP", 0, -offset) else f:SetPoint("LEFT", row, "LEFT", offset, 0) end
		f.icon:SetTexture(e.texture)
		if e.duration then
			f.cooldown:SetCooldown(e.start, e.duration)
		elseif e.object then
			f.cooldown:SetCooldownFromDurationObject(e.object)
		else
			f.cooldown:Clear()
		end
		f.cooldown:SetHideCountdownNumbers(not ns.db.drTimer)
		if e.plain then
			f.red:SetAlpha(0)
			f.half:Hide()
			f.im:Hide()
		else
			Stage(f, e.immune)
		end
		f:Show()
	end
	for n = #list + 1, #row.icons do row.icons[n]:Hide() end
	local long = math.max(1, #list) * (size + gap) - gap
	row:SetSize(vertical and size or long, vertical and long or size)
	row:SetShown(#list > 0)
end

local function Sorted(list)
	table.sort(list, function(a, b) return a.seq < b.seq end)
	return list
end

local function Samples()
	return { { seq = 1, texture = 132298, start = GetTime(), duration = 16, immune = false },
		{ seq = 2, texture = 136071, start = GetTime(), duration = 9, immune = true } }
end

local function Enemies(arena)
	local list = {}
	if not arena then return list end
	for _, e in pairs(enemy) do
		if e.arena == arena then list[#list + 1] = e end
	end
	return Sorted(list)
end

local function Mine()
	local list, now = {}, GetTime()
	for _, e in pairs(mine) do
		if e.active or (e.ends and e.ends > now + 0.05) then list[#list + 1] = e end
	end
	return Sorted(list)
end

local ANCHORS = { top = { "BOTTOM", "TOP", 0, 14 }, bottom = { "TOP", "BOTTOM", 0, -4 },
	left = { "RIGHT", "LEFT", -6, 0 }, right = { "LEFT", "RIGHT", 6, 0 } }

local function OnPlate(key, plate, list, anchor, extra)
	local row = Row(key)
	if not plate then row:Hide() return end
	local a = ANCHORS[anchor]
	row:SetParent(plate)
	row:ClearAllPoints()
	row:SetPoint(a[1], plate, a[2], a[3] + (extra or 0), a[4])
	Fill(row, list)
end

local function Free(key, on, list)
	local row = Row(key)
	row:ClearAllPoints()
	row:SetPoint("CENTER", UIParent, "CENTER", ns.db[key .. "X"], ns.db[key .. "Y"])
	if on then Fill(row, list) else row:Hide() end
end

--- Redesenha tudo a partir do estado.
function M.Render()
	if not M.running then return end
	local plates = ArenaPlates()
	for i = 1, 3 do
		local unit, sample = "arena" .. i, testing and i == 1
		local plate = plates[i]
		if sample then plate = C_NamePlate.GetNamePlateForUnit("target") end
		OnPlate("plate" .. i, ns.db.drPlates and plate or nil, sample and Samples() or Enemies(i), ns.db.drAnchor)
		-- trinket do lado esquerdo da placa (mais para fora se o DR também estiver à esquerda)
		local t = trinkets[i]
		OnPlate("trinket" .. i, ns.db.drTrinket and (sample or (t and UnitExists(unit))) and plate or nil,
			{ { seq = 1, plain = true, texture = t and t.texture or TRINKET, object = t and t.object } }, "left",
			ns.db.drAnchor == "left" and -3 * (ns.db.drSize + ns.db.drGap) or 0)
	end
	for _, unit in ipairs({ "target", "focus" }) do
		bound[unit] = Index(unit) or bound[unit] -- a placa some às vezes; vale o último vínculo
		local key = unit == "target" and "drTarget" or "drFocus"
		Free(key, testing or ns.db[key], testing and Samples() or Enemies(bound[unit]))
	end
	Free("drSelf", testing or ns.db.drSelf, testing and Samples() or Mine())
end

--- Mostra exemplos por 20 segundos (a placa do alvo também); clicar de novo desliga.
function M.Test()
	if not M.running then return end
	testing = not testing
	testRun = testRun + 1
	M.Render()
	if testing then
		local run = testRun
		C_Timer.After(20, function()
			if testing and run == testRun then
				testing = false
				M.Render()
			end
		end)
	end
end

local function Reset()
	for item in pairs(enemy) do enemy[item] = nil end
	for key in pairs(mine) do mine[key] = nil end
	for key in pairs(trinkets) do trinkets[key] = nil end
	bound.target, bound.focus = nil, nil
end

--- O jogo só desenha o DR com a opção dele ligada.
local function Source()
	local _, instance = IsInInstance()
	if instance ~= "arena" or InCombatLockdown() then return end
	if not (ns.db.drPlates or ns.db.drTarget or ns.db.drFocus) or C_CVar.GetCVarBool(CVAR) then return end
	C_CVar.SetCVar(CVAR, "1")
	ns.Print(ns.T("liguei o DR dos inimigos nas opções do jogo, necessário para o DR da arena."))
end

local function Trinket(i)
	local t = trinkets[i] or {}
	trinkets[i] = t
	t.object = C_PvP.GetArenaCrowdControlDuration("arena" .. i)
end

local function OnEvent(_, event, unit, spell)
	if event == "LOSS_OF_CONTROL_ADDED" or event == "LOSS_OF_CONTROL_UPDATE" then
		if ns.db.drSelf then M.ReadSelf() end
		return
	end
	if event == "PLAYER_ENTERING_WORLD" or event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" then
		Reset() -- no Solo Shuffle os inimigos trocam a cada rodada
		HookTrays()
		Source()
	elseif event == "PLAYER_TARGET_CHANGED" then
		bound.target = nil
	elseif event == "PLAYER_FOCUS_CHANGED" then
		bound.focus = nil
	elseif event == "ARENA_OPPONENT_UPDATE" then
		HookTrays()
		for i = 1, 3 do
			if unit == "arena" .. i and UnitExists(unit) then C_PvP.RequestCrowdControlSpell(unit) end
		end
	elseif event == "ARENA_CROWD_CONTROL_SPELL_UPDATE" then
		for i = 1, 3 do
			if unit == "arena" .. i then
				Trinket(i)
				local ok, texture = pcall(C_Spell.GetSpellTexture, spell)
				if ok then trinkets[i].texture = texture end
			end
		end
	elseif event == "ARENA_COOLDOWNS_UPDATE" then
		for i = 1, 3 do
			if UnitExists("arena" .. i) then Trinket(i) end
		end
	end
	M.Render()
end

function M.Init()
	if not ns.Enabled("dr") then return end
	M.running = true
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ARENA_PREP_OPPONENT_SPECIALIZATIONS", "ARENA_OPPONENT_UPDATE",
		"ARENA_CROWD_CONTROL_SPELL_UPDATE", "ARENA_COOLDOWNS_UPDATE", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
		"PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "LOSS_OF_CONTROL_ADDED", "LOSS_OF_CONTROL_UPDATE" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", OnEvent)
	HookTrays()
end
