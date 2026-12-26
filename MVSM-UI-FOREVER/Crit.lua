-- Aviso de crítico no estilo gibi: um estouro na tela e um grito.
-- O combat log é fechado para addons. O jogo ainda diz que o alvo levou um crítico, mas não de quem: em grupo só vale o
-- que chega logo depois de uma conjuração sua; sozinho, vale todo crítico no alvo durante o combate.
local _, ns = ...

local M = {}
ns.modules.crit = M

M.WORDS = { "CRIT!", "WHAM!", "KAPOW!", "SMASH!" }
local AFTER = 1 -- segundos entre a conjuração e o golpe chegar

local cast, shown = -math.huge, -math.huge
local channeling

--- Mostra e toca o aviso.
function M.Show()
	if ns.db.critPop and not ns.modules.themes.Pop(M.WORDS[math.random(#M.WORDS)], 0) then return end
	if ns.db.critSound ~= "none" then ns.modules.kills.Play(ns.db.critSound == "voice" and "critico" or "impacto") end
end

--- O golpe pode ser meu?
local function Mine(now)
	if channeling or now - cast <= AFTER then return true end
	local inside, kind = IsInInstance()
	if IsInGroup() or inside and (kind == "arena" or kind == "pvp") then return false end
	return UnitAffectingCombat("player") and true or false
end

--- Dano em inimigo ou cura em aliado?
local function Right(kind)
	local test = kind == "WOUND" and UnitCanAttack or kind == "HEAL" and ns.db.critHeal and UnitCanAssist
	if not test then return false end
	local can = test("player", "target")
	return not issecretvalue(can) and can and true or false
end

local function Hit(kind, flag)
	if issecretvalue(kind) or issecretvalue(flag) or flag ~= "CRITICAL" then return end
	local now = GetTime()
	if now - shown < ns.db.critGap or ns.modules.kills.Recent() then return end
	if not Mine(now) or not Right(kind) then return end
	shown = now
	M.Show()
end

function M.Init()
	local casts = CreateFrame("Frame")
	for _, event in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP" }) do
		casts:RegisterUnitEvent(event, "player")
	end
	casts:SetScript("OnEvent", function(_, event)
		if event == "UNIT_SPELLCAST_CHANNEL_START" then channeling = true
		elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then channeling = nil end
		cast = GetTime()
	end)
	local hits = CreateFrame("Frame")
	hits:RegisterUnitEvent("UNIT_COMBAT", "target")
	hits:SetScript("OnEvent", function(_, _, _, kind, flag)
		if ns.Enabled("crit") then Hit(kind, flag) end
	end)
end
