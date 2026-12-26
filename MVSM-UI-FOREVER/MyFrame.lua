-- Frames com barras próprias: o seu, o do alvo e o do foco, no tamanho e no estilo que você quiser.
-- As barras do jogo são protegidas e não podem mudar de tamanho; elas só ficam transparentes, e o clique continua
-- no frame do jogo. A escala do frame inteiro fica na GameFrames.lua, e o lugar é o do Editar UI.
local _, ns = ...

local M = {}
ns.modules.myframe = M

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BOTTOM, GAP = -72, 1 -- a base das barras não sai do lugar: combo points, auras e barra de cast ficam logo abaixo
local WIDE = 232 -- largura dos frames do jogo
M.LIMITS = { Width = { 80, 400 }, Health = { 12, 80 }, Power = { 0, 40 }, Font = { 8, 24 } }

-- grossura do filete, cor dele ("accent" = a de destaque) e transparência do fundo
M.STYLES = {
	modern = { 1, { 0.32, 0.32, 0.36 }, 0.9 },
	thick = { 3, { 0, 0, 0 }, 0.9 },
	accent = { 2, "accent", 0.9 },
	clean = { 0, { 0, 0, 0 }, 0.45 },
}

-- unidade -> opção que liga e começo do nome das outras opções. O do alvo e o do foco são o seu, espelhado
M.UNITS = {
	player = { key = "myframe", prefix = "mf" },
	target = { key = "mtOn", prefix = "mt", mirror = true },
	focus = { key = "moOn", prefix = "mo", mirror = true },
}
M.ORDER = { "player", "target", "focus" }
local FIELDS = { "Width", "Health", "Power", "Font", "Style", "Color", "Tint", "Text", "Portrait", "Name", "PowerText" }

local combat, editor = false, nil

for unit, f in pairs(M.UNITS) do
	f.unit = unit
	f.keys = {}
	for _, field in ipairs(FIELDS) do f.keys[field] = f.prefix .. field end
end

local function Get(f, field)
	return ns.db[f.keys[field]]
end

local function On(f)
	return M.ready and f.frame and ns.Enabled(f.key) and true or false
end

--- Quem o frame mostra: no veículo, o jogo troca você por ele.
local function Unit(f)
	return f.unit == "player" and UnitHasVehicleUI("player") and "vehicle" or f.unit
end

local function Parts(f)
	for _, set in ipairs(ns.modules.gameframes.Frames()) do
		if set.unit == f.unit then return set end
	end
end

local covered = {}
local guarded = {}

--- O jogo volta a mostrar algumas peças a cada quadro ou troca de alvo; enquanto cobertas, elas ficam apagadas.
local function Guard(region)
	if not region or guarded[region] then return end
	guarded[region] = true
	local busy
	hooksecurefunc(region, "SetAlpha", function(self)
		if busy or not covered[self] then return end
		busy = true
		self:SetAlpha(0)
		busy = nil
	end)
end

--- Apaga ou devolve uma peça. O que os Retratos escondem (key) continua escondido.
local function Piece(region, hide, key)
	if not region then return end
	if hide then
		covered[region] = true
		region:SetAlpha(0)
	elseif covered[region] then
		covered[region] = nil
		region:SetAlpha(key and ns.Enabled("gameframes") and ns.db[key] and 0 or 1)
	end
end

