local _, ns = ...

ns.modules = {}

local DEFAULTS = { voice = true, voiceOffensive = true, voiceDefensive = true, healer = true, frames = true, tab = true, log = true, chars = {}, seen = {},
	frameWidth = 220, frameHeight = 46, frameGap = 4,
	showIcon = true, showTrinket = true, showCast = true, lifeColor = "game",
	healthColor = { 0.2, 0.7, 0.2 }, castColor = { 1, 0.7, 0 }, backOpacity = 85, fontSize = 12,
	textTopLeft = "name", textBottomLeft = "spec", textRight = "percent", textCenter = "none",
	plates = true, plateText = "percent",
	plateFontSize = 10, plateArenaNumber = true, plateTargetMark = true, plateFocusMark = true, cvarBackup = {},
	way = true, wayArrow = true, wayCoords = false, waypoints = {},
	pulse = true, pulseSize = 64, pulseTime = 8, pulseOpacity = 100, pulseX = 0, pulseY = 60, pulseName = true, pulseIgnore = "",
	chat = true, chats = {}, friends = true, collapsed = {}, friendsOnline = false, friendsSort = "name",
	gameframes = true, gfPortrait = "game", gfCastTimer = false,
	gfScalePlayer = 100, gfScaleTarget = 100, gfScaleFocus = 100, gfHidePvp = false, gfHideLevel = false, gfHideName = false,
	gfHideLeader = false, gfHideGroup = false, gfHideRole = false, gfHideGlow = false, gfHideHits = false, gfHideReputation = false,
	infobar = true, infoBottom = false, infoCenter = false, infoHidden = {},
	bugs = true, bugLog = {}, bugSound = true, bugChat = true, bugPopup = false, bugSession = 0,
	style = true, styleFont = 0, styleTexture = 0, styleDark = 0, styleAccent = "class", styleColor = { 0.1, 0.8, 0.6 },
	combattext = true, ctFont = 0, addonlist = true, addonHideDeps = false, dr = true, drPlates = true, drTarget = false, drFocus = false, drSelf = false, drTrinket = true, drSize = 26, drGap = 4,
	drAnchor = "top", drVertical = false, drTimer = true, drStage = true, drTargetX = -240, drTargetY = -60, drFocusX = -240,
	drFocusY = 0, drSelfX = 0, drSelfY = -150,
	modern = true, modernWindows = true, modernMicro = true, modernAlpha = 94,
	wardrobe = true, wardrobeFilters = {}, wardrobeKind = "all", wardrobeOwned = "all", wardrobeList = {}, wardrobeSort = "new",
	character = true, statPanel = false, statHidden = {}, statDecimals = 2, statRating = true, statRelevant = true,
	statClassColor = true, itemGlow = true, slotLevel = true, slotDurability = true, slotBar = true, slotRepair = false,
	debuffs = true, debuffSelf = true, debuffParty = false, debuffArena = true, debuffDefensive = true, debuffSize = 64, debuffY = 60,
	healerX = 0, debuffX = 0,
	bags = true, bagTooltip = true, bagWindow = true, inventory = {}, warband = {},
	bars = true, barAlpha = 1, barModes = {}, barCombat = true, hideHotkeys = false, hideNames = false,
	minimap = true, minimapAngle = 200, bag = true, bagRow = 6, tabAlways = false, scale = 1,
	healerText = "", healerSize = 24, healerY = 140, healerColor = 1 }
-- Idioma do primeiro uso segue o do cliente.
DEFAULTS.lang = GetLocale() == "ptBR" and "pt" or "en"
DEFAULTS.voiceLang = DEFAULTS.lang
-- WoW Forever (1.60.x) não tem arena: os módulos só de arena começam desligados lá.
ns.forever = (select(4, GetBuildInfo()) or 0) < 20000
if ns.forever then
	for _, name in ipairs({ "voice", "healer", "frames", "log", "dr" }) do DEFAULTS[name] = false end
end
-- Original que faz a mesma coisa: com ele carregado, o módulo daqui fica desligado.
local ORIGINAL = { healer = "MiniHealerRange", frames = "sArena_Reloaded", tab = "PVPTabTarget", bars = "Bartender4", bag = "MBB", plates = "BetterBlizzPlates", way = "TomTom", pulse = "Doom_CooldownPulse", chat = "WhisperMessenger", friends = "FriendGroups", debuffs = "BigDebuffs", bags = "Bagnon", character = "DejaCharacterStats", gameframes = "BetterBlizzFrames", infobar = "Titan", bugs = "!BugGrabber", style = "EllesmereUI", combattext = "FontMagic", addonlist = "BetterBlizzAddons", wardrobe = "BetterWardrobe", modern = "W2UI", dr = "ArenaDRNameplates" }

--- Escreve uma linha no chat com o prefixo do addon.
function ns.Print(msg)
	local style = ns.db and ns.modules and ns.modules.style
	local c = style and style.Accent() or { r = 0.9, g = 0.23, b = 0.23 }
	print(("|cff%02x%02x%02xMVSM-PVP-FOREVER|r: %s"):format(c.r * 255, c.g * 255, c.b * 255, msg))
end

--- Nome do addon original que está segurando o módulo, se houver.
function ns.Blocked(name)
	local original = ORIGINAL[name]
	return original and C_AddOns.IsAddOnLoaded(original) and original or nil
end

--- Diz se o módulo deve rodar: ligado pelo usuário e sem o addon original carregado.
function ns.Enabled(name)
	local original = ORIGINAL[name]
	return ns.db[name] and not (original and C_AddOns.IsAddOnLoaded(original))
end

