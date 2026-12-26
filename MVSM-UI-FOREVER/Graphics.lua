-- Perfis gráficos por local: um clique ou a entrada em BG, dungeon, raide... troca as opções pesadas da tela
-- Graphics e devolve as suas depois. Mexe nas duas tabelas do jogo (a normal e a "Raid and Battleground"),
-- então vale qualquer que seja a que o lugar usa. Não toca no que serve para enxergar a luta: efeitos no chão,
-- densidade de magias e partículas, contorno, texturas e resolução.
local _, ns = ...

local M = {}
ns.modules.graphics = M

-- opção do jogo, nome dela na tela Graphics (texto do próprio jogo) e o nível em cada perfil
M.OPTIONS = {
	{ "ShadowQuality", "SHADOW_QUALITY", light = 0, balanced = 1, pretty = 3 },
	{ "LiquidDetail", "LIQUID_DETAIL", light = 0, balanced = 1, pretty = 2 },
	{ "SSAO", "SSAO_LABEL", light = 0, balanced = 1, pretty = 3 },
	{ "DepthEffects", "DEPTH_EFFECTS", light = 0, balanced = 1, pretty = 2 },
	{ "ComputeEffects", "COMPUTE_EFFECTS", light = 0, balanced = 1, pretty = 3 },
	{ "ViewDistance", "FARCLIP", light = 2, balanced = 4, pretty = 7 },
	{ "EnvironmentDetail", "ENVIRONMENT_DETAIL", light = 2, balanced = 4, pretty = 7 },
	{ "GroundClutter", "GROUND_CLUTTER", light = 0, balanced = 3, pretty = 7 },
}
M.PROFILES = { { "light", "Leve" }, { "balanced", "Equilibrado" }, { "pretty", "Bonito" } }
M.PLACES = { { "pvp", "Campo de batalha" }, { "party", "Dungeon" }, { "raid", "Raide" }, { "world", "Mundo" } }
local TABLES = { "graphics", "raidGraphics" }
-- valores finos que o jogo recalcula a partir das opções acima; quem os ajustou à mão os recebe de volta
local FINE = { "shadowMode", "shadowTextureSize", "shadowSoft", "shadowNumCascades", "shadowBlendCascades", "SSAO", "depthBasedOpacity",
	"farclip", "horizonClip", "horizonStart", "TerrainLodDist", "TerrainLodDiv", "wmoLodDist", "entityLodDist",
	"entityShadowFadeScale", "lodObjectCullSize", "lodObjectFadeScale", "lodObjectMinSize", "groundEffectDensity",
	"groundEffectDist", "groundEffectFade", "waterDetail", "rippleDetail", "reflectionMode", "sunShafts", "refraction",
	"volumeFogLevel" }

local waiting -- o que ficou para depois do combate

--- Percorre as opções das duas tabelas: f(nome do CVar, opção).
local function Each(f)
	for _, prefix in ipairs(TABLES) do
		for _, option in ipairs(M.OPTIONS) do f(prefix .. option[1], option) end
	end
end

--- Percorre os valores finos das duas tabelas.
local function EachFine(f)
	for _, name in ipairs(FINE) do
		f(name)
		f("RAID" .. name)
	end
end

--- Guarda o que é seu: tudo, na primeira troca; depois, só a opção que você mudou à mão com um perfil ligado.
local function Keep()
	local db = ns.db
	local own = db.gfxBackup
	if not own then
		own = { options = {}, fine = {} }
		Each(function(cvar) own.options[cvar] = C_CVar.GetCVar(cvar) end)
		EachFine(function(cvar) own.fine[cvar] = C_CVar.GetCVar(cvar) end)
		db.gfxBackup = own
		return own
	end
	Each(function(cvar)
		local now = C_CVar.GetCVar(cvar)
		if db.gfxApplied and db.gfxApplied[cvar] ~= now then
			own.options[cvar] = now
			own.fine = {} -- os valores finos guardados já não combinam com a opção nova
		end
	end)
	return own
