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
	if GetTime() < testUntil then return end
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

--- Começa a acompanhar as barras.
function M.Init()
	if not ns.Enabled("bars") then return end
	C_Timer.NewTicker(0.1, Update)
	M.UpdateTexts()
end