--- Liga o combat log dentro da arena e desliga ao sair (só o que o próprio addon ligou).
local startedLog
local function UpdateCombatLog()
	local _, instanceType = IsInInstance()
	if instanceType == "arena" and ns.db.log then
		C_CVar.SetCVar("advancedCombatLogging", "1")
		if not LoggingCombat() then
			LoggingCombat(true)
			startedLog = true
			ns.Print(ns.T("combat log ligado."))
		end
	elseif startedLog then
		LoggingCombat(false)
		startedLog = false
	end
end

--- Diz no chat se o combat log está gravando.
function ns.LogStatus()
	ns.Print(ns.T(LoggingCombat() and "Combat log: gravando agora." or "Combat log: parado agora (liga ao entrar na arena)."))
	ns.Print(ns.T(C_CVar.GetCVar("advancedCombatLogging") == "1" and "Log avançado: ligado." or "Log avançado: desligado."))
end

--- Trata o comando /mvsm.
local function Command(input)
	local cmd = strtrim(input or ""):lower()
	local way = strtrim(input or ""):match("^[Ww][Aa][Yy]%s+(.*)$") -- guarda maiúsculas do nome
	if way then
		ns.modules.way.Command(way)
	elseif cmd == "" then
		ns.modules.install.Main()
	elseif cmd == "unlock" or cmd == "edit" then
		ns.modules.unlock.Open()
	elseif cmd == "bags" or cmd == "bolsas" then
		ns.modules.bagwindow.Toggle()
	elseif cmd == "install" then
		ns.modules.install.Open()
	elseif cmd == "bugs" then
		ns.modules.bugs.Toggle()
	elseif cmd == "test" then
		ns.modules.frames.Test()
	elseif cmd == "lock" then
		ns.modules.frames.Lock()
	elseif cmd == "inspect" then
		ns.modules.stats.Inspect()
	elseif cmd == "som" then
		ns.modules.voice.Sample()
	elseif DEFAULTS[cmd] == true then
		ns.db[cmd] = not ns.db[cmd]
		ns.Print(cmd .. (ns.db[cmd] and ns.T(" ligado") or ns.T(" desligado")) .. ns.T(". Use /reload para aplicar."))
	else
		ns.Print(ns.T("/mvsm (janela), /mvsm install, /mvsm unlock, /mvsm test, /mvsm lock, /mvsm inspect, /mvsm som, /mvsm way x y nome, /mvsm voice|healer|frames|bars|plates|tab|way|pulse|chat|friends|debuffs|bags|character|gameframes|infobar|log"))
	end
end

--- Até a 0.32 cada aba tinha a sua textura, cor e moldura. Passa a escolha antiga para a única.
function ns.Migrate(db)
	local function Set(value) return value and value ~= 0 and value or nil end
	if not Set(db.styleTexture) then
		db.styleTexture = Set(db.gfTexture) or Set(db.plateTexture) or (db.barTexture ~= 1 and Set(db.barTexture)) or db.styleTexture
	end
	if not Set(db.styleDark) then db.styleDark = Set(db.gfDark) or db.styleDark end
	if db.lifeColor == nil then
		if db.plateColorMode == "custom" or db.plateCustomColor then
			db.lifeColor, db.healthColor = "custom", db.plateColor or db.healthColor
		elseif db.plateColorMode == "class" or db.gfColor == "class" then
			db.lifeColor = "class"
		elseif db.classColor == false then
			db.lifeColor = "custom"
		end
	end
	if db.friendsSkin == false then db.friends = false end
	for _, old in ipairs({ "barTexture", "plateTexture", "gfTexture", "gfDark", "gfColor", "classColor",
		"plateColorMode", "plateColor", "plateCustomColor", "friendsSkin" }) do
		db[old] = nil
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == "MVSM-PVP-FOREVER" then
			MVSMPVPDB = MVSMPVPDB or {}
			ns.Migrate(MVSMPVPDB)
			for key, value in pairs(DEFAULTS) do
				if MVSMPVPDB[key] == nil then MVSMPVPDB[key] = value end
			end
			ns.db = MVSMPVPDB
		end
	elseif event == "PLAYER_LOGIN" then
		SLASH_MVSMPVP1 = "/mvsm"
		SlashCmdList.MVSMPVP = Command
		-- um módulo que falhar não impede os outros de iniciar
		xpcall(ns.modules.frames.Init, geterrorhandler()) -- antes: os debuffs se ancoram neles
		for name, module in pairs(ns.modules) do
			if module.Init and name ~= "frames" and name ~= "bagwindow" then xpcall(module.Init, geterrorhandler()) end
		end
		xpcall(ns.modules.bagwindow.Init, geterrorhandler()) -- depois do inventário
		for name, original in pairs(ORIGINAL) do
			if ns.db[name] and C_AddOns.IsAddOnLoaded(original) then
				ns.Print(ns.T("%s desligado porque %s está ativo."):format(name, original))
			end
		end
	else
		UpdateCombatLog()
	end
end)

local glows = setmetatable({}, { __mode = "k" })

--- Brilho na cor da raridade em volta de um botão de item (de incomum para cima).
function ns.Glow(button, quality)
	local glow = glows[button]
	if not (ns.db.itemGlow and quality and quality >= 2) then
		if glow then glow:Hide() end
		return
	end
	if not glow then
		glow = button:CreateTexture(nil, "OVERLAY")
		glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		glow:SetBlendMode("ADD")
		glow:SetPoint("CENTER")
		glows[button] = glow
	end
	local size = button:GetWidth() * 1.8 -- a arte do jogo tem uma margem transparente
	glow:SetSize(size, size)
	local r, g, b = C_Item.GetItemQualityColor(quality)
	glow:SetVertexColor(r, g, b, 0.9)
	glow:Show()
end
