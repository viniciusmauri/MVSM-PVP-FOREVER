-- Frames dos três inimigos: vida, spec, cast e trinket. Clique esquerdo seleciona, direito põe em foco.
-- Vida, nome e cast podem ser secretos no 12.x: são só repassados aos widgets, sem conta nem comparação.
local _, ns = ...

local M = {}
ns.modules.frames = M

local anchor, buttons = nil, {}
local testing = false

M.TEXTURES = {
	{ "Lisa", "Interface\\Buttons\\WHITE8X8" },
	{ "Blizzard", "Interface\\TargetingFrame\\UI-StatusBar" },
	{ "Raide", "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
	{ "Clássica", "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" },
}
-- posições de texto na barra de vida (chave da opção, ponto de ancoragem, x, y)
M.SLOTS = {
	{ "textTopLeft", "TOPLEFT", 6, -5 },
	{ "textBottomLeft", "BOTTOMLEFT", 6, 5 },
	{ "textRight", "RIGHT", -6, 0 },
	{ "textCenter", "CENTER", 0, 0 },
}
M.CONTENTS = { "none", "name", "spec", "percent", "health", "full", "number" }

--- Escreve em cada posição o que foi escolhido. Vida e nome podem ser secretos: são só repassados.
local function Write(b)
	for _, slot in ipairs(M.SLOTS) do
		local text, kind = b.texts[slot[1]], ns.db[slot[1]]
		local life = not testing and UnitExists(b.unit)
		if kind == "number" then
			text:SetText(b.id)
		elseif testing then
			local percent = 100 - b.id * 20
			local samples = { name = ns.T("Inimigo ") .. b.id, spec = ns.T("Teste"), percent = percent .. "%",
				health = percent * 9 .. "K", full = percent * 9 .. "K / 900K" }
			text:SetText(samples[kind] or "")
		elseif kind == "spec" then
			text:SetText(b.specName)
		elseif not life or kind == "none" then
			text:SetText("")
		elseif kind == "name" then
			text:SetText(UnitName(b.unit))
		elseif kind == "percent" then
			text:SetFormattedText("%.0f%%", UnitHealthPercent(b.unit, nil, CurveConstants.ScaleTo100))
		elseif kind == "health" then
			text:SetText(AbbreviateNumbers(UnitHealth(b.unit)))
		else
			text:SetFormattedText("%s / %s", AbbreviateNumbers(UnitHealth(b.unit)), AbbreviateNumbers(UnitHealthMax(b.unit)))
		end
	end
end

--- Pinta a vida com a cor fixa escolhida.
local function FixedColor(b)
	local color = ns.db.healthColor
	b.health:SetStatusBarColor(color[1], color[2], color[3])
end

--- Mostra a spec do inimigo (ícone, nome e cor de classe).
local function UpdateSpec(b)
	local specID = GetArenaOpponentSpec and GetArenaOpponentSpec(b.id)
	if issecretvalue(specID) then
		local info = UnitFrameUtil.GetArenaOpponentSpecDisplayInfo(b.id)
		b.icon:SetTexture(info.specIcon)
		b.specName = info.specName
		b.health:SetStatusBarColor(info.barColorR, info.barColorG, info.barColorB)
	elseif specID and specID > 0 then
		local _, specName, _, icon, _, class = GetSpecializationInfoByID(specID)
		b.icon:SetTexture(icon)
		b.specName = specName
		local color = C_ClassColor.GetClassColor(class)
		b.health:SetStatusBarColor(color.r, color.g, color.b)
	end
	if ns.db.lifeColor == "custom" then FixedColor(b) end
	Write(b)
end

--- Cast e cor de classe de mentira, para o teste mostrar o que as opções mudam.
local function Sample(b)
	local _, class = UnitClass("player")
	local color = C_ClassColor.GetClassColor(class)
	if ns.db.lifeColor ~= "custom" then
		b.health:SetStatusBarColor(color.r, color.g, color.b)
	else
		FixedColor(b)
	end
	b.cast:SetMinMaxValues(0, 100)
	b.cast:SetValue(60)
	b.cast.text:SetText(ns.T("Cast de exemplo"))
	b.cast:SetShown(ns.db.showCast)
end

--- Atualiza vida e nome.
local function UpdateHealth(b)
	if testing or not UnitExists(b.unit) then return end
	b.health:SetMinMaxValues(0, UnitHealthMax(b.unit))
	b.health:SetValue(UnitHealth(b.unit))
	Write(b)
end

--- Mostra ou esconde a barra de cast.
local function UpdateCast(b)
	local name = UnitCastingInfo(b.unit)
	local duration = UnitCastingDuration(b.unit)
	local direction = Enum.StatusBarTimerDirection.ElapsedTime
	if not duration then
		name = UnitChannelInfo(b.unit)
		duration = UnitChannelDuration(b.unit)
		direction = Enum.StatusBarTimerDirection.RemainingTime
	end
	if not duration or not ns.db.showCast then
		b.cast:Hide()
		return
	end
	b.cast:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, direction)
	b.cast.text:SetText(name)
	b.cast:Show()