--- Apaga (ou devolve) as peças do jogo que as barras substituem.
local function Cover(f, on)
	local set = Parts(f)
	if not set then return end
	local frame, hide = f.frame, set.hide
	local main, context
	if f.unit == "player" then
		main, context = frame.PlayerFrameContent.PlayerFrameContentMain, frame.PlayerFrameContent.PlayerFrameContentContextual
	else
		main, context = frame.TargetFrameContent.TargetFrameContentMain, frame.TargetFrameContent.TargetFrameContentContextual
	end
	Piece(set.health and set.health:GetParent(), on)
	Piece(set.mana, on)
	for _, texture in pairs(set.textures) do Piece(texture, on, "gfNoPortrait") end
	for _, key in ipairs({ "gfHideName", "gfHideGlow", "gfHideReputation", "gfHideRole" }) do
		for _, region in pairs(hide[key]) do Piece(region, on, key) end
	end
	-- o que fica em volta do retrato some junto com ele
	local bare = on and not Get(f, "Portrait")
	local circle = main.LevelBackgroundCircle
	local beside = circle and circle:IsShown() -- no Forever o nível fica num círculo no retrato; no Retail, na linha do nome
	Piece(set.portrait, bare, "gfNoPortrait")
	Piece(circle, bare)
	for _, region in pairs(hide.gfHideLevel) do Piece(region, bare or on and not beside, "gfHideLevel") end
	Piece(context.HighLevelTexture, bare or on and not beside, "gfHideLevel")
	for _, region in pairs(hide.gfHideHits) do Piece(region, bare, "gfHideHits") end
	for _, name in ipairs({ "PvpBackgroundIcon", "PlayerPortraitCornerIcon", "AttackIcon", "BossIcon", "QuestIcon", "PetBattleIcon" }) do
		Piece(main[name], bare)
		Piece(context[name], bare)
	end
	if set.box then Piece(set.box.BossPortraitFrameTexture, bare) end
	if f.mirror then
		for _, region in pairs(hide.gfHidePvp) do Piece(region, bare, "gfHidePvp") end
	end
	f.level = on and (bare or not beside)
	if set.portrait and ns.Enabled("gameframes") then
		ns.modules.borders.Portrait(set.portrait, not bare and not ns.db.gfNoPortrait)
	end
	if on then
		Guard(main.StatusTexture)
		Guard(set.portrait)
	end
end

--- Distância entre a borda do frame do jogo e as barras.
local function Side(f)
	return Get(f, "Portrait") and 86 or 24
end

--- Área de clique do frame do jogo, para acompanhar as barras. O jogo não deixa mudar em combate.
local function Reach(f, on)
	if InCombatLockdown() then return end
	local out, top = 0, 4
	if on then
		local power = Get(f, "Power")
		out = math.min(0, WIDE - Side(f) - Get(f, "Width"))
		top = math.min(4, -BOTTOM - Get(f, "Health") - (power > 0 and power + GAP or 0))
	elseif not f.root then
		return
	end
	if f.mirror then
		f.frame:SetHitRectInsets(out, 5, top, 9)
	else
		f.frame:SetHitRectInsets(6, out, top, 9)
	end
end

local function Bar(root)
	local bar = CreateFrame("StatusBar", nil, root)
	bar:SetFrameLevel(root:GetFrameLevel() + 1)
	bar.left = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	bar.left:SetPoint("LEFT", 5, 0)
	bar.left:SetJustifyH("LEFT")
	bar.left:SetWordWrap(false)
	bar.right = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	bar.right:SetPoint("RIGHT", -5, 0)
	bar.left:SetPoint("RIGHT", bar.right, "LEFT", -4, 0)
	return bar
end

local function Create(f)
	local set = Parts(f)
	if f.root or not (set and set.health) then return end
	local root = CreateFrame("Frame", nil, f.frame)
	root:SetFrameLevel((set.health:GetFrameLevel() or 0) + 2)
	root.back = root:CreateTexture(nil, "BACKGROUND")
	root.back:SetAllPoints()
	f.root, f.health, f.power = root, Bar(root), Bar(root)
	-- o escudo tem faixa própria no topo: aparece também com a vida cheia
	root.shield = CreateFrame("StatusBar", nil, f.health)
	root.shield:SetPoint("TOPLEFT")
	root.shield:SetPoint("TOPRIGHT")
	root.shield:SetHeight(3)
	root.shield:SetStatusBarTexture(WHITE)
	root.shield:SetStatusBarColor(0.75, 0.9, 1, 0.95)
end

--- Vida e escudo podem ser secretos em combate: vão direto para a barra, sem conta.
local function Health(f)
	local unit, health, shield, text = Unit(f), f.health, f.root.shield, Get(f, "Text")
	local top = UnitHealthMax(unit)
	health:SetMinMaxValues(0, top)
	health:SetValue(UnitHealth(unit))
	shield:SetMinMaxValues(0, top)
	shield:SetValue(UnitGetTotalAbsorbs(unit))
	if text == "percent" then
		health.right:SetFormattedText("%.0f%%", UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100))
	elseif text == "value" then
		health.right:SetText(AbbreviateNumbers(UnitHealth(unit)))
	elseif text == "both" then
		health.right:SetFormattedText("%s  %.0f%%", AbbreviateNumbers(UnitHealth(unit)), UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100))
	else
		health.right:SetText("")
	end
end