end

local function Set(cvar, value)
	if value ~= nil and C_CVar.GetCVar(cvar) ~= value then C_CVar.SetCVar(cvar, value) end
end

--- Nome do perfil na tela.
function M.Name(profile)
	for _, entry in ipairs(M.PROFILES) do
		if entry[1] == profile then return ns.T(entry[2]) end
	end
	return ns.T("os seus ajustes")
end

--- Aplica um perfil ("light", "balanced", "pretty") ou devolve os seus ajustes ("own"). Em combate, espera acabar.
function M.Apply(profile)
	local db = ns.db
	if InCombatLockdown() then
		waiting = profile
		return ns.Print(ns.T("gráficos: %s, quando o combate acabar."):format(M.Name(profile)))
	end
	waiting = nil
	if profile == "own" then
		if not db.gfxBackup then return end
		local own = Keep()
		local function Fine()
			for cvar, value in pairs(own.fine) do Set(cvar, value) end
		end
		for cvar, value in pairs(own.options) do Set(cvar, value) end
		Fine()
		-- o jogo pode recalcular os valores finos um instante depois
		C_Timer.After(1, function() if not db.gfxActive then Fine() end end)
		db.gfxBackup, db.gfxApplied, db.gfxActive = nil, nil, nil
	else
		Keep()
		db.gfxApplied = {}
		Each(function(cvar, option)
			if C_CVar.GetCVar(cvar) == nil then return end
			Set(cvar, tostring(option[profile]))
			db.gfxApplied[cvar] = C_CVar.GetCVar(cvar) -- o que o jogo aceitou
		end)
		db.gfxActive = profile
	end
	ns.Print(ns.T("gráficos: %s."):format(M.Name(profile)))
end

--- Onde o personagem está.
function M.Place()
	local inside, kind = IsInInstance()
	return inside and kind ~= "none" and kind or "world"
end

--- Troca o perfil quando o lugar muda. Quem escolher outro perfil à mão fica com ele até sair do lugar.
function M.Check()
	local place = M.Place()
	if place == ns.db.gfxPlace then return end
	ns.db.gfxPlace = place
	waiting = nil
	local wanted = ns.db.gfxPlaces[place]
	if wanted and wanted ~= (ns.db.gfxActive or "own") then M.Apply(wanted) end
end

--- Escolha de um lugar; se for o lugar atual, vale já.
function M.SetPlace(place, profile)
	ns.db.gfxPlaces[place] = profile ~= "none" and profile or nil
	if ns.Enabled("graphics") and place == M.Place() then
		ns.db.gfxPlace = nil
		M.Check()
	end
end

--- Preenche os lugares: leve em BG e dungeon, os seus ajustes no resto.
function M.Suggest()
	local light = { pvp = true, party = true }
	for _, place in ipairs(M.PLACES) do
		M.SetPlace(place[1], light[place[1]] and "light" or "own")
	end
end

--- Tabela em texto: opção, nível nas duas tabelas do jogo e nível em cada perfil (contando de 1, como nos controles do jogo).
function M.Describe()
	local lines = {}
	for i, option in ipairs(M.OPTIONS) do
		local function Now(prefix)
			local value = tonumber(C_CVar.GetCVar(prefix .. option[1]))
			return value and value + 1 or "?"
		end
		lines[i] = ns.T("%s: agora %s, em raide e BG %s. Leve %d, Equilibrado %d, Bonito %d"):format(_G[option[2]] or option[1],
			Now("graphics"), Now("raidGraphics"), option.light + 1, option.balanced + 1, option.pretty + 1)
	end
	return table.concat(lines, "\n")
end

function M.Init()
	if not ns.Enabled("graphics") then
		if ns.db.gfxActive then M.Apply("own") end -- desligado com um perfil em uso: devolve o que era seu
		return
	end
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_ENTERING_WORLD" then
			M.Check()
		elseif waiting then
			M.Apply(waiting)
		end
	end)
end
