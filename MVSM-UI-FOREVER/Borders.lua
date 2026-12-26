-- Molduras: uma das molduras do MVSM UI em volta das janelas que a Style.lua e a Windows.lua vestem, e um anel em volta
-- dos retratos do jogador, do alvo e do foco e do minimapa. As barras da aba Frames usam o desenho das janelas. Desenho próprio. Sem moldura escolhida nada é criado; vale na hora.
local _, ns = ...

local M = {}
ns.modules.borders = M

local ROOT = "Interface\\AddOns\\MVSM-UI-FOREVER\\Textures\\moldura-"

-- chave (também o arquivo) e nome; o terceiro diz que é um desenho branco, sempre na cor de destaque
M.LIST = {
	{ "none", "Sem moldura" }, { "tinta", "Tinta" }, { "gibi", "Quadrinho" }, { "metal", "Metal" }, { "ouro", "Ouro" },
	{ "pedra", "Pedra" }, { "neon", "Neon", true }, { "cantos", "Cantos" }, { "espinhos", "Espinhos" },
	{ "alianca", "Aliança" },
}

local byKey = {}
for i = 2, #M.LIST do byKey[M.LIST[i][1]] = M.LIST[i] end

local OUT = 12 -- quanto a moldura passa da janela
local MARGIN = 36 -- canto que não estica, dentro da textura de 128
local RING = 0.25 -- quanto o anel passa do retrato de cada lado, em relação ao tamanho dele
local WIDE, TALL = 120, 90 -- menor que isto os cantos se encostam

local BAR, GLUED = 0.45, 0.33 -- tamanho do desenho em volta das barras e por dentro dos quadros colados

local windows = setmetatable({}, { __mode = "k" }) -- janela -> { textura, só depois da primeira escolha }
local rings = setmetatable({}, { __mode = "k" }) -- retrato -> { textura, à mostra? }
local bars = setmetatable({}, { __mode = "k" }) -- barra ou quadro de grupo -> { quadro da textura, textura, moldura }

--- Pinta uma textura com uma das molduras. shape: nil é a de janela; "retrato" e "mapa", os anéis.
function M.Paint(texture, entry, shape)
	texture:SetTexture(ROOT .. entry[1] .. (shape and "-" .. shape or "") .. ".tga")
	local tinted = entry[3] or ns.db.borderColor == "accent"
	texture:SetDesaturated(tinted)
	if tinted then
		local c = ns.modules.style.Accent()
		texture:SetVertexColor(c.r, c.g, c.b)
	else
		texture:SetVertexColor(1, 1, 1)
	end
end

local function Fits(frame)
	local width, height = frame:GetSize()
	if issecretvalue(width) or issecretvalue(height) then return true end
	-- sem tamanho ainda: a janela o ganha ao abrir
	return (width <= 0 or width >= WIDE) and (height <= 0 or height >= TALL)
end

local function Draw(frame, window)
	local entry = not window.gone and Fits(frame) and byKey[ns.db.windowBorder] or nil
	if entry then
		if not window.art then
			local art = frame:CreateTexture(nil, "BORDER", nil, 7)
			art.ignoreInLayout = true
			art:SetPoint("TOPLEFT", window.back, -OUT, OUT)
			art:SetPoint("BOTTOMRIGHT", window.back, OUT, -OUT)
			art:SetTextureSliceMargins(MARGIN, MARGIN, MARGIN, MARGIN)
			art:SetTextureSliceMode(Enum.UITextureSliceMode.Tiled)
			window.art = art
		end
		M.Paint(window.art, entry)
	end
	if window.art then window.art:SetShown(entry ~= nil) end
	ns.modules.themes.Rim(frame, entry == nil) -- o contorno do tema fica no mesmo lugar
end

local function DrawRing(portrait, ring)
	local entry = ring.on and byKey[ns.db.portraitBorder] or nil
	if entry then
		if not ring.art then
			local out = portrait:GetWidth() * RING
			-- acima da arte do jogo e abaixo do nível e do nome
			ring.art = portrait:GetParent():CreateTexture(nil, "ARTWORK", nil, 3)
			ring.art:SetPoint("TOPLEFT", portrait, -out, out)
			ring.art:SetPoint("BOTTOMRIGHT", portrait, out, -out)
		end
		M.Paint(ring.art, entry, "retrato")
	end
	if ring.art then ring.art:SetShown(entry ~= nil) end