--- Medidas das barras; roda a cada passo do arraste. Quem não tem recurso ganha a vida na altura toda.
local function Layout(f)
	local width, high, low, root = Get(f, "Width"), Get(f, "Health"), Get(f, "Power"), f.root
	local extra = low > 0 and low + GAP or 0
	local point = f.mirror and "RIGHT" or "LEFT"
	root:ClearAllPoints()
	root:SetPoint("BOTTOM" .. point, f.frame, "TOP" .. point, f.mirror and -Side(f) or Side(f), BOTTOM)
	root:SetSize(width, high + extra)
	f.health:ClearAllPoints()
	f.health:SetPoint("TOPLEFT")
	f.health:SetSize(width, f.empty and high + extra or high)
	f.power:ClearAllPoints()
	f.power:SetPoint("BOTTOMLEFT")
	f.power:SetSize(width, math.max(1, low))
	f.power:SetShown(low > 0 and not f.empty)
end

local function Power(f)
	if Get(f, "Power") == 0 then return end
	local unit, power = Unit(f), f.power
	local kind, token = UnitPowerType(unit)
	local top = UnitPowerMax(unit, kind)
	local empty = not issecretvalue(top) and top == 0
	if empty ~= (f.empty or false) then
		f.empty = empty
		Layout(f)
	end
	if empty then return end
	local color = not issecretvalue(token) and token and PowerBarColor[token]
	if color and color.r then
		power:SetStatusBarColor(color.r, color.g, color.b)
	else
		power:SetStatusBarColor(0.2, 0.4, 1)
	end
	power:SetMinMaxValues(0, top)
	power:SetValue(UnitPower(unit, kind))
	power.right:SetText(Get(f, "PowerText") and AbbreviateNumbers(UnitPower(unit, kind)) or "")
end

--- Moldura escolhida: um filete dos estilos daqui ou uma das molduras da Borders.lua.
local function Known(style)
	return M.STYLES[style] or ns.modules.borders.Has(style)
end

local outlines = setmetatable({}, { __mode = "k" }) -- quadro -> linhas da moldura

--- Moldura de um estilo em volta de um quadro ("none" tira). inside põe as linhas por dentro, para quadros colados
--- uns nos outros; alert pinta de vermelho. Serve às barras daqui, à arena, aos frames de cura e aos do jogo.
function M.Outline(frame, style, inside, alert)
	local look = M.STYLES[style]
	local lines = outlines[frame]
	if ns.modules.borders.Bar(frame, style, inside) then inside = true end -- o vermelho vai por dentro dela
	if not lines then
		if not look and not alert then return end
		local holder = CreateFrame("Frame", nil, frame)
		holder:SetAllPoints(frame)
		holder:SetFrameLevel(frame:GetFrameLevel() + 3)
		holder:EnableMouse(false)
		lines = { holder = holder }
		for i = 1, 4 do lines[i] = holder:CreateTexture(nil, "OVERLAY") end
		outlines[frame] = lines
	end
	local size, color = look and look[1] or 0, look and look[2]
	if color == "accent" then
		local c = ns.modules.style.Accent()
		color = { c.r, c.g, c.b }
	end
	if alert then size, color = math.max(size, look and 1 or 2), { 0.9, 0.12, 0.1 } end
	lines.holder:SetShown(size > 0)
	if size == 0 then return lines end
	local out = inside and 0 or size
	for i, line in ipairs(lines) do
		line:ClearAllPoints()
		if i == 1 then
			line:SetPoint("TOPLEFT", -out, out)
			line:SetPoint("BOTTOMRIGHT", lines.holder, "TOPRIGHT", out, out - size)
		elseif i == 2 then
			line:SetPoint("TOPLEFT", lines.holder, "BOTTOMLEFT", -out, size - out)
			line:SetPoint("BOTTOMRIGHT", out, -out)
		elseif i == 3 then
			line:SetPoint("TOPLEFT", -out, out)
			line:SetPoint("BOTTOMRIGHT", lines.holder, "BOTTOMLEFT", size - out, -out)
		else
			line:SetPoint("TOPLEFT", lines.holder, "TOPRIGHT", out - size, out)
			line:SetPoint("BOTTOMRIGHT", out, -out)
		end
		line:SetColorTexture(color[1], color[2], color[3], 1)
	end
	return lines
end

--- Filete do estilo; em combate, o do seu frame fica vermelho.
local function Border(f)
	local style = Known(Get(f, "Style")) and Get(f, "Style") or "modern"
	M.Outline(f.root, style, false, f.unit == "player" and combat and ns.db.mfCombat)
	f.root.back:SetColorTexture(0.04, 0.04, 0.05, (M.STYLES[style] or M.STYLES.modern)[3])
