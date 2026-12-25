-- Texturas de barra e fontes: as do jogo, as próprias do MVSM UI e as que outros addons registram na
-- LibSharedMedia (a mesma biblioteca usada por BetterBlizzFrames e EllesmereUI).
local _, ns = ...

local M = {}
ns.modules.media = M

local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
local ROOT = "Interface\\AddOns\\MVSM-UI-FOREVER\\"

M.MINE = {
	{ "MVSM Degradê", "degrade" }, { "MVSM Brilho", "brilho" }, { "MVSM Vidro", "vidro" }, { "MVSM Listras", "listras" },
	{ "MVSM Escovado", "escovado" }, { "MVSM Suave", "suave" }, { "MVSM Relevo", "relevo" }, { "MVSM Pontos", "pontos" },
	{ "MVSM Retícula", "reticula" },
	{ "MVSM Gibi", "gibi" }, { "MVSM Gibi liso", "gibi-liso" }, { "MVSM Gibi brilho", "gibi-brilho" }, { "MVSM Gibi textura", "gibi-textura" },
}

local mine = {}
for _, entry in ipairs(M.MINE) do
	mine[entry[1]] = ROOT .. "Textures\\" .. entry[2] .. ".tga"
	if LSM then LSM:Register("statusbar", entry[1], mine[entry[1]]) end
end
-- fontes livres (SIL OFL) que vêm no addon; licenças em Fonts\LICENCAS.txt
M.MY_FONTS = {
	{ "MVSM Oswald", "Oswald-Bold.ttf" },
	{ "MVSM Roboto", "Roboto-Bold.ttf" },
	{ "MVSM Roboto Mono", "RobotoMono-Bold.ttf" },
	{ "MVSM PT Sans Narrow", "PTSansNarrow-Bold.ttf" },
	{ "MVSM Yanone", "YanoneKaffeesatz-Medium.ttf" },
	{ "MVSM Noto Condensed", "NotoSans_Condensed-Bold.ttf" },
	{ "MVSM Andika", "Andika-Bold.ttf" },
	{ "MVSM Comfortaa", "Comfortaa-Bold.ttf" },
	{ "MVSM Orbitron", "Orbitron.ttf" },
	{ "MVSM Audiowide", "Audiowide.ttf" },
	{ "MVSM Caesar", "Caesar.ttf" },
	{ "MVSM Barriecito", "Barriecito.ttf" },
	{ "MVSM Comic Neue", "ComicNeue-Bold.ttf" },
	{ "MVSM Bangers", "Bangers-Regular.ttf" },
}
if LSM then
	for _, entry in ipairs(M.MY_FONTS) do LSM:Register("font", entry[1], ROOT .. "Fonts\\" .. entry[2]) end
end
-- fontes do próprio jogador: Fonts\custom1.ttf a custom3.ttf. O jogo dá erro, em vez de devolver
-- falso, quando o arquivo não existe: por isso o pcall
if LSM and CreateFont then
	local probe = CreateFont("MVSMPVPFontProbe")
	for i = 1, 3 do
		local path = ROOT .. "Fonts\\custom" .. i .. ".ttf"
		local ok, found = pcall(probe.SetFont, probe, path, 12, "")
		if ok and found then LSM:Register("font", "MVSM Custom " .. i, path) end
	end
end

--- Texturas do próprio jogo.
M.TEXTURES = {
	{ "Lisa", "Interface\\Buttons\\WHITE8X8" },
	{ "Blizzard", "Interface\\TargetingFrame\\UI-StatusBar" },
	{ "Raide", "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
	{ "Clássica", "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" },
}

--- Caminho da textura escolhida. 0 é "do jogo"; número é uma das fixas; texto é o nome na biblioteca.
function M.Path(key)
	if not key or key == 0 then return nil end
	local built = M.TEXTURES
	if type(key) == "number" then return (built[key] or built[1])[2] end
	return (LSM and LSM:Fetch("statusbar", key, true)) or mine[key] or built[1][2] -- o addon dono pode ter saído
end

--- Junta à lista os nomes da biblioteca que ainda não estão nela.
local function Add(list, kind, seen, value)
	for _, name in ipairs(LSM and LSM:List(kind) or {}) do
		local path = LSM:Fetch(kind, name)
		if path and not seen[tostring(path):lower()] then
			seen[tostring(path):lower()] = true
			list[#list + 1] = { value(name, path), name }
		end
	end
end

--- Opções de textura para dropdown; extra é o texto da opção "do jogo".
function M.Textures(extra)
	local list, seen = {}, {}
	if extra then list[1] = { 0, extra } end
	for i, entry in ipairs(M.TEXTURES) do
		list[#list + 1] = { i, ns.T(entry[1]) }
		seen[entry[2]:lower()] = true
	end
	Add(list, "statusbar", seen, function(name) return name end)
	if not LSM then
		for _, entry in ipairs(M.MINE) do list[#list + 1] = { entry[1], entry[1] } end
	end
	return list
end

--- Opções de fonte para dropdown; o valor é o caminho do arquivo (0 é a do jogo).
function M.Fonts()
	local list, seen = {}, {}
	for i, font in ipairs(ns.modules.style.FONTS) do
		list[i] = { font[1], ns.T(font[2]) }
		seen[tostring(font[1]):lower()] = true
	end
	Add(list, "font", seen, function(_, path) return path end)
	return list
end