end

--- Roda o cooldown do trinket do inimigo.
local function UpdateTrinket(b)
	local duration = C_PvP.GetArenaCrowdControlDuration(b.unit)
	if duration then b.trinket.cooldown:SetCooldownFromDurationObject(duration) end
end

--- Eventos de um frame.
local function OnEvent(b, event, unit, spellID)
	if event == "ARENA_OPPONENT_UPDATE" or event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" then
		UpdateSpec(b)
		UpdateHealth(b)
		if UnitExists(b.unit) then C_PvP.RequestCrowdControlSpell(b.unit) end
	elseif event == "ARENA_CROWD_CONTROL_SPELL_UPDATE" then
		if unit == b.unit then b.trinket.icon:SetTexture(C_Spell.GetSpellTexture(spellID)) end
	elseif event == "ARENA_COOLDOWNS_UPDATE" then
		UpdateTrinket(b) -- o 12.x não traz uma unidade confiável neste evento
	elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
		UpdateHealth(b)
	else
		UpdateCast(b)
	end
end

--- Cria o frame seguro de um inimigo.
local function CreateButton(i)
	local b = CreateFrame("Button", "MVSMPVPFrame" .. i, anchor, "SecureUnitButtonTemplate")
	b.id, b.unit = i, "arena" .. i
	b:SetSize(220, 46)
	b:SetPoint("TOP", anchor, "BOTTOM", 0, -(i - 1) * 68)
	b:SetAttribute("unit", b.unit)
	b:SetAttribute("type1", "target")
	b:SetAttribute("type2", "focus")
	b:RegisterForClicks("AnyDown", "AnyUp")

	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(46, 46)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.icon:SetPoint("RIGHT", b, "LEFT", -2, 0)

	b.health = CreateFrame("StatusBar", nil, b)
	b.health:SetAllPoints()
	b.back = b:CreateTexture(nil, "BACKGROUND")
	b.back:SetColorTexture(0.05, 0.06, 0.08, 0.85)
	b.health:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	b.health:SetStatusBarColor(0.2, 0.7, 0.2)

	b.texts, b.specName = {}, ""
	for _, slot in ipairs(M.SLOTS) do
		local label = b.health:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint(slot[2], slot[3], slot[4])
		b.texts[slot[1]] = label
	end

	b.trinket = CreateFrame("Frame", nil, b)
	b.trinket:SetSize(46, 46)
	b.trinket:SetPoint("LEFT", b, "RIGHT", 2, 0)
	b.trinket.icon = b.trinket:CreateTexture(nil, "ARTWORK")
	b.trinket.icon:SetAllPoints()
	b.trinket.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.trinket.cooldown = CreateFrame("Cooldown", nil, b.trinket, "CooldownFrameTemplate")
	b.trinket.cooldown:SetAllPoints()

	b.cast = CreateFrame("StatusBar", nil, b)
	b.cast:SetSize(220, 16)
	b.cast:SetPoint("TOP", b, "BOTTOM", 0, -2)
	b.cast:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	b.cast:SetStatusBarColor(1, 0.7, 0)
	b.cast.text = b.cast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.cast.text:SetPoint("CENTER")
	b.cast:Hide()

	b:SetScript("OnEvent", OnEvent)
	b:RegisterEvent("ARENA_OPPONENT_UPDATE")
	b:RegisterEvent("ARENA_PREP_OPPONENT_SPECIALIZATIONS")
	b:RegisterEvent("ARENA_CROWD_CONTROL_SPELL_UPDATE")
	b:RegisterEvent("ARENA_COOLDOWNS_UPDATE")
	for _, event in ipairs({
		"UNIT_HEALTH", "UNIT_MAXHEALTH",
		"UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
		"UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE",
		"UNIT_SPELLCAST_CHANNEL_STOP",
	}) do
		b:RegisterUnitEvent(event, b.unit)
	end
	b:Hide()
	return b
end

--- Mostra um frame por inimigo da arena. Não usa UnitExists: assim ele fica na preparação e no stealth.
local function UpdateVisibility()
	if testing or InCombatLockdown() then return end -- em combate, PLAYER_REGEN_ENABLED refaz
	local _, instanceType = IsInInstance()
	local count = ns.Enabled("frames") and instanceType == "arena" and GetNumArenaOpponentSpecs() or 0
	for i, b in ipairs(buttons) do
		b:SetShown(i <= count)
		if i <= count then
			UpdateSpec(b)
			UpdateHealth(b)
		end
	end
