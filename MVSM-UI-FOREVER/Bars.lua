-- Ajustes nas barras de habilidade do próprio jogo: visibilidade, opacidade e textos.
-- Posição, tamanho e número de linhas ficam com o Modo de Edição, que já faz isso sem taint.
local _, ns = ...

local M = {}
ns.modules.bars = M

-- frame da barra, prefixo dos botões, nome na janela
M.LIST = {
	{ "MainActionBar", "ActionButton", "Barra 1" },
	{ "MultiBarBottomLeft", "MultiBarBottomLeftButton", "Barra 2" },
	{ "MultiBarBottomRight", "MultiBarBottomRightButton", "Barra 3" },
	{ "MultiBarRight", "MultiBarRightButton", "Barra 4" },
	{ "MultiBarLeft", "MultiBarLeftButton", "Barra 5" },
	{ "MultiBar5", "MultiBar5Button", "Barra 6" },
	{ "MultiBar6", "MultiBar6Button", "Barra 7" },
	{ "MultiBar7", "MultiBar7Button", "Barra 8" },
	{ "PetActionBar", "PetActionButton", "Pet" },
	{ "StanceBar", "StanceButton", "Postura" },
}

local touched, textsTouched = {}, false
local labels, testUntil = {}, 0
local binding = false -- modo de atalhos aberto

--- Opacidade que a barra deve ter agora.
local function Alpha(bar, mode)
	if mode == "hidden" then return 0 end
	if mode == "mouse" and not bar:IsMouseOver() and not (ns.db.barCombat and UnitAffectingCombat("player")) then
		return 0
	end
	return ns.db.barAlpha
end

--- Aplica visibilidade e opacidade. Barra no padrão não é tocada, para não brigar com o jogo.
local function Update()
	if binding or GetTime() < testUntil then return end
	for _, entry in ipairs(M.LIST) do
		local bar = _G[entry[1]]
		if bar then
			local mode = ns.db.barModes[entry[1]] or "show"
			if mode ~= "show" or ns.db.barAlpha < 1 then
				bar:SetAlpha(Alpha(bar, mode))
				touched[bar] = true
			elseif touched[bar] then
				bar:SetAlpha(1)
				touched[bar] = nil
			end
		end
	end
end

--- Esconde ou devolve o texto das teclas e o nome das macros.
function M.UpdateTexts()
	if not (textsTouched or ns.db.hideHotkeys or ns.db.hideNames) then return end
	textsTouched = true
	for _, entry in ipairs(M.LIST) do
		for i = 1, 12 do
			local button = _G[entry[2] .. i]
			if button then
				if button.HotKey then button.HotKey:SetAlpha(ns.db.hideHotkeys and 0 or 1) end
				if button.Name then button.Name:SetAlpha(ns.db.hideNames and 0 or 1) end
			end
		end
	end
end

--- Mostra todas as barras por alguns segundos, com o nome e o modo de cada uma por cima.
function M.Test()
	local MODES = { show = ns.T("Visível"), mouse = ns.T("Só no mouse"), hidden = ns.T("Invisível") }
	testUntil = GetTime() + 5
	for _, entry in ipairs(M.LIST) do
		local bar = _G[entry[1]]
		if bar and bar:IsVisible() then
			local label = labels[bar]
			if not label then
				label = CreateFrame("Frame", nil, UIParent)
				label:SetFrameStrata("FULLSCREEN_DIALOG")
				label:SetSize(1, 1)
				label:SetPoint("CENTER", bar)
				label.text = label:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
				label.text:SetPoint("CENTER")
				labels[bar] = label
			end
			label.text:SetText(ns.T(entry[3]) .. ": " .. MODES[ns.db.barModes[entry[1]] or "show"])
			label:Show()
			bar:SetAlpha(1)
		end
	end
	C_Timer.After(5.1, function()
		if GetTime() < testUntil then return end
		for _, label in pairs(labels) do label:Hide() end
		if ns.Enabled("bars") then Update() end
	end)
end

--- Apaga a moldura do jogo num botão e deixa os realces quadrados, com o de ligado na cor de destaque.
local function Bare(button)
	for _, part in ipairs({ "NormalTexture", "SlotArt", "SlotBackground" }) do
		if button[part] then button[part]:SetAlpha(0) end
	end
	local c = ns.modules.style.Accent()
	for part, color in pairs({ PushedTexture = { 1, 1, 1, 0.25 }, HighlightTexture = { 1, 1, 1, 0.2 },
		CheckedTexture = { c.r, c.g, c.b, 0.4 } }) do
		if button[part] then
			button[part]:SetColorTexture(unpack(color))
			button[part]:SetAllPoints(button.icon)
		end
	end
end

