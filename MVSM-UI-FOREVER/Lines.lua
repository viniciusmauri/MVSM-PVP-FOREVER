-- Linhas e colunas separadas em todas as janelas: cada linha de lista vira um bloco com contorno próprio, e o menu
-- da esquerda ganha cor e margem para não se misturar com o conteúdo. O escolhido fica na cor de destaque.
-- Só desenho por trás do que o jogo já mostra; nada muda de lugar.
local _, ns = ...

local M = {}
ns.modules.lines = M

local SIDES = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }
local MENU, SIDE, EDGE = { 0.17, 0.17, 0.19 }, { 0.09, 0.09, 0.1 }, { 0.38, 0.38, 0.42 }

local made = setmetatable({}, { __mode = "k" }) -- quadro -> desenho dele

local function Edge(frame, around, color)
	local edge = {}
	for i, side in ipairs(SIDES) do
		local line = frame:CreateTexture(nil, "BORDER", nil, 1)
		line.ignoreInLayout = true
		line:SetPoint(side[1], around, side[1])
		line:SetPoint(side[2], around, side[2])
		if i <= 2 then PixelUtil.SetHeight(line, 1) else PixelUtil.SetWidth(line, 1) end
		line:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
		edge[i] = line
	end
	return edge
end

--- Contorno e fundo de uma linha. menu: linha de um menu lateral, cheia como um botão; as outras são escuras, para o
--- texto se ler sobre a textura da janela. Os números recuam o bloco dentro da linha.
function M.Add(frame, menu, x1, y1, x2, y2)
	local line = made[frame]
	if line then return line end
	local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
	fill.ignoreInLayout = true
	fill:SetPoint("TOPLEFT", x1 or 0, y1 or -1)
	fill:SetPoint("BOTTOMRIGHT", x2 or 0, y2 or 1)
	line = { fill = fill, menu = menu, edge = Edge(frame, fill, EDGE), x2 = x2 or 0, y2 = y2 or 1, cut = 0 }
	made[frame] = line
	M.Choose(frame, false)
	return line
end

--- Encurta o bloco de uma linha pela direita, para dar lugar a uma prévia do jogo; 0 devolve o tamanho.
--- Devolve false se o quadro não tem bloco.
function M.Cut(frame, cut)
	local line = made[frame]
	if not line or not line.cut then return false end
	if line.cut ~= cut then
		line.cut = cut
		line.fill:SetPoint("BOTTOMRIGHT", line.x2 - cut, line.y2)
	end
	return true
end

--- Muda o bloco de lugar dentro do quadro.
function M.Place(frame, x1, y1, x2, y2)
	local fill = made[frame].fill
	fill:SetPoint("TOPLEFT", x1, y1)
	fill:SetPoint("BOTTOMRIGHT", x2, y2)
end

--- Pinta a linha como escolhida (cor de destaque), sob o mouse ou parada.
function M.Choose(frame, on, over)
	local line = made[frame]
	if not line then return end
	local look, c = ns.modules.themes.Get(), ns.modules.style.Accent()
	local color, alpha = MENU, 0.9
	if on then
		color = { 0.1 + c.r * 0.3, 0.1 + c.g * 0.3, 0.1 + c.b * 0.3 }
	elseif not line.menu then
		color, alpha = { 0, 0, 0 }, over and 0.2 or 0.4
	elseif look then
		color = look.chip
	end
	local lift = over and not on and line.menu and 0.06 or 0
	line.fill:SetColorTexture(color[1] + lift, color[2] + lift, color[3] + lift, alpha)
	local edge = on and { c.r, c.g, c.b } or EDGE
	for _, side in ipairs(line.edge) do side:SetColorTexture(edge[1], edge[2], edge[3], 1) end
end

--- Coluna de uma janela: contorno e, no menu lateral, a cor da lateral do addon.
function M.Column(frame, menu, x1, y1, x2, y2)
	if made[frame] then return end
	local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
	fill.ignoreInLayout = true
	fill:SetPoint("TOPLEFT", x1, y1)
	fill:SetPoint("BOTTOMRIGHT", x2, y2)
	made[frame] = { fill = fill, edge = Edge(frame, fill, EDGE) }
	if menu then M.Tint(fill) else fill:SetColorTexture(0, 0, 0, 0) end
end

--- Cor da lateral num fundo que já existe.
function M.Tint(fill)
	local look = ns.modules.themes.Get()
	local color = look and look.side or SIDE
	fill:SetColorTexture(color[1], color[2], color[3], 0.75)
	fill:SetAlpha(1)
end
