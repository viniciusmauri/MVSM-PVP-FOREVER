-- Frames de cura próprios para o grupo de até 5: vida, cura a caminho, escudo, HoTs, dissipável e alcance.
-- No 12.x vida, escudo e alcance são secretos: vão direto aos widgets. As auras quem desenha é o jogo.
local _, ns = ...

local M = {}
ns.modules.healframes = M

local UNITS = { "player", "party1", "party2", "party3", "party4" }
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- o jogo pode chamar um grupo pequeno de raide; por isso a conta é "tem sexta pessoa", e não "é raide"
local AWAY = "[@raid6,exists][nogroup] "
local DISPEL = {
	Magic = { r = 0.25, g = 0.65, b = 1 }, Curse = { r = 0.7, g = 0.3, b = 1 }, Disease = { r = 0.85, g = 0.55, b = 0.2 },
	Poison = { r = 0.2, g = 0.9, b = 0.3 }, Bleed = { r = 1, g = 0.2, b = 0.2 },
}

local anchor
local buttons = {}
local testing, waiting, gameHidden, started = false, false, false, false
local changed -- aviso ao MiniAuras de que os frames mudaram

--- Quatro linhas em volta de um quadro.
local function Edges(frame, size)
	local lines = {}
	for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local line = frame:CreateTexture(nil, "OVERLAY")
		line:SetTexture(WHITE)
		line:SetPoint(side[1])
		line:SetPoint(side[2])
		if i < 3 then line:SetHeight(size) else line:SetWidth(size) end
		lines[i] = line
	end
	return lines
end

--- Ícone e tempo de uma aura. Sem mouse: o clique e o mouseover são do quadro de baixo.
local function Icon(button)
	button:EnableMouse(false)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints(button)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button:SetIcon(icon)
	local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cooldown:SetAllPoints(button)
	cooldown:EnableMouse(false)
	button:SetDurationCooldown(cooldown)
end

--- Auras de um quadro: seus HoTs, o que você dissipa e, sem o MiniAuras, controle e defensivo externo.
local function Auras(b)
	local size = ns.db.healIcon
	local container = CreateFrame("AuraContainer", nil, b, "CustomAuraContainerTemplate")
	container:Hide() -- o jogo lê as auras ao mostrar, já com tudo declarado
	container:SetAllPoints(b)
	container:SetFrameLevel(b:GetFrameLevel() + 10)
	container:SetUnit(b.unit)
	container:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
	container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
	container:SetFlowLayoutPadding(3, 3, 3, 3)
	if ns.db.healHots then
		container:AddAuraGroup("hots", "HELPFUL|PLAYER|RAID_IN_COMBAT", {
			maxFrameCount = 5,
			sortMethod = AuraContainerSortMethod.AuraInstanceIDOnly,
			sortDirection = AuraContainerSortDirection.Normal,
			initializeFrame = Icon,
			layout = { elementWidth = size, elementHeight = size, elementSpacing = 2, lineSpacing = 2, layoutIndex = 1 },
		})
	end
	if ns.db.healDispel then
		container:AddAuraSlot("dispel", "HARMFUL|RAID", { initializeFrame = function(button)
			button:SetAllPoints(container)
			button:EnableMouse(false)
			local icon = button:CreateTexture(nil, "ARTWORK")
			icon:SetSize(size * 1.2, size * 1.2)
			icon:SetPoint("TOPRIGHT", -4, -6)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button:SetIcon(icon)
			for _, line in ipairs(Edges(button, 3)) do
				button:AddDispelTypeTexture(line, { style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
					customDispelColorMap = DISPEL })
			end
		end })
	end
	--- Uma aura só, num ponto fixo do quadro.
	local function Slot(key, filter, point, x, scale)
		container:AddAuraSlot(key, filter, { initializeFrame = function(button)
			button:SetSize(size * scale, size * scale)
			button:SetPoint(point, container, point, x, 0)
			Icon(button)
		end })
	end
	if not C_AddOns.IsAddOnLoaded("MiniAuras") then -- ele já desenha estes dois ao lado do quadro
		Slot("control", "HARMFUL|CROWD_CONTROL", "CENTER", 0, 1.6)
		Slot("external", "HELPFUL|EXTERNAL_DEFENSIVE", "RIGHT", -4, 1.2)
	end
	container:Show()
	b.auras = container
end