--- Visual moderno: ícone quadrado sobre fundo escuro que sobra 1 pixel em volta. Só textura, nada protegido.
local function Skin()
	for _, entry in ipairs(M.LIST) do
		for i = 1, 12 do
			local button = _G[entry[2] .. i]
			if button and button.icon then
				if button.IconMask then button.icon:RemoveMaskTexture(button.IconMask) end
				button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				local back = button:CreateTexture(nil, "BACKGROUND", nil, -8)
				back:SetPoint("TOPLEFT", -1, 1)
				back:SetPoint("BOTTOMRIGHT", 1, -1)
				back:SetColorTexture(0.04, 0.04, 0.045, 0.9)
				Bare(button)
				-- o jogo repõe a arte quando a barra muda no Modo de Edição
				if button.UpdateButtonArt then hooksecurefunc(button, "UpdateButtonArt", Bare) end
			end
		end
	end
	local main = MainActionBar
	if not main then return end
	for _, art in ipairs({ "BorderArt", "EndCaps" }) do
		if main[art] then main[art]:SetAlpha(0) end
	end
	local function Dividers()
		for _, pool in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
			if main[pool] then
				for divider in main[pool]:EnumerateActive() do divider:SetAlpha(0) end
			end
		end
	end
	Dividers()
	if main.UpdateDividers then hooksecurefunc(main, "UpdateDividers", Dividers) end
end

-- Modo de atalhos: uma capa nossa sobre cada botão recebe a tecla. O modo do próprio jogo não serve aberto por addon:
-- deixa as barras sujas (bloqueio em combate), não mostra os botões vazios e abre as Opções ao fechar.
local keys -- janela do modo
local covers = {}

--- Troca a primeira tecla de um botão; sem tecla nova, só tira. A segunda, se houver, continua.
-- Devolve se deu certo e a ação que perdeu a tecla.
function M.Bind(command, key)
	local context = C_KeyBindings.GetBindingContextForAction(command)
	local first, second = GetBindingKey(command, nil, context)
	local owner = key and GetBindingAction(key, nil, context) or ""
	if first then SetBinding(first, nil, context) end
	if second then SetBinding(second, nil, context) end
	local ok = not key or SetBinding(key, command, context)
	if not ok and first then SetBinding(first, command, context) end
	if second and second ~= key then SetBinding(second, command, context) end
	return ok, ok and owner ~= "" and owner ~= command and owner or nil
end

--- Tecla escrita em cada capa e, na capa sob o mouse, fundo na cor de destaque.
local function PaintCovers()
	local c = ns.modules.style.Accent()
	for _, cover in ipairs(covers) do
		local key = GetBindingKey(cover.command)
		cover.text:SetText(key and GetBindingText(key, 1) or "")
		if cover.over then cover.back:SetColorTexture(c.r, c.g, c.b, 0.6) else cover.back:SetColorTexture(0, 0, 0, 0.6) end
	end
end

--- Tecla, botão do mouse ou roda sobre uma capa.
local function Press(cover, input)
	local key = GetConvertedKeyOrButton(input)
	if IsKeyPressIgnoredForBinding(key) then return end -- só Shift, Ctrl ou Alt, ou os dois cliques comuns
	local name = GetBindingName(cover.command)
	if key == "ESCAPE" then
		M.Bind(cover.command)
		keys.status:SetText(ns.T("%s ficou sem tecla."):format(name))
	else
		local chord = CreateKeyChordStringUsingMetaKeyState(key)
		local ok, lost = M.Bind(cover.command, chord)
		local text = GetBindingText(chord)
		if not ok then
			keys.status:SetText(ns.T("O jogo não aceita %s aqui."):format(text))
		elseif lost then
			keys.status:SetText(ns.T("%s: %s. Essa tecla era de %s."):format(name, text, GetBindingName(lost)))
		else
			keys.status:SetText(("%s: %s"):format(name, text))
		end
	end
	PaintCovers()
end

