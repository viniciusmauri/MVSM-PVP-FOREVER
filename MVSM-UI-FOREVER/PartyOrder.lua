-- Ordem dos frames de grupo (você em cima, no meio ou embaixo) e teclas para mirar pela posição.
-- Só reancora, e só fora de combate; quem é quem continua sendo decisão do jogo.
local _, ns = ...

local M = {}
ns.modules.party = M

local OWN = { "player", "party1", "party2", "party3", "party4" }
local waiting
local keys = {}

--- Lista com o jogador na posição pedida ("top", "middle", "bottom"); os outros mantêm a ordem.
function M.Order(frames, isPlayer, mode)
	local others, me = {}, nil
	for _, frame in ipairs(frames) do
		if not me and isPlayer(frame) then me = frame else others[#others + 1] = frame end
	end
	if not me then return others end
	local index = mode == "top" and 1 or mode == "bottom" and #others + 1 or math.floor(#others / 2) + 1
	table.insert(others, index, me)
	return others
end

local function IsPlayer(frame)
	local unit = frame.unit
	if not unit or issecretvalue(unit) then return false end
	if unit == "player" then return true end
	local same = UnitIsUnit(unit, "player")
	return not issecretvalue(same) and same or false
end

--- Reancora os frames visíveis, um depois do outro.
function M.Apply()
	local party = CompactPartyFrame
	if not M.running or ns.db.partyPlace == "game" or not party or not party.memberUnitFrames then return end
	if InCombatLockdown() then
		waiting = true
		return
	end
	waiting = nil
	local shown = {}
	for _, frame in ipairs(party.memberUnitFrames) do
		if frame:IsShown() then shown[#shown + 1] = frame end
	end
	if #shown < 2 then return end
	local horizontal = EditModeManagerFrame:ShouldRaidFrameUseHorizontalRaidGroups(party.groupType)
	local top = -party.title:GetHeight()
	local last
	for _, frame in ipairs(M.Order(shown, IsPlayer, ns.db.partyPlace)) do
		frame:ClearAllPoints()
		if not last then
			if horizontal then frame:SetPoint("TOPLEFT", party, "TOPLEFT", 0, top) else frame:SetPoint("TOP", party, "TOP", 0, top) end
		elseif horizontal then
			frame:SetPoint("LEFT", last, "RIGHT", 0, 0)
		else
			frame:SetPoint("TOP", last, "BOTTOM", 0, 0)
		end
		last = frame
	end
	-- os pets ficam depois do último da ordem nova (com borda, o jogo já os prende nela)
	local pet = party.petUnitFrames and party.petUnitFrames[1]
	if pet and pet:IsShown() and not horizontal and not party.borderFrame:IsShown() then
		pet:ClearAllPoints()
		pet:SetPoint("TOP", last, "BOTTOM")
	end
end

--- Em grupo de raide o jogo pode usar raid1 a raid5: aqui todos voltam a ser player e party1 a party4.
local function Own(unit)
	for _, own in ipairs(OWN) do
		local same = unit == own or UnitIsUnit(unit, own)
		if not issecretvalue(same) and same then return own end
	end
end

--- Quem está no grupo, de cima para baixo: a ordem do jogo com você na posição escolhida.
function M.Units()
	local units, seen = {}, {}
	local function Add(unit)
		if not unit or seen[unit] then return end
		seen[unit] = true
		units[#units + 1] = unit
	end
	for _, frame in ipairs(CompactPartyFrame and CompactPartyFrame.memberUnitFrames or {}) do
		if frame:IsShown() and frame.unit and not issecretvalue(frame.unit) then Add(Own(frame.unit)) end
	end
	for _, unit in ipairs(OWN) do -- quem os frames do jogo não mostram (estilo antigo, por exemplo)
		if UnitExists(unit) then Add(unit) end
	end
	if ns.db.partyPlace == "game" then return units end
	return M.Order(units, function(unit) return unit == "player" end, ns.db.partyPlace)
end

--- Botões invisíveis das teclas "aliado 1 a 5" (Bindings.xml). A tecla é escolhida no próprio jogo.
local function CreateKeys()
	local function Key(name)
		local key = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
		key:RegisterForClicks("AnyDown", "AnyUp") -- este modelo age num só dos dois, conforme a opção do jogo
		key:SetAttribute("type", "target")
		return key
	end
	for i = 1, 5 do keys[i] = Key("MVSMPVPAlly" .. i) end
end

--- Aponta cada tecla de aliado para quem está naquela posição.
local function Aim()
	if not keys[1] then CreateKeys() end
	local units = M.Units()
	for i, key in ipairs(keys) do key:SetAttribute("unit", units[i]) end
end

--- Refaz as teclas e a ordem; em combate, espera acabar.
local function Update()
	waiting = InCombatLockdown()
	if waiting then return end
	Aim()
	M.Apply()
end

--- Volta à ordem do jogo ou aplica a escolhida.
function M.Refresh()
	if InCombatLockdown() then return end
	if M.running then Aim() end
	ns.modules.healframes.Layout()
	if not CompactPartyFrame then return end
	if ns.db.partyPlace == "game" then CompactPartyFrame:UpdateLayout() else M.Apply() end
end

function M.Init()
	if not ns.Enabled("party") then return end
	M.running = true
	for i = 1, 5 do _G["BINDING_NAME_CLICK MVSMPVPAlly" .. i .. ":LeftButton"] = ns.T("Mirar aliado %d"):format(i) end
	if CompactPartyFrame then
		hooksecurefunc(CompactPartyFrame, "UpdateLayout", M.Apply)
		hooksecurefunc(CompactPartyFrame, "RefreshMembers", M.Apply) -- este usa a referência guardada do UpdateLayout
	end
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("GROUP_ROSTER_UPDATE")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", function(_, event)
		if event ~= "PLAYER_REGEN_ENABLED" then
			C_Timer.After(0, Update) -- depois de o jogo trocar as unidades
		elseif waiting then
			Update()
		end
	end)
	Update()
end
