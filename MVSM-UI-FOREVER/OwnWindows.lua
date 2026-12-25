-- Janelas que o addon abre: arraste para qualquer lugar, com um cadeado para travar cada uma.
-- O lugar é guardado a partir do centro da tela. Janelas que também estão no Editar UI usam a mesma posição dele.
-- As janelas do jogo são do MoveWindows.lua.
local _, ns = ...

local M = {}
ns.modules.own = M

local windows = {} -- janela -> opções
local dragging

--- Chave do lugar guardado; nil quando a posição é a do Editar UI.
local function Key(window)
	local options = windows[window]
	local docked = options.dock and options.dock()
	if options.x and not docked then return end
	return window:GetName() .. (docked and "Dock" or "")
end

--- Um botão protegido de outro addon na bolsa do minimapa trava a bolsa em combate.
local function Held(window)
	local options = windows[window]
	return options.fixed and options.fixed() or InCombatLockdown() and window:IsProtected()
end

--- Põe a janela no lugar guardado ou, sem um, no lugar de costume.
function M.Place(window)
	local options = windows[window]
	if dragging == window or Held(window) then return end
	local key = Key(window)
	local spot = key and ns.db.windowSpots[key]
	window:ClearAllPoints()
	if key and not spot then
		options.home(window)
	else
		local x, y = spot and spot[1] or ns.db[options.x], spot and spot[2] or ns.db[options.y]
		-- pelo topo: a janela que muda de altura cresce para baixo, sem tirar o título do lugar
		local ratio = window:GetEffectiveScale() / UIParent:GetEffectiveScale()
		window:SetPoint("TOP", UIParent, "CENTER", x / ratio, (y + (options.half or 0)) / ratio)
	end
	if options.after then options.after() end
end

--- Devolve a janela ao lugar de costume.
function M.Reset(window)
	local options, key = windows[window], Key(window)
	if key then
		ns.db.windowSpots[key] = nil
	else
		ns.db[options.x], ns.db[options.y] = options.start[1], options.start[2]
	end
	M.Place(window)
end

--- Esquece os lugares das janelas que não estão no Editar UI, que tem o próprio botão para isso.
function M.ResetAll()
	wipe(ns.db.windowSpots)
	for window in pairs(windows) do M.Place(window) end
end

local function Drag(window)
	if dragging or ns.db.windowLocks[window:GetName()] or Held(window) then return end
	dragging = window
	window:StartMoving()
end

local function Drop(window)
	if dragging ~= window then return end
	dragging = nil
	window:StopMovingOrSizing()
	local options, key = windows[window], Key(window)
	local x, top = window:GetCenter(), window:GetTop()
	if x and top then
		local ratio = window:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local cx, cy = UIParent:GetCenter()
		x = math.floor(x * ratio - cx + 0.5)
		local y = math.floor(top * ratio - cy - (options.half or 0) + 0.5)
		if key then
			ns.db.windowSpots[key] = { x, y }
		else
			ns.db[options.x], ns.db[options.y] = x, y
		end
	end
	M.Place(window)
end

--- Arrastar por esta parte move a janela (linhas e abas cobrem o fundo dela). O clique continua valendo.
function M.Grip(frame, window)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function() Drag(window) end)
	frame:SetScript("OnDragStop", function() Drop(window) end)
end

--- Cadeado desenhado com linhas: aberto, o arco sobe e só um lado encosta no corpo.
local function Lock(window, x, y)
	local lock = CreateFrame("Button", nil, window)
	lock:SetSize(20, 20)
	lock:SetPoint("TOPRIGHT", x, y)
	local parts = {}
	for i = 1, 4 do parts[i] = lock:CreateTexture(nil, "ARTWORK") end
	local body, left, right, top = unpack(parts)
	body:SetSize(12, 8)
	body:SetPoint("BOTTOM", 0, 3)
	left:SetPoint("BOTTOMLEFT", body, "TOPLEFT", 2, 0)
	right:SetPoint("TOPRIGHT", top, "TOPRIGHT")
	top:SetPoint("TOPLEFT", left, "TOPLEFT")
	top:SetSize(8, 2)

	local function Paint(hover)
		local locked = ns.db.windowLocks[window:GetName()]
		left:SetSize(2, locked and 5 or 7)
		right:SetSize(2, locked and 5 or 4)
		local r, g, b = 0.6, 0.6, 0.6
		if locked then r, g, b = ns.modules.style.Light() end
		if hover then r, g, b = 1, 1, 1 end
		for _, part in ipairs(parts) do part:SetColorTexture(r, g, b) end
	end
	local function Enter()
		local locked = ns.db.windowLocks[window:GetName()]
		Paint(true)
		GameTooltip:SetOwner(lock, "ANCHOR_TOP")
		GameTooltip:SetText(ns.T(locked and "Janela travada" or "Janela solta"))
		GameTooltip:AddLine(ns.T(locked and "Clique para destravar e poder mover." or "Arraste para mover. Clique para travar no lugar."), 0.6, 0.6, 0.6, true)
		GameTooltip:AddLine(ns.T("Ctrl + clique direito: volta ao lugar inicial."), 0.6, 0.6, 0.6, true)
		GameTooltip:Show()
	end
	lock:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	lock:SetScript("OnClick", function(_, button)
		if button == "RightButton" then
			if IsControlKeyDown() then M.Reset(window) end
			return
		end
		local name = window:GetName()
		ns.db.windowLocks[name] = not ns.db.windowLocks[name] or nil
		Enter()
	end)
	lock:SetScript("OnEnter", Enter)
	lock:SetScript("OnLeave", function()
		Paint()
		GameTooltip:Hide()
	end)
	Paint()
	return lock
end

--- Torna uma janela móvel. Chame depois de definir o OnHide dela. Opções:
-- lock = { x, y } do cadeado, a partir do canto de cima à direita
-- home = função que põe a janela no lugar de costume
-- x, y, start, half = chaves da posição no Editar UI, valor inicial e metade da altura da caixa de lá
-- dock = função: a janela está encostada numa do jogo (guarda outro lugar, separado do solto)
-- fixed = função: agora ela não pode sair do lugar; after = função chamada depois de posicionar
function M.Add(window, options)
	windows[window] = options
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:SetDontSavePosition(true) -- quem guarda o lugar é o addon
	M.Grip(window, window)
	window:HookScript("OnHide", function() Drop(window) end)
	window.lock = Lock(window, options.lock[1], options.lock[2])
	M.Place(window)
end
