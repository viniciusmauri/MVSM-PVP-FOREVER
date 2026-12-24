-- Texto de combate (ideia do FontMagic): fonte dos números, tamanho, movimento e o que aparece.
local _, ns = ...

local M = {}
ns.modules.combattext = M

-- variável do jogo, nome na janela
M.TOGGLES = {
	{ "enableFloatingCombatText", "Texto de combate em você" }, { "floatingCombatTextCombatDamage", "Dano nos inimigos" },
	{ "floatingCombatTextCombatHealing", "Curas nos aliados" }, { "floatingCombatTextCombatLogPeriodicSpells", "Dano ao longo do tempo" },
	{ "floatingCombatTextPetMeleeDamage", "Dano do ajudante" }, { "floatingCombatTextPetSpellDamage", "Magias do ajudante" },
	{ "floatingCombatTextDodgeParryMiss", "Esquiva, aparo e erro" }, { "floatingCombatTextDamageReduction", "Dano reduzido" },
	{ "floatingCombatTextCombatState", "Entrada e saída de combate" }, { "floatingCombatTextLowManaHealth", "Pouca vida ou mana" },
	{ "floatingCombatTextAuras", "Auras" }, { "floatingCombatTextReactives", "Habilidades reativas" },
	{ "floatingCombatTextFriendlyHealers", "Nome de quem curou você" }, { "floatingCombatTextEnergyGains", "Ganho de recurso" },
	{ "floatingCombatTextComboPoints", "Pontos de combo" }, { "floatingCombatTextHonorGains", "Honor ganho" },
	{ "floatingCombatTextRepChanges", "Reputação" }, { "floatingCombatTextSpellMechanics", "Efeitos no alvo" },
}
M.NUMBERS = {
	{ "WorldTextScale", "Tamanho dos números", { "0.5", "0.75", "1", "1.25", "1.5", "2", "2.5" } },
	{ "floatingCombatTextGravity", "Queda dos números", { "0", "0.25", "0.5", "1", "2" } },
	{ "floatingCombatTextRampDuration", "Tempo do movimento", { "0.25", "0.5", "1", "2", "3" } },
}

--- Nome que esta versão do jogo usa para a variável; nil se ela não existir.
function M.CVar(name)
	for _, candidate in ipairs({ name .. "_v2", name .. "_V2", name }) do
		if C_CVar.GetCVar(candidate) ~= nil then return candidate end
	end
end

function M.Get(name)
	local cvar = M.CVar(name)
	return cvar and C_CVar.GetCVar(cvar)
end

function M.Set(name, value)
	local cvar = M.CVar(name)
	if cvar then C_CVar.SetCVar(cvar, value) end
end

--- Troca a fonte dos números. O jogo só relê a dos inimigos ao voltar da seleção de personagem.
function M.Apply()
	local path = ns.db.ctFont
	if not M.running or path == 0 then return end
	DAMAGE_TEXT_FONT, COMBAT_TEXT_FONT = path, path
	if CombatTextFont and CombatTextFont.GetFont then
		local _, size, flags = CombatTextFont:GetFont()
		CombatTextFont:SetFont(path, size or 25, flags or "")
	end
end

-- o jogo lê a fonte dos números logo que carrega os addons, antes do login
local early = CreateFrame("Frame")
early:RegisterEvent("ADDON_LOADED")
early:SetScript("OnEvent", function(_, _, name)
	if name == "MVSM-PVP-FOREVER" and ns.db and ns.Enabled("combattext") then
		M.running = true
		M.Apply()
	end
end)

function M.Init()
	if not ns.Enabled("combattext") then return end
	M.running = true
	M.Apply()
end
