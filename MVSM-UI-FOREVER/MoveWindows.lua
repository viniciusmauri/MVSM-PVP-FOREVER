-- Move as janelas do jogo. Arraste por qualquer parte vazia da janela (a barra do título sempre serve),
-- Ctrl + roda do mouse muda o tamanho e Ctrl + clique direito devolve ao lugar e tamanho do jogo.
-- Os elementos fixos da tela (retratos, barras, minimapa) são do Modo de Edição e do Editar UI, não daqui.
-- Só chama funções do próprio quadro: nenhum campo do jogo é escrito e nada protegido é tocado em combate.
local _, ns = ...

local M = {}
ns.modules.move = M

M.MIN, M.MAX, M.STEP = 0.5, 1.6, 0.05

-- já têm lugar próprio no jogo: Modo de Edição, fila de avisos, ou arraste que o jogo já oferece
local SKIP = { LootFrame = true, BonusRollFrame = true, BNToastFrame = true, QueueStatusFrame = true, GhostFrame = true,
	TicketStatusFrame = true, QuickKeybindFrame = true, EditModeManagerFrame = true, EditModeSystemSettingsDialog = true,
	EditModeLayoutDialog = true, EditModeImportLayoutDialog = true, EditModeUnsavedChangesDialog = true,
	GroupLootFrame1 = true, GroupLootFrame2 = true, GroupLootFrame3 = true, GroupLootFrame4 = true,
	StaticPopup1 = true, StaticPopup2 = true, StaticPopup3 = true, StaticPopup4 = true }
-- bolsas separadas ficam empilhadas pelo jogo: mover uma arrastaria as outras
for i = 1, 13 do SKIP["ContainerFrame" .. i] = true end

local hooked = {} -- nome -> janela
local original = {} -- nome -> onde o jogo tinha posto
local session = {} -- lugares desta sessão, quando não é para guardar
local dragging, busy

--- Lugares guardados: { x, y, escala }, medidos do canto de cima à esquerda da tela.
local function Spots()
	return ns.db.moveSave and ns.db.moveSpots or session
end

local function Locked(frame)
	return InCombatLockdown() and frame:IsProtected()
end

--- Mapa em tela cheia e telas inteiras não têm para onde ir.
local function Full(frame)
	if frame.GetCanvasScale and frame.IsMaximized and frame:IsMaximized() then return true end
	return frame:GetWidth() * frame:GetScale() >= UIParent:GetWidth() * 0.98
end

--- Põe a janela no lugar guardado.
local function Place(name)
	local frame, spot = hooked[name], Spots()[name]
	if not spot or busy or dragging == frame or Locked(frame) or Full(frame) then return end
	busy = true
	if spot[3] and frame:GetScale() ~= spot[3] then frame:SetScale(spot[3]) end
	if spot[1] then
		local scale = frame:GetScale()
		frame:SetClampedToScreen(true) -- outra resolução não pode deixar a janela fora da tela
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", spot[1] / scale, spot[2] / scale)
	end
	busy = false
end

--- Guarda como o jogo deixou a janela, para poder voltar.
local function Remember(name)
	if original[name] then return end
	local frame = hooked[name]
	local old = { scale = frame:GetScale(), clamped = frame:IsClampedToScreen() }
	for i = 1, frame:GetNumPoints() do old[i] = { frame:GetPoint(i) } end
	original[name] = old
end

--- Lê onde a janela está agora.
local function Read(name)
	local frame = hooked[name]
	local left, top = frame:GetLeft(), frame:GetTop()
	if not left or issecretvalue(left) then return end
	local scale = frame:GetScale()
	local spots = Spots()
	spots[name] = spots[name] or {}
	spots[name][1], spots[name][2] = left * scale, top * scale - UIParent:GetHeight()
end

local events = CreateFrame("Frame")

local function Stop()
	local frame = dragging
	if not frame then return end
	dragging = nil
	frame:StopMovingOrSizing()
	frame:SetUserPlaced(false) -- quem guarda é o addon, não o arquivo de layout do jogo
	for name, window in pairs(hooked) do
		if window == frame then
			Read(name)
			Place(name)
		end
	end
