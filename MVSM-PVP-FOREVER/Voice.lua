-- Sounds\\ tem os áudios em inglês (gerar-sons.ps1) e Sounds\\pt\\ os em português (gerar-sons-pt.py).
-- Avisos por voz quando um inimigo da arena ganha um buff importante.
-- No 12.x o addon não lê qual aura apareceu: ele registra o som por spell id e o jogo toca.
local _, ns = ...

-- spell id -> nome falado. O arquivo é Sounds/<nome só com letras>.mp3 (gerar-sons.ps1 lê esta tabela).
local OFFENSIVE = {
	[1719] = "Recklessness",
	[107574] = "Avatar",
	[31884] = "Avenging Wrath",
	[51271] = "Pillar of Frost",
	[42650] = "Army of the Dead",
	[162264] = "Metamorphosis",
	[106951] = "Berserk",
	[50334] = "Berserk",
	[194223] = "Celestial Alignment",
	[102560] = "Incarnation",
	[357210] = "Deep Breath",
	[19574] = "Bestial Wrath",
	[288613] = "Trueshot",
	[190319] = "Combustion",
	[12472] = "Icy Veins",
	[10060] = "Power Infusion",
	[114051] = "Ascendance",
	[442726] = "Malevolence",
	[114052] = "Ascendance",
	[1219480] = "Ascendance",
	[454351] = "Avenging Wrath",
	[13750] = "Adrenaline Rush",
	[121471] = "Shadow Blades",
	[185422] = "Shadow Dance",
	[360194] = "Deathmark",
	[365362] = "Arcane Surge",
	[375087] = "Dragonrage",
	[194249] = "Voidform",
	[466772] = "Doom Winds",
	[1249625] = "Zenith",
}
local DEFENSIVE = {
	[45438] = "Ice Block",
	[642] = "Divine Shield",
	[1022] = "Protection",
	[6940] = "Sacrifice",
	[186265] = "Turtle",
	[47585] = "Dispersion",
	[33206] = "Pain Suppression",
	[47788] = "Guardian Spirit",
	[102342] = "Ironbark",
	[61336] = "Survival Instincts",
	[22812] = "Barkskin",
	[48707] = "Anti Magic Shell",
	[48792] = "Icebound Fortitude",
	[49039] = "Lichborne",
	[31224] = "Cloak of Shadows",
	[5277] = "Evasion",
	[118038] = "Die by the Sword",
	[184364] = "Enraged Regeneration",
	[871] = "Shield Wall",
	[104773] = "Unending Resolve",
	[108416] = "Dark Pact",
	[108271] = "Astral Shift",
	[212800] = "Blur",
	[196718] = "Darkness",
	[120954] = "Fortifying Brew",
	[125174] = "Touch of Karma",
}

local M = {}
ns.modules.voice = M

--- Caminho do áudio de um nome.
local function File(name)
	local folder = ns.db.voiceLang == "pt" and "pt\\" or ""
	return "Interface\\AddOns\\MVSM-PVP-FOREVER\\Sounds\\" .. folder .. name:gsub("%A", "") .. ".mp3"
end

local handles = {}
local running = false

--- Registra (de novo) os sons nos três inimigos. Fora da arena, o jogo recusa registro em combate.
local function Register()
	local _, instanceType = IsInInstance()
	if instanceType ~= "arena" and InCombatLockdown() then return end
	for _, handle in ipairs(handles) do C_UnitAuras.RemoveAuraSound(handle) end
	wipe(handles)
	for i = 1, 3 do
		for key, spells in pairs({ voiceOffensive = OFFENSIVE, voiceDefensive = DEFENSIVE }) do
			for spellID, name in pairs(ns.db[key] and spells or {}) do
				handles[#handles + 1] = C_UnitAuras.AddAuraSound(Enum.UnitAuraSoundTrigger.Added, {
					unitToken = "arena" .. i,
					spellID = spellID,
					soundFileName = File(name),
					outputChannel = "Master",
				})
			end
		end
	end
end

--- Registra de novo depois de trocar o idioma da voz (só se o módulo estiver rodando).
function M.Refresh()
	if running then Register() end
end

--- Registra no login e a cada entrada ou preparação de arena.
function M.Init()
	if not ns.Enabled("voice") then return end
	if not (C_UnitAuras and C_UnitAuras.AddAuraSound) then
		ns.Print(ns.T("este cliente não tem AddAuraSound, avisos de voz desligados."))
		return
	end
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("ARENA_PREP_OPPONENT_SPECIALIZATIONS")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:SetScript("OnEvent", function(_, event)
		if event ~= "PLAYER_REGEN_ENABLED" or #handles == 0 then Register() end
	end)
	running = true
	Register()
end

--- Toca um aviso de exemplo para conferir o volume.
function M.Sample(name)
	PlaySoundFile(File(name or "Ice Block"), "Master")
end
