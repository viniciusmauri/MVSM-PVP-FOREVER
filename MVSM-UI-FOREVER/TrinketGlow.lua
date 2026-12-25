-- Brilho no botão da barra quando o trinket está pronto, na ideia do MiniTrinketGlow.
local _, ns = ...

local M = {}
ns.modules.trinketglow = M

local PREFIXES = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
	"MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }
local SLOTS = { 13, 14 }

local found -- botão -> espaço do trinket; nil quando as barras mudaram
local glows = setmetatable({}, { __mode = "k" })

--- Espaço (13 ou 14) usado por um texto de macro ("/use 13", "/usar [combat] 14").
function M.MacroSlot(body)
	for line in (body or ""):lower():gmatch("[^\r\n]+") do
		local args = line:match("^%s*/use%s+(.*)") or line:match("^%s*/usar%s+(.*)")
		for _, slot in ipairs(SLOTS) do
			if args and args:match("%f[%w]" .. slot .. "%f[%W]") then return slot end
		end
	end
end

--- Qual trinket um espaço de ação usa, se usar.
local function ActionSlot(action)
	local kind, id = GetActionInfo(action)
	if kind == "item" then
		for _, slot in ipairs(SLOTS) do
			if id == GetInventoryItemID("player", slot) then return slot end
		end
	elseif kind == "macro" then
		local index = GetMacroIndexByName(GetActionText(action) or "")
		if index and index > 0 then return M.MacroSlot((select(3, GetMacroInfo(index)))) end
	end
end

--- Pronto para usar. Se o jogo esconder o tempo, não acende.
local function Ready(slot)
	local start, duration, enable = GetInventoryItemCooldown("player", slot)
	if issecretvalue and (issecretvalue(start) or issecretvalue(duration) or issecretvalue(enable)) then return false end
	return enable == 1 and start == 0 and duration == 0
end

local function Glow(button)
	local glow = glows[button]
	if not glow then
		glow = button:CreateTexture(nil, "OVERLAY", nil, 7)
		glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		glow:SetBlendMode("ADD")
		glow:SetVertexColor(1, 0.82, 0.2)
		glow:SetPoint("CENTER")
		local pulse = glow:CreateAnimationGroup()
		pulse:SetLooping("BOUNCE")
		local fade = pulse:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0.35)
		fade:SetDuration(0.6)
		pulse:Play()
		glows[button] = glow
	end
	glow:SetSize(button:GetWidth() * 1.8, button:GetHeight() * 1.8)
	return glow
end

function M.Update()
	if not found then
		found = {}
		for _, prefix in ipairs(PREFIXES) do
			for i = 1, 12 do
				local button = _G[prefix .. i]
				local slot = button and button.action and ActionSlot(button.action)
				if slot then found[button] = slot end
			end
		end
	end
	local on = ns.Enabled("trinketglow") and (not ns.db.trinketGlowCombat or UnitAffectingCombat("player"))
	for button, glow in pairs(glows) do
		if not found[button] then glow:Hide() end
	end
	for button, slot in pairs(found) do
		if on and Ready(slot) then Glow(button):Show() elseif glows[button] then glows[button]:Hide() end
	end
end

--- As barras ou o equipamento mudaram: procura de novo na próxima passada.
local function Reset()
	found = nil
end

function M.Init()
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
		"UPDATE_BONUS_ACTIONBAR", "UPDATE_MACROS", "PLAYER_SPECIALIZATION_CHANGED" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", Reset)
	C_Timer.NewTicker(0.25, M.Update)
end
