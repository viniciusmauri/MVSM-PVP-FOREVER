-- Barras de cast do grupo e do pet, na ideia do BetterBlizzFrames. O desenho de uma barra de cast
-- Nome, ícone e duração podem ser secretos e vão direto para a tela.
local _, ns = ...

local M = {}
ns.modules.castbars = M

local UNITS = { "party1", "party2", "pet" }
local bars, anchor = {}, nil

--- Mostra ou esconde a barra conforme o que a unidade está conjurando.
function M.Show(cast, unit, on)
	local name, _, icon = UnitCastingInfo(unit)
	local duration = UnitCastingDuration(unit)
	local direction = Enum.StatusBarTimerDirection.ElapsedTime
	if not duration then
		name, _, icon = UnitChannelInfo(unit)
		duration = UnitChannelDuration(unit)
		direction = Enum.StatusBarTimerDirection.RemainingTime
	end
	if not duration or not on then
		cast:Hide()
		return
	end
	cast:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, direction)
	cast.text:SetText(name)
	if cast.icon then cast.icon:SetTexture(icon) end
	cast:Show()
end

local function Update(unit)
	local bar = bars[unit]
	M.Show(bar, unit, ns.db.gfPartyCast)
	bar.who:SetText(UnitName(unit))
end

function M.Move()
	if not anchor then return end
	anchor:ClearAllPoints()
	anchor:SetPoint("CENTER", UIParent, "CENTER", ns.db.castX, ns.db.castY)
end

local function Create()
	anchor = CreateFrame("Frame", nil, UIParent)
	anchor:SetSize(190, 70)
	for i, unit in ipairs(UNITS) do
		local bar = CreateFrame("StatusBar", nil, anchor)
		bar:SetSize(160, 16)
		bar:SetPoint("TOPRIGHT", 0, -(i - 1) * 26)
		bar:SetStatusBarTexture(ns.modules.media.Path(ns.db.styleTexture) or "Interface\\TargetingFrame\\UI-StatusBar")
		bar:SetStatusBarColor(1, 0.7, 0)
		local shade = bar:CreateTexture(nil, "BACKGROUND")
		shade:SetAllPoints()
		shade:SetColorTexture(0, 0, 0, 0.6)
		bar.icon = bar:CreateTexture(nil, "ARTWORK")
		bar.icon:SetSize(18, 18)
		bar.icon:SetPoint("RIGHT", bar, "LEFT", -4, 0)
		bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		bar.text:SetPoint("CENTER")
		bar.who = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		bar.who:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 1)
		bar:Hide()
		bars[unit] = bar
	end
end

--- Barras de exemplo, para ver onde ficam.
function M.Test()
	for unit, bar in pairs(bars) do
		bar:SetMinMaxValues(0, 100)
		bar:SetValue(60)
		bar.text:SetText(ns.T("Cast de exemplo"))
		bar.who:SetText(unit)
		bar:Show()
	end
	C_Timer.After(6, M.Refresh)
end

function M.Refresh()
	for _, unit in ipairs(UNITS) do Update(unit) end
end

local EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE",
	"UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_STOP", "UNIT_SPELLCAST_EMPOWER_UPDATE" }

function M.Init()
	Create()
	M.Move()
	table.insert(ns.modules.unlock.ELEMENTS, { "Cast do grupo e do pet", 190, 70, function() return ns.db.castX, ns.db.castY end,
		function(x, y) ns.db.castX, ns.db.castY = x, y M.Move() end, { -330, -130 } })
	-- um quadro por unidade: RegisterUnitEvent não aceita a lista toda
	for _, unit in ipairs(UNITS) do
		local f = CreateFrame("Frame")
		for _, event in ipairs(EVENTS) do f:RegisterUnitEvent(event, unit) end
		f:SetScript("OnEvent", function() Update(unit) end)
	end
	local roster = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "UNIT_PET" }) do roster:RegisterEvent(event) end
	roster:SetScript("OnEvent", M.Refresh)
	M.Refresh()
end