end

local function Color(f)
	local mode, health = Get(f, "Color"), f.health
	if mode == "custom" then
		health:SetStatusBarColor(unpack(Get(f, "Tint")))
	elseif mode == "shared" and ns.db.lifeColor == "game" then
		health:SetStatusBarColor(0.1, 0.8, 0.1) -- a cor do jogo vem na arte dele, que não é a nossa
	else
		ns.modules.gameframes.Color({ unit = f.unit, health = health }, mode == "class" and "class" or nil)
	end
end

--- Nome e, quando o jogo não o mostra ao lado, o nível. Quem está no nível máximo junto com você fica sem número.
local function Name(f)
	local unit, left = Unit(f), f.health.left
	if not Get(f, "Name") then return left:SetText("") end
	local level = f.level and unit ~= "vehicle" and not ns.db.gfHideLevel and UnitLevel(unit)
	if level and not issecretvalue(level) then
		if level <= 0 then
			level = "??"
		elseif GameRulesUtil.IsPlayerAtEffectiveMaxLevel() and level == UnitLevel("player") then
			level = nil
		end
	end
	if level then
		left:SetFormattedText("%s  %s", ns.Name(unit), level)
	else
		left:SetText(ns.Name(unit))
	end
end

--- O que muda com quem está no frame.
local function Fill(f)
	if not UnitExists(Unit(f)) then return end
	Name(f)
	Color(f)
	Health(f)
	Power(f)
end

local function Refresh(f)
	local on = On(f)
	if on and not InCombatLockdown() then Create(f) end
	if not f.root then return end
	f.root:SetShown(on)
	Cover(f, on)
	Reach(f, on)
	if not on then return end
	local path = ns.modules.media.Path(ns.db.styleTexture) or "Interface\\TargetingFrame\\UI-StatusBar"
	f.health:SetStatusBarTexture(path)
	f.power:SetStatusBarTexture(path)
	local size = Get(f, "Font")
	for _, text in ipairs({ f.health.left, f.health.right }) do ns.FrameFont(text, size) end
	ns.FrameFont(f.power.right, math.max(10, math.min(size, Get(f, "Power") + 2)))
	ns.FrameShade(f.health)
	ns.FrameShade(f.power)
	Layout(f)
	Border(f)
	Fill(f)
end

--- Reaplica tudo. Desligado, cada frame do jogo volta a ser como era.
function M.Refresh()
	for _, unit in ipairs(M.ORDER) do Refresh(M.UNITS[unit]) end
	if editor and editor:IsShown() and not On(editor.frame) then editor:Hide() end
end

--- Barra à mostra no lugar da do jogo, para quem escreve em cima dela.
function M.Bar(unit)
	local f = M.UNITS[unit]
	return f and f.root and f.root:IsShown() and f.health or nil
end

-- Grupo e raide do jogo ----------------------------------------------------------------------------
-- O tamanho deles é do Modo de Edição: gravado no layout do MVSM UI, dentro do que o jogo aceita.

local LOW_WIDTH, LOW_HEIGHT = 72, 36 -- o menor que o jogo aceita; o layout guarda a diferença até ele
M.GROUP_LIMITS = { { LOW_WIDTH, 144 }, { LOW_HEIGHT, 72 } }
M.GROUPS = {
	party = { frame = "PartyFrame", width = "cfPartyWidth", height = "cfPartyHeight", style = "cfPartyStyle" },
	raid = { frame = "CompactRaidFrameContainer", width = "cfRaidWidth", height = "cfRaidHeight", style = "cfRaidStyle" },
}

--- Lê o tamanho em uso para os números da página.
function M.ReadGroup(kind)
	local group, S = M.GROUPS[kind], Enum.EditModeUnitFrameSetting
	local frame, unlock = _G[group.frame], ns.modules.unlock
	if not frame then return end
	ns.db[group.width] = LOW_WIDTH + (unlock.ReadSetting(frame, S.FrameWidth) or 0)
	ns.db[group.height] = LOW_HEIGHT + (unlock.ReadSetting(frame, S.FrameHeight) or 0)
end