end

--- Moldura de uma janela; back é o fundo dela.
function M.Add(frame, back)
	local window = windows[frame] or { back = back }
	windows[frame], window.gone = window, nil
	Draw(frame, window)
end

--- Tira a moldura de uma janela que deixou de ser nossa.
function M.Remove(frame)
	local window = windows[frame]
	if not window then return end
	window.gone = true
	Draw(frame, window)
end

--- Anel de um retrato; on é falso no layout sem retrato.
function M.Portrait(portrait, on)
	local ring = rings[portrait] or {}
	rings[portrait] = ring
	ring.on = on
	DrawRing(portrait, ring)
end

--- Moldura de uma barra ou de um quadro de grupo, com o mesmo desenho das janelas em tamanho menor. key que não é
--- uma das molduras tira. inside é para quadros colados uns nos outros. Devolve se há moldura.
function M.Bar(frame, key, inside)
	local entry, bar = byKey[key], bars[frame]
	if not entry then
		if bar then bar.holder:Hide() end
		return false
	end
	if not bar then
		bar = { holder = CreateFrame("Frame", nil, frame) }
		bars[frame] = bar
		bar.holder:SetAllPoints(frame)
		bar.holder:SetFrameLevel(frame:GetFrameLevel() + 3)
		bar.holder:EnableMouse(false)
		bar.art = bar.holder:CreateTexture(nil, "OVERLAY")
		bar.art:SetTextureSliceMargins(MARGIN, MARGIN, MARGIN, MARGIN)
		bar.art:SetTextureSliceMode(Enum.UITextureSliceMode.Tiled)
	end
	-- por dentro, sobra só a margem vazia da textura
	local out, scale = inside and 4 or OUT, inside and GLUED or BAR
	local width, height = frame:GetSize()
	if not issecretvalue(width) and not issecretvalue(height) and width > 0 and height > 0 then
		scale = math.min(scale, math.min(width, height) / (2 * (MARGIN - out))) -- os cantos não podem se encostar
	end
	bar.entry = entry
	bar.holder:SetScale(scale)
	bar.art:ClearAllPoints()
	bar.art:SetPoint("TOPLEFT", -out, out)
	bar.art:SetPoint("BOTTOMRIGHT", out, -out)
	M.Paint(bar.art, entry)
	bar.holder:Show()
	return true
end

--- Diz se key é uma das molduras.
function M.Has(key)
	return byKey[key] ~= nil
end

local MAP = 248 / 198 -- lado do anel em relação ao minimapa
local map -- anel do minimapa
local cleared -- arte do jogo que o anel cobre

--- Anel do minimapa, no lugar da borda do jogo. Com o minimapa girando, o jogo aponta o norte na própria borda: ela fica.
function M.Map()
	local entry = byKey[ns.db.mapBorder]
	if entry and Minimap and MinimapBackdrop then
		if not map then
			map = MinimapBackdrop:CreateTexture(nil, "OVERLAY", nil, 1) -- abaixo da seta do norte
			map:SetPoint("CENTER", Minimap)
		end
		local size = Minimap:GetWidth() * MAP
		map:SetSize(size, size)
		M.Paint(map, entry, "mapa")
	end
	if map then map:SetShown(entry ~= nil) end
	if not (map and MinimapCompassTexture) then return end
	local under = MinimapCompassTextureUnderlay
	local target = entry and (C_CVar.GetCVarBool("rotateMinimap") and under or MinimapCompassTexture) or nil
	if cleared and cleared ~= target then cleared:SetAlpha(1) end
	if target then target:SetAlpha(0) end
	cleared = target
end

--- Aplica a escolha nova na hora, inclusive nas janelas abertas.
function M.Refresh()
	for frame, window in pairs(windows) do Draw(frame, window) end
	for portrait, ring in pairs(rings) do DrawRing(portrait, ring) end
	for _, bar in pairs(bars) do M.Paint(bar.art, bar.entry) end -- só a cor muda aqui
	M.Map()
end

function M.Init()
	M.Map()
	local events = CreateFrame("Frame")
	events:RegisterEvent("CVAR_UPDATE")
	events:SetScript("OnEvent", function(_, _, name)
		if name == "rotateMinimap" then M.Map() end
	end)
end