end

local Create

--- Os três frames, para outros módulos desenharem ao lado (vazio se o módulo está desligado).
function M.Buttons()
	return buttons
end

--- Liga ou desliga o modo de teste (só fora de combate).
function M.Test()
	if InCombatLockdown() then return end
	if not anchor then Create() end
	testing = not testing
	anchor:SetFrameStrata(testing and "FULLSCREEN_DIALOG" or "MEDIUM")
	for i, b in ipairs(buttons) do
		if testing then
			b:Show()
			b.icon:SetTexture(134400)
			b.trinket.icon:SetTexture(1322720)
			b.health:SetMinMaxValues(0, 100)
			b.health:SetValue(100 - i * 20)
			Sample(b)
			Write(b)
		else
			b.cast:Hide()
			b:Hide()
		end
	end
	anchor.label:SetShown(testing)
	anchor:EnableMouse(testing)
	UpdateVisibility()
end

--- Trava a posição (sai do modo de teste).
function M.Lock()
	if testing then M.Test() end
end

--- Aumenta ou diminui os frames (só fora de combate).
function M.Resize(step)
	if InCombatLockdown() then return end
	ns.db.scale = math.min(2, math.max(0.6, (ns.db.scale or 1) + step))
	if anchor then anchor:SetScale(ns.db.scale) end
end

--- Aplica largura, altura, espaçamento e as partes visíveis (só fora de combate).
function M.Layout()
	if not anchor or InCombatLockdown() then return end
	local db = ns.db
	local width, height = db.frameWidth, db.frameHeight
	local below = db.showCast and 18 or 0
	anchor:SetWidth(width)
	for i, b in ipairs(buttons) do
		b:SetSize(width, height)
		b:ClearAllPoints()
		b:SetPoint("TOP", anchor, "BOTTOM", 0, -(i - 1) * (height + below + db.frameGap))
		b.icon:SetSize(height, height)
		b.icon:SetShown(db.showIcon)
		b.trinket:SetSize(height, height)
		b.trinket:SetShown(db.showTrinket)
		b.cast:SetWidth(width)
		if not db.showCast then b.cast:Hide() end
		local texture = ns.modules.media.Path(db.styleTexture) or M.TEXTURES[1][2]
		b.health:SetStatusBarTexture(texture)
		b.cast:SetStatusBarTexture(texture)
		b.cast:SetStatusBarColor(db.castColor[1], db.castColor[2], db.castColor[3])
		for _, label in pairs(b.texts) do label:SetFont(STANDARD_TEXT_FONT, db.fontSize, "OUTLINE") end
		b.back:SetColorTexture(0.05, 0.06, 0.08, db.backOpacity / 100)
		b.back:ClearAllPoints()
		b.back:SetPoint("TOPLEFT", db.showIcon and -(height + 4) or -2, 2)
		b.back:SetPoint("BOTTOMRIGHT", db.showTrinket and height + 4 or 2, -(below + 2))
		if testing then
			Sample(b)
			Write(b)
		else
			if db.lifeColor == "custom" then FixedColor(b) end
			UpdateSpec(b)
		end
	end
end

--- Cria a âncora e os três frames.
function Create()
	anchor = CreateFrame("Frame", "MVSMPVPAnchor", UIParent)
	anchor:SetSize(220, 20)
	anchor:SetScale(ns.db.scale or 1)
	local pos = ns.db.position or { "CENTER", 420, 160 }
	anchor:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
	anchor:SetMovable(true)
	anchor:RegisterForDrag("LeftButton")
	anchor:SetScript("OnDragStart", anchor.StartMoving)
	anchor:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, _, x, y = self:GetPoint()
		ns.db.position = { point, x, y }
	end)
	anchor.label = anchor:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	anchor.label:SetPoint("CENTER")
	anchor.label:SetText(ns.T("Arraste aqui. /mvsm lock para travar"))
	anchor.label:Hide()
	anchor:EnableMouse(false)
	for i = 1, 3 do buttons[i] = CreateButton(i) end
	M.Layout()
	-- O evento chega antes do bloqueio de combate: dá tempo de sair do teste.
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
		"ARENA_PREP_OPPONENT_SPECIALIZATIONS", "ARENA_OPPONENT_UPDATE" }) do
		anchor:RegisterEvent(event)
	end
	anchor:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then M.Lock() else UpdateVisibility() end
	end)
end

--- Cria os frames na entrada, se o módulo estiver ligado.
function M.Init()
	if not ns.Enabled("frames") then return end
	if not anchor then Create() end
	UpdateVisibility()
end
