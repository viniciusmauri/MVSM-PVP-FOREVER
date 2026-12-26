-- Meu frame: barras próprias de vida e recurso no lugar das do seu retrato, com o tamanho e o estilo que você quiser.
-- As do jogo são protegidas e não podem mudar de tamanho; elas só ficam transparentes, e o clique continua no
-- frame do jogo. O tamanho do frame inteiro é a escala da GameFrames.lua, e o lugar é o do Editar UI.
local _, ns = ...

local M = {}
ns.modules.myframe = M

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BOTTOM, GAP = -72, 1 -- a base das barras não sai do lugar: combo points, runas e o resto ficam logo abaixo
local WIDE = 232 -- largura do frame do jogo
M.LIMITS = { mfWidth = { 80, 400 }, mfHealth = { 12, 80 }, mfPower = { 0, 40 } }

-- grossura do filete, cor dele ("accent" = a de destaque) e transparência do fundo
M.STYLES = {
	modern = { 1, { 0.32, 0.32, 0.36 }, 0.9 },
	thick = { 3, { 0, 0, 0 }, 0.9 },
	accent = { 2, "accent", 0.9 },
	clean = { 0, { 0, 0, 0 }, 0.45 },
}

local root, health, power, editor
local combat = false

--- Quem o frame mostra: no veículo, o jogo troca você por ele.
local function Unit()
	return UnitHasVehicleUI("player") and "vehicle" or "player"
end

local function Parts()
	for _, set in ipairs(ns.modules.gameframes.Frames()) do
		if set.unit == "player" then return set end
	end
end

local covered = {}
local guarded

--- Apaga (ou devolve) as peças do jogo que as barras substituem. O que os Retratos escondem continua escondido.
local function Cover(on)
	local set = Parts()
	if not set then return end
	local db = ns.db
	local function Piece(region, key)
		if not region then return end
		if on then
			covered[region] = true
			region:SetAlpha(0)
		elseif covered[region] then
			covered[region] = nil
			region:SetAlpha(key and ns.Enabled("gameframes") and db[key] and 0 or 1)
		end
	end
	local content = PlayerFrame.PlayerFrameContent
	local main, context = content.PlayerFrameContentMain, content.PlayerFrameContentContextual
	Piece(set.health and set.health:GetParent())
	Piece(set.mana)
	Piece(context.RoleIcon, "gfHideRole")
	for _, texture in pairs(set.textures) do Piece(texture, "gfNoPortrait") end
	for _, key in ipairs({ "gfHideName", "gfHideGlow" }) do
		for _, region in pairs(set.hide[key]) do Piece(region, key) end
	end
	-- o que fica em volta do retrato some junto com ele
	local bare = on and not db.mfPortrait
	local circle = main.LevelBackgroundCircle
	local beside = circle and circle:IsShown() -- no Forever o nível fica num círculo no retrato; no Retail, na linha do nome
	local function Around(region, key, hide)
		if hide then
			Piece(region, key)
		elseif region and covered[region] then
			covered[region] = nil
			region:SetAlpha(key and ns.Enabled("gameframes") and db[key] and 0 or 1)
		end
	end
	Around(set.portrait, "gfNoPortrait", bare)
	Around(PlayerLevelText, "gfHideLevel", bare or on and not beside)
	Around(circle, nil, bare)
	Around(main.PvpBackgroundIcon, nil, bare)
	Around(context.PlayerPortraitCornerIcon, nil, bare)
	Around(context.AttackIcon, nil, bare)
	for _, region in pairs(set.hide.gfHideHits) do Around(region, "gfHideHits", bare) end
	M.level = on and (bare or not beside)
	if set.portrait and ns.Enabled("gameframes") then
		ns.modules.borders.Portrait(set.portrait, not bare and not db.gfNoPortrait)
	end
	-- o jogo pisca este brilho mudando a transparência a cada quadro
	local glow = main.StatusTexture
	if on and glow and not guarded then
		guarded = true
		local busy
		hooksecurefunc(glow, "SetAlpha", function(self)
			if busy or not covered[self] then return end
			busy = true
			self:SetAlpha(0)
			busy = nil
		end)
	end
