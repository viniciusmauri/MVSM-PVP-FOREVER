-- Pontos de coleta no minimapa. Só trabalha em zona com pontos gravados; parado, redesenha uma vez por segundo.
local _, ns = ...

local M = ns.modules.gold

local COLOR = { [9] = { 0.3, 0.9, 0.3 }, [7] = { 1, 0.65, 0.2 } } -- as mesmas cores do mapa: planta e minério
local STEP, SCAN = 0.05, 1 -- segundos entre desenhos e entre buscas dos pontos próximos
local MARGIN = 150 -- jardas além da borda: o que dá para voar entre duas buscas
local layer
local points, near, pins = {}, {}, {}
local wait, scan = 0, 0
local last = {}

--- Onde o ponto cai no minimapa, em frações do raio (x para a direita, y para cima).
-- Norte e oeste em jardas, como o jogo informa; facing só com o minimapa girando.
function M.MiniPoint(north, west, radius, facing)
	local x, y = -west / radius, north / radius
	if facing then
		local sin, cos = math.sin(facing), math.cos(facing)
		x, y = x * cos + y * sin, y * cos - x * sin
	end
	return x, y
end

--- Diz se o ponto cabe no minimapa, redondo ou quadrado.
function M.MiniInside(x, y, square)
	if square then return math.max(math.abs(x), math.abs(y)) <= 0.94 end
	return x * x + y * y <= 0.94 ^ 2
end

local function HidePins(from)
	for i = from, #pins do pins[i]:Hide() end
end

local function Pin(index)
	local pin = pins[index]
	if not pin then
		pin = layer:CreateTexture(nil, "OVERLAY")
		pin:SetTexture("Interface\\COMMON\\Indicator-Gray")
		pin:SetSize(10, 10)
		pins[index] = pin
	end
	return pin
end

--- Separa os pontos ao alcance, para o desenho não passar por todos.
local function Scan(north, west, radius)
	wipe(near)
	local reach = (radius * 1.5 + MARGIN) ^ 2
	for _, point in ipairs(points) do
		if (point[1] - north) ^ 2 + (point[2] - west) ^ 2 <= reach then near[#near + 1] = point end
	end
end

local function Draw(force)
	local north, west = UnitPosition("player")
	if not north or issecretvalue(north) then
		last[1] = nil
		return HidePins(1)
	end
	local radius = C_Minimap.GetViewRadius()
	local facing
	local rotate = C_CVar.GetCVarBool("rotateMinimap")
	if rotate then facing = GetPlayerFacing() end
	if not radius or radius <= 0 or rotate and not facing then
		last[1] = nil
		return HidePins(1)
	end
	if force then Scan(north, west, radius) end
	if not force and last[1] == north and last[2] == west and last[3] == radius and last[4] == facing then return end
	last[1], last[2], last[3], last[4] = north, west, radius, facing
	local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
	local half = Minimap:GetWidth() / 2
	local used = 0
	for _, point in ipairs(near) do
		local x, y = M.MiniPoint(point[1] - north, point[2] - west, radius, facing)
		if M.MiniInside(x, y, square) then
			used = used + 1
			local pin, color = Pin(used), COLOR[point[3]] or COLOR[7]
			pin:SetVertexColor(color[1], color[2], color[3])
			pin:ClearAllPoints()
			pin:SetPoint("CENTER", layer, "CENTER", x * half, y * half)
			pin:Show()
		end
	end
	HidePins(used + 1)
end

local function OnUpdate(_, elapsed)
	wait, scan = wait + elapsed, scan + elapsed
	if wait < STEP then return end
	wait = 0
	local force = scan >= SCAN
	if force then scan = 0 end
	Draw(force)
end

--- Relê os pontos da zona. Sem pontos, desligado ou em instância, a camada some e o OnUpdate para junto.
function M.MiniRefresh()
	if not layer then return end
	wipe(points)
	local map = ns.db.goldMini and not IsInInstance() and C_Map.GetBestMapForUnit("player")
	for _, node in ipairs(map and ns.db.goldNodes[map] or {}) do
		local _, position = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(node[1], node[2]))
		if position then
			local north, west = position:GetXY()
			points[#points + 1] = { north, west, node[3] }
		end
	end
	layer:SetShown(#points > 0)
	if #points > 0 then Draw(true) else HidePins(1) end
end

function M.MiniInit()
	if layer then return end
	layer = CreateFrame("Frame", nil, Minimap)
	layer:SetAllPoints(Minimap)
	layer:SetFrameLevel(Minimap:GetFrameLevel() + 3)
	layer:Hide()
	layer:SetScript("OnUpdate", OnUpdate)
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", M.MiniRefresh)
end
