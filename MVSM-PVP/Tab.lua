-- Tab mira só jogadores em arena, BG e combate PvP aberto; fora disso, qualquer inimigo.
-- Usa override binding: não grava nada nos seus keybinds e some se o addon for desligado.
local _, ns = ...

local M = {}
ns.modules.tab = M

local owner

--- Aplica o alvo certo na tecla de próximo inimigo (e na de anterior).
local function Apply()
	if InCombatLockdown() then return end -- PLAYER_REGEN_ENABLED refaz
	local _, instanceType = IsInInstance()
	local suffix = (ns.db.tabAlways or instanceType == "arena" or instanceType == "pvp" or C_PvP.GetZonePVPInfo() == "combat")
		and "PLAYER" or ""
	ClearOverrideBindings(owner)
	for _, binding in ipairs({ { "TARGETNEARESTENEMY", "TAB" }, { "TARGETPREVIOUSENEMY", "SHIFT-TAB" } }) do
		local action, default = binding[1], binding[2]
		local key = GetBindingKey(action) or GetBindingKey(action .. "PLAYER") or default
		SetOverrideBinding(owner, false, key, action .. suffix)
	end
end

--- Reaplica depois de mudar uma opção (só se o módulo estiver rodando).
function M.Refresh()
	if owner then Apply() end
end

--- Diz no chat o que a tecla de próximo inimigo mira agora (trocar de alvo é ação protegida do jogo).
function M.Test()
	local key = GetBindingKey("TARGETNEARESTENEMY") or GetBindingKey("TARGETNEARESTENEMYPLAYER") or "TAB"
	local players = (GetBindingAction(key, true) or ""):find("PLAYER$")
	ns.Print((players and ns.T("%s mira agora só jogadores inimigos.") or ns.T("%s mira agora qualquer inimigo.")):format(key))
end

--- Liga os eventos de troca de zona.
function M.Init()
	if not ns.Enabled("tab") then return end
	owner = CreateFrame("Frame")
	owner:RegisterEvent("PLAYER_ENTERING_WORLD")
	owner:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	owner:RegisterEvent("PLAYER_REGEN_ENABLED")
	owner:SetScript("OnEvent", Apply)
	Apply()
end