--- Vida, cura a caminho, escudo e texto. Tudo repassado, sem conta.
local function UpdateHealth(b)
	if testing or not UnitExists(b.unit) then return end
	local unit, max = b.unit, UnitHealthMax(b.unit)
	UnitGetDetailedHealPrediction(unit, "player", b.calculator)
	local heal = b.calculator:GetIncomingHeals()
	local shield = b.calculator:GetDamageAbsorbs()
	local eaten = b.calculator:GetHealAbsorbs()
	b.health:SetMinMaxValues(0, max)
	b.health:SetValue(UnitHealth(unit))
	b.heal:SetMinMaxValues(0, max)
	b.heal:SetValue(heal)
	b.shield:SetMinMaxValues(0, max)
	b.shield:SetValue(shield)
	b.eaten:SetMinMaxValues(0, max)
	b.eaten:SetValue(eaten)
	if not UnitIsConnected(unit) then
		b.value:SetText(PLAYER_OFFLINE)
	elseif UnitIsDeadOrGhost(unit) then
		b.value:SetText(DEAD)
	elseif ns.db.healText == "percent" then
		b.value:SetFormattedText("%.0f%%", UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100))
	elseif ns.db.healText == "missing" then
		b.value:SetFormattedText("-%s", AbbreviateNumbers(UnitHealthMissing(unit)))
	else
		b.value:SetText("")
	end
end

--- Contorno em quem é o seu alvo.
local function UpdateTarget()
	for _, b in ipairs(buttons) do
		if testing or not UnitExists("target") then
			b.mark:SetAlpha(0)
		else
			b.mark:SetAlphaFromBoolean(UnitIsUnit(b.unit, "target"), 1, 0)
		end
	end
end

--- Cor da vida: a da classe ou a fixa da Identidade visual.
local function Paint(b, class)
	local color = ns.db.lifeColor ~= "custom" and not issecretvalue(class) and class and C_ClassColor.GetClassColor(class)
	if color then
		b.health:SetStatusBarColor(color.r, color.g, color.b)
	else
		b.health:SetStatusBarColor(unpack(ns.db.healthColor))
	end
end

--- Nome, cor e vida de quem está no quadro.
local function UpdateUnit(b)
	if testing or not UnitExists(b.unit) then return end
	b.label:SetText(ns.Name(b.unit))
	Paint(b, (select(2, UnitClass(b.unit))))
	UpdateHealth(b)
end

--- Esmaece quem está longe. O alcance é secreto, então a escolha é do widget; você está sempre perto.
local function UpdateRange()
	if testing or not anchor:IsVisible() then return end
	for i = 2, #buttons do
		local b = buttons[i]
		if b:IsShown() then b:SetAlphaFromBoolean((UnitInRange(b.unit)), 1, ns.db.healFade / 100) end
	end
end

--- Barra que continua da ponta da vida: cura a caminho para a direita, absorção de cura para a esquerda.
local function Extension(b, reverse, red, green, blue, alpha)
	local bar = CreateFrame("StatusBar", nil, b.health)
	bar.side = reverse and "RIGHT" or "LEFT"
	bar:SetStatusBarTexture(WHITE)
	bar:SetStatusBarColor(red, green, blue, alpha)
	bar:SetReverseFill(reverse)
	return bar
end