end

--- Área de clique do frame do jogo, para acompanhar as barras. O jogo não deixa mudar em combate.
local function Reach(on)
	if InCombatLockdown() then return end
	local db = ns.db
	if not on then
		if root then PlayerFrame:SetHitRectInsets(6, 0, 4, 9) end
		return
	end
	local left = db.mfPortrait and 86 or 24
	local top = -BOTTOM - db.mfHealth - (db.mfPower > 0 and db.mfPower + GAP or 0)
	PlayerFrame:SetHitRectInsets(6, math.min(0, WIDE - left - db.mfWidth), math.min(4, top), 9)
end

local function Bar(level)
	local bar = CreateFrame("StatusBar", nil, root)
	bar:SetFrameLevel(root:GetFrameLevel() + level)
	bar.left = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	bar.left:SetPoint("LEFT", 5, 0)
	bar.left:SetJustifyH("LEFT")
	bar.left:SetWordWrap(false)
	bar.right = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	bar.right:SetPoint("RIGHT", -5, 0)
	bar.left:SetPoint("RIGHT", bar.right, "LEFT", -4, 0)
	return bar
end

local function Create()
	local set = Parts()
	if root or not (set and set.health) then return end
	root = CreateFrame("Frame", nil, PlayerFrame)
	root:SetFrameLevel((set.health:GetFrameLevel() or 0) + 2)
	root.back = root:CreateTexture(nil, "BACKGROUND")
	root.back:SetAllPoints()
	root.lines = {}
	for i = 1, 4 do root.lines[i] = root:CreateTexture(nil, "BORDER") end
	health, power = Bar(1), Bar(1)
	-- o escudo tem faixa própria no topo: aparece também com a vida cheia
	root.shield = CreateFrame("StatusBar", nil, health)
	root.shield:SetPoint("TOPLEFT")
	root.shield:SetPoint("TOPRIGHT")
	root.shield:SetHeight(3)
	root.shield:SetStatusBarTexture(WHITE)
	root.shield:SetStatusBarColor(0.75, 0.9, 1, 0.95)
end

--- Vida e escudo podem ser secretos em combate: vão direto para a barra, sem conta.
function M.Health()
	local unit, db = Unit(), ns.db
	local top = UnitHealthMax(unit)
	health:SetMinMaxValues(0, top)
	health:SetValue(UnitHealth(unit))
	root.shield:SetMinMaxValues(0, top)
	root.shield:SetValue(UnitGetTotalAbsorbs(unit))
	if db.mfText == "percent" then
		health.right:SetFormattedText("%.0f%%", UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100))
	elseif db.mfText == "value" then
		health.right:SetText(AbbreviateNumbers(UnitHealth(unit)))
	elseif db.mfText == "both" then
		health.right:SetFormattedText("%s  %.0f%%", AbbreviateNumbers(UnitHealth(unit)), UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100))
	else
		health.right:SetText("")
	end
end

function M.Power()
	if ns.db.mfPower == 0 then return end
	local unit = Unit()
	local kind, token = UnitPowerType(unit)
	local color = not issecretvalue(token) and token and PowerBarColor[token]
	if color and color.r then
		power:SetStatusBarColor(color.r, color.g, color.b)
	else
		power:SetStatusBarColor(0.2, 0.4, 1)
	end
	power:SetMinMaxValues(0, UnitPowerMax(unit, kind))
	power:SetValue(UnitPower(unit, kind))
	power.right:SetText(ns.db.mfPowerText and AbbreviateNumbers(UnitPower(unit, kind)) or "")
end

