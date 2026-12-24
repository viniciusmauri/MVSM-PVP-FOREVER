-- Texto na tela quando o healer do grupo está fora de alcance, só na arena e só se você não for o healer.
-- Mensagem, tamanho, altura e cor são escolhidos na aba Healer.
local _, ns = ...

local M = {}
ns.modules.healer = M

M.COLORS = { { 1, 0.2, 0.2 }, { 1, 0.6, 0.1 }, { 1, 0.95, 0.2 }, { 0.3, 1, 0.3 }, { 1, 1, 1 } }

local warning, text
local testUntil = 0

--- Acha o healer do grupo de arena.
local function FindHealer()
	for i = 1, GetNumGroupMembers() - 1 do
		local unit = "party" .. i
		if UnitGroupRolesAssigned(unit) == "HEALER" then return unit end
	end
end

--- Cria o aviso uma vez, acima da janela do addon para o teste aparecer.
local function Create()
	if warning then return end
	warning = CreateFrame("Frame", nil, UIParent)
	warning:SetSize(1, 1)
	warning:SetFrameStrata("FULLSCREEN_DIALOG")
	text = warning:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	text:SetPoint("CENTER")
	warning:Hide()
end

--- Aplica a mensagem e a aparência escolhidas.
function M.Style()
	if not warning then return end
	local db = ns.db
	warning:ClearAllPoints()
	warning:SetPoint("CENTER", UIParent, "CENTER", db.healerX, db.healerY)
	text:SetFont(STANDARD_TEXT_FONT, db.healerSize, "OUTLINE")
	local color = M.COLORS[db.healerColor] or M.COLORS[1]
	text:SetTextColor(color[1], color[2], color[3])
	text:SetText(db.healerText ~= "" and db.healerText or ns.T("HEALER FORA DE ALCANCE"))
end

--- Atualiza o aviso. O valor de UnitInRange pode ser secreto, então só é repassado, nunca testado.
local function Update()
	if GetTime() < testUntil then return end
	local _, instanceType = IsInInstance()
	local healer = ns.Enabled("healer") and instanceType == "arena"
		and UnitGroupRolesAssigned("player") ~= "HEALER" and FindHealer()
	if not healer then
		warning:Hide()
		return
	end
	local inRange = UnitInRange(healer)
	warning:Show()
	warning:SetAlphaFromBoolean(inRange, 0, 1)
end

--- Mostra a mensagem configurada por alguns segundos, em qualquer lugar.
function M.Test()
	Create()
	M.Style()
	testUntil = GetTime() + 4
	warning:SetAlpha(1)
	warning:Show()
	C_Timer.After(4.1, Update)
end

--- Cria o aviso e checa o alcance algumas vezes por segundo.
function M.Init()
	if not ns.Enabled("healer") then return end
	Create()
	M.Style()
	C_Timer.NewTicker(0.3, Update)
end
