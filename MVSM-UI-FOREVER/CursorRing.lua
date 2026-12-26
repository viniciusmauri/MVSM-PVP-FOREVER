-- Anel em volta do cursor: a volta de dentro mostra o global cooldown e a de fora, a sua conjuração.
-- Quem conta o tempo é o jogo (Cooldown com objeto de duração); o addon só faz o anel seguir o mouse,
-- e só enquanto ele está à mostra.
local _, ns = ...

local M = {}
ns.modules.ring = M

local GCD = 61304 -- magia que o jogo usa para o global cooldown
local TEXTURES = "Interface\\AddOns\\MVSM-UI-FOREVER\\Textures\\"
local root, base, gcd, cast
local sample = 0

--- Lugares em que o anel aparece.
local function Wanted()
	if GetTime() < sample then return true end
	if ns.db.ringWhere == "always" then return true end
	if UnitAffectingCombat("player") then return true end
	local _, instance = IsInInstance()
	return ns.db.ringWhere == "pvp" and instance == "pvp"
end

--- Segue o cursor; some enquanto o mouse gira a câmera, porque aí o cursor não está na tela.
local function Follow()
	local x, y = GetCursorPosition()
	local scale = root:GetEffectiveScale()
	root:SetAlpha(IsMouselooking and IsMouselooking() and 0 or 1)
	root:ClearAllPoints()
	root:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

local function Swipe(size, texture, r, g, b, reverse)
	local ring = CreateFrame("Cooldown", nil, root)
	ring:SetPoint("CENTER")
	ring:SetSize(size, size)
	ring:SetSwipeTexture(TEXTURES .. texture, r, g, b, 1)
	ring:SetDrawEdge(false)
	ring:SetDrawBling(false)
	ring:SetHideCountdownNumbers(true)
	ring:SetReverse(reverse)
	return ring
end

local function Create()
	root = CreateFrame("Frame", nil, UIParent)
	root:SetFrameStrata("TOOLTIP")
	root:SetSize(64, 64)
	root:Hide()
	base = root:CreateTexture(nil, "BACKGROUND")
	base:SetTexture(TEXTURES .. "anel.tga")
	base:SetPoint("CENTER")
	gcd = Swipe(64, "anel.tga", 1, 1, 1, true)
	cast = Swipe(84, "anel-fino.tga", 1, 1, 1, true)
	root:SetScript("OnUpdate", Follow)
end

local function Global()
	if not root:IsShown() or not ns.db.ringGcd then return end
	local duration = C_Spell.GetSpellCooldownDuration(GCD)
	if duration then gcd:SetCooldownFromDurationObject(duration) end
end

--- Conjuração ou canalização de agora; vazio quando não há.
local function Cast()
	if not root:IsShown() then return end
	local duration = ns.db.ringCast and (UnitCastingDuration("player") or UnitChannelDuration("player"))
	if duration then cast:SetCooldownFromDurationObject(duration) else cast:Clear() end
end

--- Tamanho e cores das Opções, e se aparece agora.
function M.Refresh()
	if not root then return end
	local c, size = ns.modules.style.Accent(), ns.db.ringSize
	base:SetSize(size, size)
	base:SetVertexColor(c.r, c.g, c.b, 0.45)
	base:SetShown(ns.db.ringBase)
	gcd:SetSize(size, size)
	gcd:SetSwipeColor(1, 1, 1, 0.95)
	cast:SetSize(size * 1.35, size * 1.35)
	cast:SetSwipeColor(c.r, c.g, c.b, 1)
	if not ns.db.ringGcd then gcd:Clear() end
	root:SetShown(ns.Enabled("ring") and Wanted() or false)
	if root:IsShown() then
		Follow()
		Cast()
	end
end

--- Mostra o anel por alguns segundos, com as duas voltas correndo.
function M.Test()
	if not ns.Enabled("ring") then return end
	if not root then M.Init() end
	sample = GetTime() + 4
	M.Refresh()
	if ns.db.ringGcd then gcd:SetCooldown(GetTime(), 1.5) end
	if ns.db.ringCast then cast:SetCooldown(GetTime(), 3.5) end
	C_Timer.After(4.1, M.Refresh)
end

function M.Init()
	if root or not ns.Enabled("ring") then return end
	Create()
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do events:RegisterEvent(event) end
	for _, event in ipairs({ "START", "STOP", "DELAYED", "CHANNEL_START", "CHANNEL_UPDATE", "CHANNEL_STOP" }) do
		events:RegisterUnitEvent("UNIT_SPELLCAST_" .. event, "player")
	end
	-- o global cooldown começa junto com a magia, conjurada ou instantânea
	events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	events:SetScript("OnEvent", function(_, event)
		if event:find("^PLAYER") then
			-- no aviso de combate, o estado ainda pode ser o antigo
			C_Timer.After(0, M.Refresh)
		else
			Cast()
			if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_SPELLCAST_CHANNEL_START" then Global() end
		end
	end)
	M.Refresh()
end
