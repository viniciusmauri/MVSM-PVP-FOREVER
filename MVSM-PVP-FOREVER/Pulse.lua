-- Ideia do Doom_CooldownPulse: o ícone pisca no meio da tela quando a habilidade volta do cooldown.
-- No 12.x o tempo pode ser secreto: um Cooldown invisível recebe a duração e avisa quando termina.
local _, ns = ...

local M = {}
ns.modules.pulse = M

local display, elapsed
local queue, watched, timers = {}, {}, {}

--- Diz se o usuário mandou ignorar a habilidade (nomes ou IDs separados por vírgula).
local function Ignored(spellID, name)
	name = (name or ""):lower()
	for entry in ns.db.pulseIgnore:gmatch("[^,]+") do
		entry = strtrim(entry):lower()
		if entry == tostring(spellID) or entry == name then return true end
	end
	return false
end

--- Anima o ícone: cresce e some.
local function Animate(_, delta)
	elapsed = elapsed + delta
	local progress = elapsed / (ns.db.pulseTime / 10)
	if progress >= 1 then
		display:SetScript("OnUpdate", nil)
		display:Hide()
		M.Next()
		return
	end
	display:SetScale(1 + progress * 0.5)
	-- aparece no primeiro quarto e apaga no resto
	local fade = progress < 0.25 and progress * 4 or (1 - progress) / 0.75
	display:SetAlpha(fade * ns.db.pulseOpacity / 100)
end

--- Cria o ícone uma vez.
local function Create()
	if display then return end
	display = CreateFrame("Frame", nil, UIParent)
	display:SetFrameStrata("FULLSCREEN_DIALOG")
	display.icon = display:CreateTexture(nil, "ARTWORK")
	display.icon:SetAllPoints()
	display.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	display.name = display:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	display.name:SetPoint("TOP", display, "BOTTOM", 0, -4)
	display:Hide()
end

--- Mostra o próximo da fila, se o ícone estiver livre.
function M.Next()
	if display:IsShown() then return end
	local item = table.remove(queue, 1)
	if not item then return end
	local size = ns.db.pulseSize
	display:SetSize(size, size)
	display:ClearAllPoints()
	display:SetPoint("CENTER", UIParent, "CENTER", ns.db.pulseX, ns.db.pulseY)
	display.icon:SetTexture(item.icon)
	display.name:SetText(ns.db.pulseName and item.name or "")
	elapsed = 0
	display:SetAlpha(0)
	display:Show()
	display:SetScript("OnUpdate", Animate)
end

--- Põe um ícone na fila.
function M.Show(icon, name)
	Create()
	queue[#queue + 1] = { icon = icon, name = name }
	M.Next()
end

--- O cooldown de uma habilidade acompanhada terminou.
local function Ready(spellID)
	if not watched[spellID] then return end
	watched[spellID] = nil
	local info = C_Spell.GetSpellInfo(spellID)
	if info and not Ignored(spellID, info.name) then M.Show(info.iconID, info.name) end
end

--- Entrega a duração ao cronômetro invisível da habilidade.
local function Watch(spellID)
	local duration = C_Spell.GetSpellCooldownDuration(spellID, true) -- sem o GCD
	if not duration then return end
	local timer = timers[spellID]
	if not timer then
		timer = CreateFrame("Cooldown", nil, UIParent, "CooldownFrameTemplate")
		timer:SetSize(1, 1)
		timer:SetPoint("TOPLEFT")
		timer:SetAlpha(0) -- precisa estar visível para o OnCooldownDone disparar
		timer:SetHideCountdownNumbers(true)
		timer:SetScript("OnCooldownDone", function() Ready(spellID) end)
		timers[spellID] = timer
	end
	watched[spellID] = true
	timer:SetCooldownFromDurationObject(duration)
end

--- Depois de um cast: passa a acompanhar se a habilidade entrou em cooldown de verdade.
local function Check(spellID)
	local info = C_Spell.GetSpellCooldown(spellID)
	if info and info.isActive and not info.isOnGCD then Watch(spellID) end
end

--- Reduções e resets de cooldown: atualiza o cronômetro ou avisa na hora.
local function Refresh()
	for spellID in pairs(watched) do
		local info = C_Spell.GetSpellCooldown(spellID)
		if info and not info.isActive then
			timers[spellID]:Clear()
			Ready(spellID)
		elseif info and not info.isOnGCD then
			Watch(spellID)
		end
	end
end

--- Mostra um ícone de exemplo.
function M.Test()
	M.Show(136243, ns.T("Habilidade de teste"))
end

--- Passa a ouvir os casts seus e do pet.
function M.Init()
	if not ns.Enabled("pulse") then return end
	Create()
	local events = CreateFrame("Frame")
	events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "pet")
	events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
	events:SetScript("OnEvent", function(_, event, _, _, spellID)
		if event == "SPELL_UPDATE_COOLDOWN" then
			Refresh()
		elseif spellID and not issecretvalue(spellID) then
			C_Timer.After(0.1, function() Check(spellID) end)
		end
	end)
end