local function CreateButton(i)
	local b = CreateFrame("Button", "MVSMPVPHeal" .. i, anchor, "SecureUnitButtonTemplate")
	b.unit = UNITS[i]
	b:SetAttribute("unit", b.unit)
	b:SetAttribute("*type1", "target")
	b:SetAttribute("*type2", "togglemenu")
	b:RegisterForClicks("AnyDown") -- só um dos dois: este botão age em cada clique que recebe

	b.back = b:CreateTexture(nil, "BACKGROUND")
	b.back:SetAllPoints()
	b.health = CreateFrame("StatusBar", nil, b)
	b.health:SetPoint("TOPLEFT", 1, -1)
	b.health:SetPoint("BOTTOMRIGHT", -1, 1)
	b.health:SetClipsChildren(true)
	b.heal = Extension(b, false, 0.35, 1, 0.5, 0.55)
	b.eaten = Extension(b, true, 0.55, 0.05, 0.1, 0.8)
	b.calculator = CreateUnitHealPredictionCalculator()
	-- o escudo tem faixa própria no topo: aparece também com a vida cheia
	b.calculator:SetDamageAbsorbClampMode(Enum.UnitDamageAbsorbClampMode.MaximumHealth)
	b.shield = CreateFrame("StatusBar", nil, b)
	b.shield:SetPoint("TOPLEFT", 1, -1)
	b.shield:SetPoint("TOPRIGHT", -1, -1)
	b.shield:SetHeight(4)
	b.shield:SetFrameLevel(b:GetFrameLevel() + 4)
	b.shield:SetStatusBarTexture(WHITE)
	b.shield:SetStatusBarColor(0.75, 0.9, 1, 0.95)

	local labels = CreateFrame("Frame", nil, b)
	labels:SetAllPoints()
	labels:SetFrameLevel(b:GetFrameLevel() + 5)
	b.label = labels:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	b.label:SetPoint("TOPLEFT", 6, -7)
	b.label:SetJustifyH("LEFT")
	b.label:SetWordWrap(false)
	b.value = labels:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	b.value:SetPoint("BOTTOMRIGHT", -6, 5)
	b.mark = CreateFrame("Frame", nil, b)
	b.mark:SetAllPoints()
	b.mark:SetFrameLevel(b:GetFrameLevel() + 6)
	b.mark.lines = Edges(b.mark, 2)
	b.mark:SetAlpha(0)

	b:SetScript("OnEvent", function(self, event)
		if event == "UNIT_NAME_UPDATE" or event == "UNIT_CONNECTION" then UpdateUnit(self) else UpdateHealth(self) end
	end)
	for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED",
		"UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "UNIT_FLAGS", "UNIT_NAME_UPDATE", "UNIT_CONNECTION" }) do
		b:RegisterUnitEvent(event, b.unit)
	end
	b:HookScript("OnShow", UpdateUnit)
	Auras(b)
	ClickCastFrames = ClickCastFrames or {} -- lista que o Clique lê; o Click Casting do jogo não precisa dela
	ClickCastFrames[b] = true
	return b
end

--- Preenche os cinco quadros com exemplos.
local function Sample(b, i)
	local db = ns.db
	b.label:SetText(ns.T("Aliado ") .. i)
	Paint(b, i == 1 and (select(2, UnitClass("player"))) or ({ "WARRIOR", "MAGE", "DRUID", "PALADIN" })[i - 1])
	for bar, value in pairs({ [b.health] = 100 - i * 15, [b.heal] = 12, [b.shield] = i * 12, [b.eaten] = i == 3 and 15 or 0 }) do
		bar:SetMinMaxValues(0, 100)
		bar:SetValue(value)
	end
	b.value:SetText(db.healText ~= "none" and 100 - i * 15 .. "%" or "")
	b:SetAlpha(i == 4 and db.healFade / 100 or 1) -- o quarto está fora de alcance
end

--- Tamanho, aparência e ordem dos quadros (só fora de combate).
function M.Layout()
	if not anchor or InCombatLockdown() then return end
	local db = ns.db
	local width, height = db.healWidth, db.healHeight
	anchor:SetSize(width, height)
	anchor:ClearAllPoints()
	anchor:SetPoint("CENTER", UIParent, "CENTER", db.healX, db.healFrameY)
	local order = testing and UNITS or ns.modules.party.Units()
	local place, last = {}, #order
	for i, unit in ipairs(order) do place[unit] = i end
	local texture = ns.modules.media.Path(db.styleTexture) or WHITE
	local accent = ns.modules.style.Accent()
	for i, b in ipairs(buttons) do
		local index = place[b.unit]
		if not index then -- quem entrar no meio do combate aparece no fim
			last = last + 1
			index = last
		end
		b:SetSize(width, height)
		b:ClearAllPoints()
		if db.healSide then
			b:SetPoint("TOPLEFT", anchor, "TOPLEFT", (index - 1) * (width + db.healGap), 0)
		else
			b:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -(index - 1) * (height + db.healGap))
		end
		b.back:SetColorTexture(0.05, 0.06, 0.08, db.backOpacity / 100)
		b.health:SetStatusBarTexture(texture)
		local fill = b.health:GetStatusBarTexture()
		for _, bar in ipairs({ b.heal, b.eaten }) do
			bar:ClearAllPoints()
			bar:SetPoint("TOP" .. bar.side, fill, "TOPRIGHT")
			bar:SetPoint("BOTTOM" .. bar.side, fill, "BOTTOMRIGHT")
			bar:SetWidth(width - 2)
		end
		ns.modules.myframe.Outline(b, db.healStyle)
		b.label:SetWidth(width - 16 - db.healIcon * 1.2)
		b.label:SetFont(STANDARD_TEXT_FONT, db.fontSize, "OUTLINE")
		b.value:SetFont(STANDARD_TEXT_FONT, db.fontSize, "OUTLINE")
		for _, line in ipairs(b.mark.lines) do line:SetVertexColor(accent.r, accent.g, accent.b) end
		if testing then
			Sample(b, i)
		else
			b:SetAlpha(1)
			UpdateUnit(b)
		end
	end
	UpdateTarget()
	if changed then changed() end
