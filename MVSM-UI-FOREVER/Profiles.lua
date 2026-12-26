-- Perfis de um clique: ajustes do jogo e do addon para DPS ou healer (PvP) e tanque (PvE), com volta ao que era.
local _, ns = ...

local M = {}
ns.modules.profiles = M

-- ajustes do jogo iguais para os dois perfis: nome, valor e explicação
M.GAME = {
	{ "SpellQueueWindow", function()
		local _, _, _, world = GetNetStats()
		return math.min(400, math.max(100, (world or 0) + 100))
	end, "Fila de magias: sua latência + 100" },
	{ "ActionButtonUseKeyDown", 1, "Magia sai ao apertar a tecla" },
	{ "cameraDistanceMaxZoomFactor", 2.6, "Câmera no mais longe" },
	{ "cameraSmoothStyle", 0, "Câmera não se mexe sozinha" },
	{ "deselectOnClick", 0, "Clicar no chão não perde o alvo" },
	{ "showTargetOfTarget", 1, "Alvo do alvo" },
	{ "lossOfControl", 1, "Aviso de perda de controle" },
	{ "raidOptionDisplayPets", 0, "Sem pets nos frames de raide" },
	{ "autoLootDefault", 1, "Saque automático" },
	{ "instantQuestText", 1, "Texto de quest na hora" },
	{ "scriptErrors", 0, "Sem janela de erro do jogo" },
	{ "nameplateShowEnemies", 1, "Placas inimigas ligadas" },
	{ "nameplateShowEnemyTotems", 1, "Totens inimigos à vista" },
	{ "nameplateShowClassColor", 1, "Cor de classe nos inimigos" },
}
-- ajustes do jogo só do tanque: o que o próprio jogo já tem para masmorra e raide
M.TANK = {
	{ "externalDefensivesEnabled", 1, "Defensivos recebidos dos aliados" },
	{ "cooldownViewerEnabled", 1, "Gerenciador de recargas do jogo" },
}
-- cor e brilho de ameaça nas placas (é um campo de bits, um por efeito)
local THREAT = "nameplateThreatDisplay"
-- ajustes do addon por perfil
M.OWN = {
	dps = { partyPlace = "bottom", plateClassIcon = true, plateTotems = true, plateMinor = 50, platePointer = false, tabAlways = false },
	healer = { partyPlace = "top", plateClassIcon = true, plateTotems = true, plateMinor = 50, platePointer = true, tabAlways = false },
	tank = { partyPlace = "game", plateTotems = false, plateMinor = 100, platePointer = false, tabAlways = false },
}

--- Aplica um perfil e guarda o estado anterior (só o de antes do primeiro).
function M.Apply(name)
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para aplicar o perfil.")) end
	local db = ns.db
	local backup = db.profileBackup or { game = {}, own = {} }
	--- Guarda o valor de antes, só na primeira vez que um perfil mexe nele.
	local function Keep(cvar)
		local old = C_CVar.GetCVar(cvar)
		if old ~= nil and backup.game[cvar] == nil then backup.game[cvar] = old end
		return old ~= nil
	end
	local function Set(list)
		for _, entry in ipairs(list) do
			local cvar, value = entry[1], entry[2]
			if Keep(cvar) then
				if type(value) == "function" then value = value() end
				C_CVar.SetCVar(cvar, tostring(value))
			end
		end
	end
	Set(M.GAME)
	if name == "tank" then
		Set(M.TANK)
		if Keep(THREAT) then
			C_CVar.SetCVarBitfield(THREAT, Enum.NamePlateThreatDisplay.Flash, true)
			C_CVar.SetCVarBitfield(THREAT, Enum.NamePlateThreatDisplay.HealthBarColor, true)
		end
	end
	for key, value in pairs(M.OWN[name]) do
		if backup.own[key] == nil then backup.own[key] = db[key] end
		db[key] = value
	end
	db.profileBackup, db.profile = backup, name
	ns.modules.unlock.AskReload()
end

--- Volta ao que era antes do primeiro perfil.
function M.Restore()
	local backup = ns.db.profileBackup
	if not backup or InCombatLockdown() then return end
	for cvar, value in pairs(backup.game) do C_CVar.SetCVar(cvar, value) end
	for key, value in pairs(backup.own) do ns.db[key] = value end
	ns.db.profileBackup, ns.db.profile = nil, nil
	ns.modules.unlock.AskReload()
end

--- Lista do que o perfil muda no jogo.
function M.Describe()
	local lines = {}
	for i, entry in ipairs(M.GAME) do lines[i] = "- " .. ns.T(entry[3]) end
	local tank = {}
	for i, entry in ipairs(M.TANK) do tank[i] = ns.T(entry[3]) end
	lines[#lines + 1] = "\n" .. ns.T("Só no tanque: %s"):format(table.concat(tank, ", ") .. ", " .. ns.T("ameaça nas placas"))
	return table.concat(lines, "\n")
end