--- Grava o tamanho no jogo. O grupo só tem tamanho livre no estilo de raide, que vai ligado junto.
function M.SaveGroup(kind)
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para editar.")) end
	local group, S = M.GROUPS[kind], Enum.EditModeUnitFrameSetting
	local frame, unlock = _G[group.frame], ns.modules.unlock
	if not frame then return end
	local values = { [S.FrameWidth] = ns.db[group.width] - LOW_WIDTH, [S.FrameHeight] = ns.db[group.height] - LOW_HEIGHT }
	if kind == "party" then values[S.UseRaidStylePartyFrames] = 1 end
	if unlock.SaveSettings(frame, values) then unlock.AskReload() end
end

--- Moldura dos quadros de grupo e raide do jogo. Fica por dentro, porque eles são colados uns nos outros.
function M.Group(frame)
	local index = Enum.EditModeUnitFrameSystemIndices
	if frame.groupType == index.Party then
		M.Outline(frame, ns.db.cfPartyStyle, true)
	elseif frame.groupType == index.Raid then
		M.Outline(frame, ns.db.cfRaidStyle, true)
	end
end

-- Ajuste na tela ---------------------------------------------------------------------------------

local function Clamp(f, field, value)
	local limit = M.LIMITS[field]
	ns.db[f.keys[field]] = math.max(limit[1], math.min(limit[2], math.floor(value + 0.5)))
end

local function Label()
	editor.text:SetText(("%d × %d"):format(Get(editor.frame, "Width"), Get(editor.frame, "Health")))
end

--- A base e o lado do retrato ficam parados: o canto segue o mouse.
local function Drag()
	local f, start = editor.frame, editor.start
	local scale = f.root:GetEffectiveScale()
	local x, y = GetCursorPosition()
	Clamp(f, "Width", start.width + (x - start.x) / scale * (f.mirror and -1 or 1))
	Clamp(f, "Health", start.height + (y - start.y) / scale)
	Layout(f)
	Label()
end

local function Stop()
	if not editor.start then return end
	editor.start = nil
	editor.grip:SetScript("OnUpdate", nil)
	Refresh(editor.frame)
end

local function CreateEditor()
	editor = CreateFrame("Frame", "MVSMPVPMyFrameEdit", UIParent)
	editor:SetFrameStrata("FULLSCREEN_DIALOG")
	editor:EnableMouse(true)
	editor:EnableMouseWheel(true)
	local shade = editor:CreateTexture(nil, "ARTWORK")
	shade:SetAllPoints()
	shade:SetColorTexture(1, 0.55, 0.1, 0.3)
	editor.text = editor:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	editor.text:SetPoint("CENTER")
	editor.hint = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	editor.hint:SetText(ns.T("Puxe o canto laranja para aumentar ou diminuir. A roda do mouse muda a barra de recurso."))
	editor.done = ns.Flat(CreateFrame("Button", nil, editor, "UIPanelButtonTemplate"), "button")
	editor.done:SetSize(110, 24)
	editor.done:SetText(ns.T("Concluir"))
	editor.done:SetScript("OnClick", function() editor:Hide() end)
	local grip = CreateFrame("Button", nil, editor)
	grip:SetSize(18, 18)
	local square = grip:CreateTexture(nil, "OVERLAY")
	square:SetAllPoints()
	square:SetColorTexture(1, 0.55, 0.1, 1)
	grip:SetScript("OnMouseDown", function()
		local x, y = GetCursorPosition()
		editor.start = { x = x, y = y, width = Get(editor.frame, "Width"), height = Get(editor.frame, "Health") }
		grip:SetScript("OnUpdate", Drag)
	end)
	grip:SetScript("OnMouseUp", Stop)
	editor.grip = grip
	editor:SetScript("OnMouseWheel", function(_, delta)
		Clamp(editor.frame, "Power", Get(editor.frame, "Power") + delta)
		Refresh(editor.frame)
		Label()
	end)
	editor:SetScript("OnHide", function()
		Stop()
		if M.Changed then M.Changed() end -- os números da página
	end)
	editor:RegisterEvent("PLAYER_REGEN_DISABLED")
	editor:SetScript("OnEvent", function() editor:Hide() end)
	table.insert(UISpecialFrames, "MVSMPVPMyFrameEdit") -- fecha com Esc
end