end

--- Só para healer, a menos que você peça em qualquer função. Vale a função do grupo e, sem uma, a marcada no Group Finder.
local function Wanted()
	if not ns.Enabled("healframes") then return false end
	if ns.db.healAnySpec then return true end
	local role = UnitGroupRolesAssigned("player")
	if role ~= "NONE" then return role == "HEALER" end
	local roles = C_LFGListRoles.GetRoles()
	return roles and roles.healer and not roles.dps and not roles.tank or false
end

--- Decide o que aparece. Quem mostra e esconde é o jogo, então funciona também em combate.
function M.Refresh()
	if not anchor then return end
	if InCombatLockdown() then
		waiting = true
		return
	end
	waiting = false
	local wanted = Wanted()
	RegisterStateDriver(anchor, "visibility", testing and "show" or wanted and AWAY .. "hide; show" or "hide")
	for _, b in ipairs(buttons) do
		if testing then
			UnregisterUnitWatch(b)
			b:Show()
		else
			RegisterUnitWatch(b)
		end
	end
	local hide = wanted and ns.db.healHideGame
	if PartyFrame and (hide or gameHidden) then -- só mexe no do jogo se for preciso, e devolve
		gameHidden = hide
		RegisterStateDriver(PartyFrame, "visibility", hide and AWAY .. "show; hide" or "show")
	end
	M.Layout()
end

--- Mostra cinco quadros de exemplo; de novo, volta ao normal.
function M.Test()
	if not anchor then return end
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para testar os frames de cura.")) end
	testing = not testing
	M.Refresh()
end

--- Outra pessoa pode assumir o mesmo party1: relê tudo.
local function Regroup()
	for _, b in ipairs(buttons) do
		UpdateUnit(b)
		b.auras:Hide()
		b.auras:Show()
	end
	UpdateTarget()
	C_Timer.After(0, M.Refresh) -- depois de o jogo reordenar os dele
end

--- Quadro seguro só pode ser montado fora de combate.
local function Build()
	anchor = CreateFrame("Frame", "MVSMPVPHealAnchor", UIParent, "SecureFrameTemplate")
	for i = 1, #UNITS do buttons[i] = CreateButton(i) end
	if MiniAurasApi and MiniAurasApi.v1 and MiniAurasApi.v1.RegisterFrameProvider then
		MiniAurasApi.v1:RegisterFrameProvider({ Name = "MVSM UI", GetFrames = function() return buttons end,
			RegisterRefreshFrames = function(callback) changed = callback end })
	end
	C_Timer.NewTicker(0.2, UpdateRange)
	M.Refresh()
end

-- o primeiro quadro; os outros vêm abaixo ou ao lado
table.insert(ns.modules.unlock.ELEMENTS, { "Frames de cura", 150, 52, function() return ns.db.healX, ns.db.healFrameY end,
	function(x, y)
		ns.db.healX, ns.db.healFrameY = x, y
		M.Layout()
	end, { -330, 80 } })

--- Liga, desliga ou muda quem os vê, na hora.
function M.Apply()
	if started then M.Refresh() else M.Init() end
end

function M.Init()
	if started or not ns.Enabled("healframes") then return end
	started = true
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE",
		"PLAYER_SPECIALIZATION_CHANGED", "PLAYER_ROLES_ASSIGNED", "PLAYER_ENTERING_WORLD" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event)
		if not anchor then
			if event == "PLAYER_REGEN_ENABLED" then Build() end -- o /reload foi em combate
		elseif event == "PLAYER_REGEN_DISABLED" then
			if testing then M.Test() end -- chega antes do bloqueio de combate
		elseif event == "PLAYER_REGEN_ENABLED" then
			if waiting then M.Refresh() end
		elseif event == "PLAYER_TARGET_CHANGED" then
			UpdateTarget()
		elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "PLAYER_ROLES_ASSIGNED" then
			M.Refresh()
		else
			Regroup()
		end
	end)
	if not InCombatLockdown() then Build() end
end
