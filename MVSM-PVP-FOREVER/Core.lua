local _, ns = ...

ns.modules = {}

local DEFAULTS = { tab = true, 
	lifeColor = "game", healthColor = { 0.2, 0.7, 0.2 },
	plates = true, plateText = "percent",
	plateFontSize = 10, plateTargetMark = true, plateFocusMark = true, cvarBackup = {},
	way = true, wayArrow = true, wayCoords = false, waypoints = {},
	pulse = true, pulseSize = 64, pulseTime = 8, pulseOpacity = 100, pulseX = 0, pulseY = 60, pulseName = true, pulseIgnore = "",
	chat = true, chats = {}, friends = true, collapsed = {}, friendsOnline = false, friendsSort = "name",
	gameframes = true, gfPortrait = "game", gfCastTimer = false,
	gfScalePlayer = 100, gfScaleTarget = 100, gfScaleFocus = 100, gfHidePvp = false, gfHideLevel = false, gfHideName = false,
	gfHideLeader = false, gfHideGroup = false, gfHideRole = false, gfHideGlow = false, gfHideHits = false, gfHideReputation = false,
	infobar = true, infoBottom = false, infoCenter = false, infoHidden = {},
	bugs = true, bugLog = {}, bugSound = true, bugChat = true, bugPopup = false, bugSession = 0,
	style = true, styleFont = 0, styleTexture = 0, styleDark = 0, styleAccent = "class", styleColor = { 0.1, 0.8, 0.6 },
	combattext = true, ctFont = 0, addonlist = true, addonHideDeps = false,
	modern = true, modernWindows = true, modernMicro = true, modernAlpha = 94,
	wardrobe = true, wardrobeFilters = {}, wardrobeKind = "all", wardrobeOwned = "all", wardrobeList = {}, wardrobeSort = "new",
	character = true, statPanel = false, statHidden = {}, statDecimals = 2, statRating = true, statRelevant = true,
	statClassColor = true, itemGlow = true, slotLevel = true, slotDurability = true, slotBar = true, slotRepair = false,
	debuffs = true, debuffSelf = true, debuffParty = false, debuffSize = 64, debuffY = 60,
	debuffX = 0,
	bags = true, bagTooltip = true, bagWindow = true, inventory = {}, warband = {},
	bars = true, barAlpha = 1, barModes = {}, barCombat = true, hideHotkeys = false, hideNames = false,
	minimap = true, minimapAngle = 200, bag = true, bagRow = 6, tabAlways = false, scale = 1 }
-- Idioma do primeiro uso segue o do cliente.
DEFAULTS.lang = GetLocale() == "ptBR" and "pt" or "en"
DEFAULTS.voiceLang = DEFAULTS.lang
-- Original que faz a mesma coisa: com ele carregado, o módulo daqui fica desligado.
local ORIGINAL = { tab = "PVPTabTarget", bars = "Bartender4", bag = "MBB", plates = "BetterBlizzPlates", way = "TomTom", pulse = "Doom_CooldownPulse", chat = "WhisperMessenger", friends = "FriendGroups", debuffs = "BigDebuffs", bags = "Bagnon", character = "DejaCharacterStats", gameframes = "BetterBlizzFrames", infobar = "Titan", bugs = "!BugGrabber", style = "EllesmereUI", combattext = "FontMagic", addonlist = "BetterBlizzAddons", wardrobe = "BetterWardrobe", modern = "W2UI" }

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
	elseif DEFAULTS[cmd] == true then
		ns.db[cmd] = not ns.db[cmd]
		ns.Print(cmd .. (ns.db[cmd] and ns.T(" ligado") or ns.T(" desligado")) .. ns.T(". Use /reload para aplicar."))
	else
		ns.Print(ns.T("/mvsm (janela), /mvsm install, /mvsm unlock, /mvsm bags, /mvsm bugs, /mvsm way x y nome, /mvsm bars|plates|tab|way|pulse|chat|friends|debuffs|bags|character|gameframes|infobar"))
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
		for name, module in pairs(ns.modules) do
			if module.Init and name ~= "bagwindow" then xpcall(module.Init, geterrorhandler()) end
		end
		xpcall(ns.modules.bagwindow.Init, geterrorhandler()) -- depois do inventário
		for name, original in pairs(ORIGINAL) do
			if ns.db[name] and C_AddOns.IsAddOnLoaded(original) then
				ns.Print(ns.T("%s desligado porque %s está ativo."):format(name, original))
			end
		end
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