--- Filete do estilo; em combate, vermelho.
local function Border()
	local look = M.STYLES[ns.db.mfStyle] or M.STYLES.modern
	local size, color = look[1], look[2]
	if color == "accent" then
		local c = ns.modules.style.Accent()
		color = { c.r, c.g, c.b }
	end
	if combat and ns.db.mfCombat then size, color = math.max(size, 1), { 0.9, 0.12, 0.1 } end
	for i, line in ipairs(root.lines) do
		line:ClearAllPoints()
		if i == 1 then
			line:SetPoint("TOPLEFT", -size, size)
			line:SetPoint("BOTTOMRIGHT", root, "TOPRIGHT", size, 0)
		elseif i == 2 then
			line:SetPoint("TOPLEFT", root, "BOTTOMLEFT", -size, 0)
			line:SetPoint("BOTTOMRIGHT", size, -size)
		elseif i == 3 then
			line:SetPoint("TOPLEFT", -size, 0)
			line:SetPoint("BOTTOMRIGHT", root, "BOTTOMLEFT", 0, 0)
		else
			line:SetPoint("TOPLEFT", root, "TOPRIGHT", 0, 0)
			line:SetPoint("BOTTOMRIGHT", size, 0)
		end
		line:SetColorTexture(color[1], color[2], color[3], 1)
		line:SetShown(size > 0)
	end
	root.back:SetColorTexture(0.04, 0.04, 0.05, look[3])
end

--- Medidas das barras; roda a cada passo do arraste.
local function Layout()
	local db = ns.db
	local extra = db.mfPower > 0 and db.mfPower + GAP or 0
	root:ClearAllPoints()
	root:SetPoint("BOTTOMLEFT", PlayerFrame, "TOPLEFT", db.mfPortrait and 86 or 24, BOTTOM)
	root:SetSize(db.mfWidth, db.mfHealth + extra)
	health:ClearAllPoints()
	health:SetPoint("TOPLEFT")
	health:SetSize(db.mfWidth, db.mfHealth)
	power:ClearAllPoints()
	power:SetPoint("BOTTOMLEFT")
	power:SetSize(db.mfWidth, math.max(1, db.mfPower))
	power:SetShown(db.mfPower > 0)
end

local function Color()
	local db = ns.db
	if db.mfColor == "custom" then
		health:SetStatusBarColor(unpack(db.mfTint))
	elseif db.mfColor == "class" then
		local _, class = UnitClass("player")
		health:SetStatusBarColor(C_ClassColor.GetClassColor(class):GetRGB())
	else
		ns.modules.gameframes.Color({ unit = "player", health = health })
	end
end

--- Reaplica tudo. Desligado, devolve o frame do jogo como estava.
function M.Refresh()
	local on = M.ready and ns.Enabled("myframe") and true or false
	if on and not InCombatLockdown() then Create() end
	if not root then return end
	root:SetShown(on)
	Cover(on)
	Reach(on)
	if not on then
		if editor then editor:Hide() end
		return
	end
	local db, unit = ns.db, Unit()
	local path = ns.modules.media.Path(db.styleTexture) or "Interface\\TargetingFrame\\UI-StatusBar"
	health:SetStatusBarTexture(path)
	power:SetStatusBarTexture(path)
	for _, text in ipairs({ health.left, health.right }) do ns.Font(text, db.mfFont) end
	ns.Font(power.right, math.max(8, math.min(db.mfFont, db.mfPower)))
	if not db.mfName then
		health.left:SetText("")
	elseif M.level and unit == "player" and not db.gfHideLevel and not GameRulesUtil.IsPlayerAtEffectiveMaxLevel() then
		health.left:SetFormattedText("%s  %d", UnitName(unit), UnitLevel(unit))
	else
		health.left:SetText((UnitName(unit)))
	end
	Layout()
	Border()
	Color()
	M.Health()
	M.Power()
end

--- Barra à mostra no lugar da do jogo, para quem escreve em cima dela.
function M.Bar(unit)
	return unit == "player" and root and root:IsShown() and health or nil
end

-- Ajuste na tela ---------------------------------------------------------------------------------

local function Clamp(key, value)
	local limit = M.LIMITS[key]
	ns.db[key] = math.max(limit[1], math.min(limit[2], math.floor(value + 0.5)))
end

local function Label()
	editor.text:SetText(("%d × %d"):format(ns.db.mfWidth, ns.db.mfHealth))