end

local function Start(name)
	local frame = hooked[name]
	if dragging or Locked(frame) or Full(frame) or ns.db.moveShift and not IsShiftKeyDown() then return end
	Remember(name)
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	dragging = frame
	frame:StartMoving()
end

--- Devolve a janela ao lugar e tamanho do jogo.
function M.Reset(name)
	local frame, old = hooked[name], original[name]
	if frame and Locked(frame) then return end
	ns.db.moveSpots[name], session[name] = nil, nil
	if not frame or not old then return end
	busy = true
	frame:SetScale(old.scale)
	frame:SetClampedToScreen(old.clamped)
	if old[1] then
		frame:ClearAllPoints()
		for _, point in ipairs(old) do frame:SetPoint(unpack(point)) end
	end
	busy = false
	original[name] = nil
end

--- Devolve todas; as que estão fechadas voltam ao abrir.
function M.ResetAll()
	if InCombatLockdown() then return end
	local names = {}
	for name in pairs(ns.db.moveSpots) do names[name] = true end
	for name in pairs(session) do names[name] = true end
	for name in pairs(names) do M.Reset(name) end
end

--- Muda o tamanho sem tirar do lugar o canto de cima à esquerda.
function M.Scale(name, delta)
	local frame = hooked[name]
	-- o mapa do jogo erra a posição do mouse quando muda de tamanho
	if Locked(frame) or Full(frame) or frame.GetCanvasScale or dragging then return end
	Remember(name)
	Read(name)
	local spot = Spots()[name]
	if not spot then return end
	local scale = math.floor((frame:GetScale() + delta * M.STEP) / M.STEP + 0.5) * M.STEP
	spot[3] = math.min(M.MAX, math.max(M.MIN, scale))
	Place(name)
end

local function Hook(name, frame)
	if hooked[name] or SKIP[name] or type(frame) ~= "table" or not frame.HookScript or frame:IsForbidden() or Locked(frame) then return end
	if frame.DragBar or frame:GetScript("OnDragStart") then return end -- o jogo já deixa arrastar
	hooked[name] = frame
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	frame:HookScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then
			Start(name)
		elseif button == "RightButton" and IsControlKeyDown() then
			M.Reset(name)
		end
	end)
	frame:HookScript("OnMouseUp", function(_, button)
		if button == "LeftButton" and dragging == frame then Stop() end
	end)
	frame:HookScript("OnMouseWheel", function(_, delta)
		if IsControlKeyDown() then M.Scale(name, delta) end
	end)
	frame:HookScript("OnHide", function() if dragging == frame then Stop() end end)
	frame:HookScript("OnShow", function() Place(name) end)
	-- o jogo reposiciona e reescala as janelas ao abrir outra
	local function Again() Place(name) end
	hooksecurefunc(frame, "SetPoint", Again)
	hooksecurefunc(frame, "SetScale", Again)
	if frame:IsShown() then Place(name) end
end

--- Pega as janelas que já existem; as outras chegam com o addon delas.
local function Find()
	for _, entry in ipairs(ns.modules.windows.GROUPS) do
		for _, name in ipairs(entry[3]) do Hook(name, _G[name]) end
	end
	Hook("GameMenuFrame", GameMenuFrame)
end

function M.Init()
	if not ns.Enabled("move") then return end
	Find()
	events:RegisterEvent("ADDON_LOADED")
	events:RegisterEvent("PLAYER_REGEN_DISABLED")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			Stop() -- ainda dá para soltar: a trava do combate vem logo depois
			return
		end
		Find()
		if event == "PLAYER_REGEN_ENABLED" then
			for name, frame in pairs(hooked) do
				if frame:IsShown() then Place(name) end
			end
		end
	end)
	hooksecurefunc("ShowUIPanel", function(frame)
		if type(frame) ~= "table" or frame:IsForbidden() then return end
		local name = frame:GetName()
		if name and not hooked[name] and frame:IsShown() then Hook(name, frame) end
	end)
end
