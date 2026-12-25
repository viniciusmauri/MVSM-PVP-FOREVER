-- Fila de PvP: tempo de espera na tela e contagem para aceitar a partida.
-- O relógio só existe enquanto há fila.
local _, ns = ...

local M = {}
ns.modules.queue = M

local wait, pop, ticker, testUntil
local warned = {}

--- Segundos em "m:ss".
function M.Clock(seconds)
	seconds = math.max(0, math.floor(seconds + 0.5))
	return ("%d:%02d"):format(seconds / 60, seconds % 60)
end

--- Texto simples com contorno, na posição salva pelo Editar UI.
local function Create()
	if wait then return end
	wait = CreateFrame("Frame", "MVSMPVPQueue", UIParent)
	wait:SetSize(220, 30)
	wait.text = wait:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	wait.text:SetPoint("CENTER")
	ns.Font(wait.text, 13)
	pop = CreateFrame("Frame", nil, UIParent)
	pop:SetSize(220, 40)
	pop:SetFrameStrata("DIALOG")
	pop.text = pop:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	pop.text:SetPoint("CENTER")
	ns.Font(pop.text, 26)
	pop:Hide()
	M.Move()
end

--- Aplica a posição escolhida.
function M.Move()
	if not wait then return end
	wait:ClearAllPoints()
	wait:SetPoint("CENTER", UIParent, "CENTER", ns.db.queueX, ns.db.queueY)
	pop:ClearAllPoints()
	if PVPReadyDialog then
		pop:SetPoint("TOP", PVPReadyDialog, "BOTTOM", 0, -4)
	else
		pop:SetPoint("CENTER", 0, 140)
	end
end

local function Alert()
	if ns.db.queueSound then PlaySound(SOUNDKIT.READY_CHECK, "Master") end
end

--- Mostra os segundos que faltam para aceitar; avisa uma vez perto do fim.
local function ShowPop(key, left)
	pop.text:SetText(M.Clock(left))
	local late = left <= 10
	pop.text:SetTextColor(1, late and 0.3 or 1, late and 0.2 or 1)
	pop:Show()
	if warned[key] == nil then
		warned[key] = false
		Alert()
	elseif late and not warned[key] then
		warned[key] = true
		Alert()
	end
end

--- Lê as filas e redesenha. Devolve se ainda há o que acompanhar.
local function Update()
	if testUntil then
		if GetTime() < testUntil then return true end
		testUntil = nil
	end
	local lines, expiring, active = {}, nil, false
	for i = 1, GetMaxBattlefieldID() do
		local status, name, _, _, suspended = GetBattlefieldStatus(i)
		if status == "queued" then
			active = true
			local waited = GetBattlefieldTimeWaited(i) / 1000
			local estimate = GetBattlefieldEstimatedWaitTime(i) / 1000
			lines[#lines + 1] = ("%s  %s%s%s"):format(name or "", M.Clock(waited),
				estimate > 0 and " / ~" .. M.Clock(estimate) or "", suspended and ns.T(" (pausada)") or "")
		elseif status == "confirm" then
			active = true
			local left = GetBattlefieldPortExpiration(i)
			if left and left > 0 and (not expiring or left < expiring) then expiring = left end
			if left and left > 0 then ShowPop(i, left) end
		end
		if status ~= "confirm" then warned[i] = nil end
	end
	wait.text:SetText(table.concat(lines, "\n"))
	wait:SetShown(ns.db.queueTime and #lines > 0)
	if not expiring then pop:Hide() end
	return active
end

local function Tick()
	if not Update() and ticker then
		ticker:Cancel()
		ticker = nil
	end
end

--- Liga o relógio se houver fila.
local function Start()
	if Update() and not ticker then ticker = C_Timer.NewTicker(0.5, Tick) end
end

--- Mostra os dois textos por cinco segundos.
function M.Test()
	Create()
	testUntil = GetTime() + 5
	wait.text:SetText("Warsong Gulch  4:12 / ~8:30")
	wait:Show()
	pop.text:SetText("0:24")
	pop.text:SetTextColor(1, 1, 1)
	pop:Show()
	ticker = ticker or C_Timer.NewTicker(0.5, Tick)
end

function M.Init()
	if not ns.Enabled("queue") then return end
	Create()
	local events = CreateFrame("Frame")
	events:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", Start)
end