local function Cover(button)
	local cover = CreateFrame("Frame", nil, keys)
	cover:SetFrameStrata("FULLSCREEN")
	cover:SetAllPoints(button)
	cover.button, cover.command = button, button.commandName
	local parts, c = ns.modules.style.Box(cover, 0, 0, 0, 0), ns.modules.style.Accent()
	for i = 2, #parts do parts[i]:SetColorTexture(c.r, c.g, c.b, 1) end
	cover.back = parts[1]
	cover.text = cover:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	cover.text:SetPoint("CENTER")
	ns.Font(cover.text)
	cover:EnableMouse(true)
	cover:EnableMouseWheel(true)
	cover:SetScript("OnEnter", function()
		cover.over = true
		cover:EnableKeyboard(true)
		keys.status:SetText(GetBindingName(cover.command))
		PaintCovers()
	end)
	cover:SetScript("OnLeave", function()
		cover.over = false
		cover:EnableKeyboard(false)
		PaintCovers()
	end)
	cover:SetScript("OnKeyDown", Press)
	cover:SetScript("OnMouseDown", Press)
	cover:SetScript("OnMouseWheel", function(_, delta) Press(cover, delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
	cover:EnableKeyboard(false)
	return cover
end

--- Fecha o modo: grava as teclas novas ou volta às que estavam salvas.
local function CloseKeys(save)
	if not binding then return end
	binding = false
	if save then SaveBindings(GetCurrentBindingSet()) else LoadBindings(GetCurrentBindingSet()) end
	keys:Hide()
end

local function BuildKeys()
	local T, style = ns.T, ns.modules.style
	keys = CreateFrame("Frame", "MVSMPVPKeys", UIParent)
	keys:SetSize(520, 128)
	keys:SetFrameStrata("FULLSCREEN_DIALOG")
	style.Box(keys, 0, 0, 0, 0, 0.06, 0.06, 0.065, 0.97)
	local function Line(font, y)
		local text = keys:CreateFontString(nil, "OVERLAY", font)
		text:SetPoint("TOP", 0, y)
		text:SetWidth(490)
		ns.Font(text)
		return text
	end
	ns.ClassText(Line("GameFontNormalLarge", -12)):SetText(T("Atalhos das barras"))
	Line("GameFontHighlight", -36):SetText(T("Passe o mouse num botão da barra e aperte a tecla. Esc tira a tecla."))
	keys.status = Line("GameFontNormal", -58)
	keys.set = Line("GameFontDisableSmall", -76)
	for i, entry in ipairs({ { "Salvar", true }, { "Cancelar", false } }) do
		local button = ns.Flat(CreateFrame("Button", nil, keys, "UIPanelButtonTemplate"), "button")
		button:SetSize(150, 24)
		button:SetPoint("BOTTOM", i == 1 and -80 or 80, 8)
		button:SetText(T(entry[1]))
		button:SetScript("OnClick", function()
			CloseKeys(entry[2])
			ns.modules.options.Open("bars")
		end)
	end
	keys:RegisterEvent("PLAYER_REGEN_DISABLED")
	keys:SetScript("OnEvent", function() CloseKeys(true) end) -- entrou em combate: o que já foi posto fica
	keys:SetScript("OnHide", function() CloseKeys(false) end) -- Esc fora de um botão, como no jogo
	table.insert(UISpecialFrames, "MVSMPVPKeys")
	ns.modules.own.Add(keys, { lock = { -8, -8 }, home = function() keys:SetPoint("TOP", 0, -120) end })
end

--- Liga o modo de atalhos: capas sobre todos os botões à mostra, inclusive os vazios. Devolve true se abriu.
function M.Keys()
	if InCombatLockdown() then
		ns.Print(ns.T("saia do combate para editar."))
		return
	end
	if not keys then BuildKeys() end
	binding = true -- segura todas as barras visíveis enquanto o modo está aberto
	for _, entry in ipairs(M.LIST) do
		local bar = _G[entry[1]]
		if bar and bar:IsVisible() then
			if touched[bar] then bar:SetAlpha(1) end
			for i = 1, 12 do
				local button = _G[entry[2] .. i]
				if button and button.commandName and not covers[button] then
					covers[button] = Cover(button)
					covers[#covers + 1] = covers[button]
				end
			end
		end
	end
	for _, cover in ipairs(covers) do
		-- o jogo esconde o botão vazio, mas o lugar dele continua marcado pela caixa em volta
		local slot = cover.button.container or cover.button
		cover:SetShown(slot:IsVisible())
		cover.over = false
		cover:EnableKeyboard(false)
	end
	keys.status:SetText("")
	keys.set:SetText(GetCurrentBindingSet() == Enum.BindingSet.Character and ns.T("Valem só para este personagem.")
		or ns.T("Valem para todos os personagens. Para separar: Esc > Opções > %s."):format(SETTINGS_KEYBINDINGS_LABEL))
	PaintCovers()
	keys:Show()
	return true
end

--- Começa a acompanhar as barras.
local NUMBERS = "countdownForCooldowns" -- opção do jogo: Options > Action Bars > Show Numbers for Cooldowns

--- Liga os segundos do cooldown que o próprio jogo escreve nos botões, uma vez só: quem desligar depois fica desligado.
local function CooldownNumbers()
	local value, _, _, perCharacter = C_CVar.GetCVarInfo(NUMBERS)
	local owner = perCharacter and ns.modules.settings.Me() or "all" -- uma vez onde o jogo guarda a opção
	if value == nil or ns.db.cooldownNumbers[owner] or InCombatLockdown() then return end
	if value ~= "1" then C_CVar.SetCVar(NUMBERS, "1") end
	ns.db.cooldownNumbers[owner] = true
end

function M.Init()
	CooldownNumbers()
	if not ns.Enabled("bars") then return end
	if ns.db.barSkin then Skin() end
	C_Timer.NewTicker(0.1, Update)
	M.UpdateTexts()
end
