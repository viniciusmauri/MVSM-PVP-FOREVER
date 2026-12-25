-- Ícone do addon no minimapa e, como o MBB, uma bolsa que junta os botões de minimapa dos outros addons.
local _, ns = ...

local M = {}
ns.modules.minimap = M

-- Botões do próprio jogo, que ficam onde estão.
local BLIZZARD = { "Minimap", "MiniMap", "QueueStatus", "ExpansionLandingPage", "GameTime", "AddonCompartment", "TimeManager" }
local CELL = 36

local icon, bag
local collected, seen = {}, {}

--- Põe o ícone na borda do minimapa, no ângulo salvo.
local function Place()
	local angle = math.rad(ns.db.minimapAngle)
	local radius = Minimap:GetWidth() / 2 + 8
	icon:ClearAllPoints()
	icon:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

--- Acompanha o mouse enquanto o ícone é arrastado.
local function Drag()
	local x, y = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	local cx, cy = Minimap:GetCenter()
	ns.db.minimapAngle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
	Place()
end

--- Diz se o filho do minimapa é um botão de addon.
local function IsAddonButton(frame)
	local name = frame:GetName()
	if not name or frame == icon or frame:GetObjectType() ~= "Button" then return false end
	if name:find("^LibDBIcon10_") then return true end
	for _, prefix in ipairs(BLIZZARD) do
		if name:find("^" .. prefix) then return false end
	end
	return frame:GetWidth() <= 40
end

--- Move para a bolsa os botões que ainda estão no minimapa e os arruma em grade.
local function Collect()
	for _, child in ipairs({ Minimap:GetChildren() }) do
		if not seen[child] and IsAddonButton(child) then
			seen[child] = true
			collected[#collected + 1] = child
			child:SetParent(bag)
			child:SetScript("OnDragStart", nil) -- arrastar devolveria o botão ao minimapa
		end
	end
	local shown, perRow = 0, ns.db.bagRow
	for _, button in ipairs(collected) do
		if button:IsShown() then
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", bag, "TOPLEFT", 8 + (shown % perRow) * CELL, -26 - math.floor(shown / perRow) * CELL)
			shown = shown + 1
		end
	end
	bag:SetSize(16 + math.max(1, math.min(shown, perRow)) * CELL, 34 + math.max(1, math.ceil(shown / perRow)) * CELL) -- 18 a mais: a faixa do cadeado
end

--- Abre ou fecha a bolsa.
function M.ToggleBag()
	if not bag then
		ns.Print(ns.T("a bolsa está desligada (ou o MBB está ativo). Ligue e use Aplicar (recarregar)."))
		return
	end
	Collect()
	if #collected == 0 then ns.Print(ns.T("nenhum botão de outro addon no minimapa: a bolsa está vazia.")) end
	bag:SetShown(not bag:IsShown())
end

--- Devolve o ícone à posição original.
function M.Reset()
	ns.db.minimapAngle = 200
	if icon then Place() end
end

--- Cria o ícone e, se ligada, a bolsa.
function M.Init()
	if ns.db.minimap then
		icon = CreateFrame("Button", "MVSMPVPMinimapButton", Minimap)
		icon:SetSize(36, 36)
		icon:SetFrameStrata("MEDIUM")
		icon:SetFrameLevel(8)
		local logo = icon:CreateTexture(nil, "ARTWORK")
		logo:SetTexture("Interface\\AddOns\\MVSM-UI-FOREVER\\Logo.tga")
		logo:SetAllPoints()
		icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		icon:RegisterForDrag("LeftButton")
		icon:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", Drag) end)
		icon:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
		icon:SetScript("OnClick", function(_, mouse)
			if mouse == "RightButton" and bag then M.ToggleBag() else ns.modules.install.Main() end
		end)
		icon:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:AddLine("MVSM UI")
			GameTooltip:AddLine(ns.T("Clique: abrir o addon"), 1, 1, 1)
			if bag then GameTooltip:AddLine(ns.T("Botão direito: botões dos addons"), 1, 1, 1) end
			GameTooltip:Show()
		end)
		icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
		Place()
	end
	-- Sem o ícone não há como abrir a bolsa, então os botões ficam no minimapa.
	if not (icon and ns.Enabled("bag")) then return end
	bag = CreateFrame("Frame", "MVSMPVPBag", UIParent)
	bag:SetFrameStrata("FULLSCREEN_DIALOG")
	local back = bag:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0.07, 0.08, 0.1, 0.95)
	bag:Hide()
	table.insert(UISpecialFrames, "MVSMPVPBag")
	ns.modules.own.Add(bag, { lock = { -8, -4 }, home = function() bag:SetPoint("TOPRIGHT", icon, "BOTTOMLEFT", 0, 0) end })
	-- Os outros addons criam os botões no login: espera um pouco antes de juntar.
	C_Timer.After(3, Collect)
end