--- Mostra a alça de tamanho em cima das barras, ligando o frame se preciso. Sem alvo, a faixa laranja marca o lugar.
function M.Edit(unit)
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para editar.")) end
	local f = M.UNITS[unit or "player"]
	ns.db[f.key] = true
	Refresh(f)
	if M.Changed then M.Changed() end
	if not f.root then return end
	if not editor then CreateEditor() end
	editor:Hide()
	editor.frame = f
	editor:ClearAllPoints()
	editor:SetAllPoints(f.root)
	local side = f.mirror and "RIGHT" or "LEFT"
	editor.hint:ClearAllPoints()
	editor.hint:SetPoint("BOTTOM" .. side, editor, "TOP" .. side, 0, 34)
	editor.hint:SetJustifyH(side)
	editor.done:ClearAllPoints()
	editor.done:SetPoint("BOTTOM" .. side, editor, "TOP" .. side, 0, 6)
	editor.grip:ClearAllPoints()
	editor.grip:SetPoint("CENTER", editor, f.mirror and "TOPLEFT" or "TOPRIGHT")
	Label()
	editor:Show()
end

--- Volta às medidas de fábrica.
function M.Reset(unit)
	local f = M.UNITS[unit or "player"]
	for field in pairs(M.LIMITS) do ns.db[f.keys[field]] = ns.DEFAULTS[f.keys[field]] end
	Refresh(f)
	if M.Changed then M.Changed() end
end

--- Deixa um frame com o tamanho e o estilo do seu.
function M.Copy(unit)
	local f, mine = M.UNITS[unit], M.UNITS.player
	for _, field in ipairs(FIELDS) do
		local value = Get(mine, field)
		ns.db[f.keys[field]] = type(value) == "table" and CopyTable(value) or value
	end
	ns.db[f.key] = true
	Refresh(f)
	if M.Changed then M.Changed() end
end

--- Opções das versões antigas. Quem já ajustou o próprio frame ganha o alvo e o foco iguais, uma vez só.
local function Migrate()
	local db = ns.db
	if db.gfBigHealthPlayer then
		db.gfBigHealthPlayer = false
		db.myframe, db.mfWidth, db.mfHealth, db.mfPower = true, 124, 31, 0
	end
	if not db.frameTextSet then -- o tamanho de fábrica subiu para dar leitura
		db.frameTextSet = true
		for _, f in pairs(M.UNITS) do
			if db[f.keys.Font] == 12 then db[f.keys.Font] = ns.DEFAULTS[f.keys.Font] end
		end
	end
	local big = db.gfBigHealth
	db.gfBigHealth = false
	if db.mfShared and not big then return end
	db.mfShared = true
	for _, unit in ipairs({ "target", "focus" }) do
		local f = M.UNITS[unit]
		if db.myframe then
			M.Copy(unit)
		elseif big then -- a "Vida grande no alvo e foco"
			db[f.key], db[f.keys.Width], db[f.keys.Health], db[f.keys.Power] = true, 126, 31, 0
			db[f.keys.Color], db[f.keys.Text] = "shared", "percent"
		end
	end
end

-- o que avisa que há outra pessoa no frame, ou que ela mudou
local SWAP = { target = "PLAYER_TARGET_CHANGED", focus = "PLAYER_FOCUS_CHANGED" }

local function Listen(f)
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER",
		"UNIT_DISPLAYPOWER", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION" }) do
		if f.unit == "player" then
			events:RegisterUnitEvent(event, "player", "vehicle")
		else
			events:RegisterUnitEvent(event, f.unit)
		end
	end
	if SWAP[f.unit] then events:RegisterEvent(SWAP[f.unit]) end
	events:SetScript("OnEvent", function(_, event)
		if not (f.root and f.root:IsShown()) then return end
		if event:find("POWER") then
			Power(f)
		elseif event:find("HEALTH") or event:find("ABSORB") then
			Health(f)
		else
			Fill(f)
		end
	end)
end

function M.Init()
	if M.ready then return end
	M.ready = PlayerFrame ~= nil
	if not M.ready then return end
	local units = M.UNITS
	units.player.frame, units.target.frame, units.focus.frame = PlayerFrame, TargetFrame, FocusFrame
	Migrate()
	for _, unit in ipairs(M.ORDER) do Listen(units[unit]) end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE" }) do events:RegisterUnitEvent(event, "player") end
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_CHANGED" }) do events:RegisterEvent(event) end
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			combat = true
		elseif event == "PLAYER_REGEN_ENABLED" then
			combat = false
		elseif event == "PLAYER_ENTERING_WORLD" then
			combat = InCombatLockdown()
		end
		M.Refresh()
	end)
	M.Refresh()
end