end

--- A base e a esquerda ficam paradas: o canto segue o mouse.
local function Drag()
	local scale = root:GetEffectiveScale()
	local x, y = GetCursorPosition()
	local start = editor.start
	Clamp("mfWidth", start.width + (x - start.x) / scale)
	Clamp("mfHealth", start.height + (y - start.y) / scale)
	Layout()
	Label()
end

local function Stop()
	if not editor.start then return end
	editor.start = nil
	editor.grip:SetScript("OnUpdate", nil)
	M.Refresh()
end

local function CreateEditor()
	editor = CreateFrame("Frame", "MVSMPVPMyFrameEdit", UIParent)
	editor:SetFrameStrata("FULLSCREEN_DIALOG")
	editor:SetAllPoints(root)
	editor:EnableMouse(true)
	editor:EnableMouseWheel(true)
	local shade = editor:CreateTexture(nil, "ARTWORK")
	shade:SetAllPoints()
	shade:SetColorTexture(1, 0.55, 0.1, 0.3)
	editor.text = editor:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	editor.text:SetPoint("CENTER")
	local hint = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	hint:SetPoint("BOTTOMLEFT", editor, "TOPLEFT", 0, 34)
	hint:SetJustifyH("LEFT")
	hint:SetText(ns.T("Puxe o canto laranja para aumentar ou diminuir. A roda do mouse muda a barra de recurso."))
	local done = ns.Flat(CreateFrame("Button", nil, editor, "UIPanelButtonTemplate"), "button")
	done:SetSize(110, 24)
	done:SetPoint("BOTTOMLEFT", editor, "TOPLEFT", 0, 6)
	done:SetText(ns.T("Concluir"))
	done:SetScript("OnClick", function() editor:Hide() end)
	local grip = CreateFrame("Button", nil, editor)
	grip:SetSize(18, 18)
	grip:SetPoint("CENTER", editor, "TOPRIGHT")
	local square = grip:CreateTexture(nil, "OVERLAY")
	square:SetAllPoints()
	square:SetColorTexture(1, 0.55, 0.1, 1)
	grip:SetScript("OnMouseDown", function()
		local x, y = GetCursorPosition()
		editor.start = { x = x, y = y, width = ns.db.mfWidth, height = ns.db.mfHealth }
		grip:SetScript("OnUpdate", Drag)
	end)
	grip:SetScript("OnMouseUp", Stop)
	editor.grip = grip
	editor:SetScript("OnMouseWheel", function(_, delta)
		Clamp("mfPower", ns.db.mfPower + delta)
		M.Refresh()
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

--- Mostra a alça de tamanho em cima das barras, ligando o módulo se preciso.
function M.Edit()
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para editar.")) end
	ns.db.myframe = true
	M.Refresh()
	if not root then return end
	if not editor then CreateEditor() end
	Label()
	editor:Show()
end

--- Volta às medidas de fábrica.
function M.Reset()
	for _, key in ipairs({ "mfWidth", "mfHealth", "mfPower", "mfFont" }) do ns.db[key] = ns.DEFAULTS[key] end
	M.Refresh()
	if M.Changed then M.Changed() end
end

function M.Init()
	if M.ready then return end
	M.ready = PlayerFrame ~= nil
	if not M.ready then return end
	-- a "Vida grande no jogador" das versões antigas virou este módulo
	if ns.db.gfBigHealthPlayer then
		ns.db.gfBigHealthPlayer = false
		ns.db.myframe, ns.db.mfWidth, ns.db.mfHealth, ns.db.mfPower = true, 124, 31, 0
	end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER",
		"UNIT_DISPLAYPOWER" }) do
		events:RegisterUnitEvent(event, "player", "vehicle")
	end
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
		if not (root and root:IsShown()) and not ns.Enabled("myframe") then return end
		if not root or event:find("^PLAYER") or event:find("VEHICLE") then
			M.Refresh()
		elseif event:find("POWER") then
			M.Power()
		else
			M.Health()
		end
	end)
	M.Refresh()
end
