-- Textura de fundo das janelas: uma das texturas do MVSM UI, na cor de destaque, atrás do conteúdo de todas as
-- janelas que a Style.lua e a Windows.lua vestem, inclusive a do personagem. De início acompanha a textura das
-- barras; sem textura nossa escolhida nada é criado.
local _, ns = ...

local M = {}
ns.modules.backdrop = M

local ROOT = "Interface\\AddOns\\MVSM-UI-FOREVER\\Textures\\"

-- chave (também o arquivo), nome na opção e se repete na horizontal e na vertical; o que não repete estica
M.LIST = {
	{ "bars", "Igual à das barras" }, { "none", "Sem textura" },
	{ "gibi", "Gibi", true, true }, { "gibi-textura", "Gibi textura", true, true }, { "gibi-liso", "Gibi liso" },
	{ "gibi-brilho", "Gibi brilho" }, { "gibi-raios", "Raios" }, { "gibi-estouro", "Estouro" }, { "gibi-balao", "Balão" },
	{ "gibi-hachura", "Hachura", true, true }, { "reticula", "Retícula", true, true }, { "reticula-faixa", "Retícula em degradê", true },
	{ "reticula-fundo", "Retícula fina", true, true }, { "losango", "Losangos", true, true }, { "listras", "Listras", true, true },
	{ "pontos", "Pontos", true, true }, { "escovado", "Escovado", true, true }, { "degrade", "Degradê" }, { "brilho", "Brilho" },
	{ "vidro", "Vidro" }, { "suave", "Suave" }, { "relevo", "Relevo" },
}

local byKey = {}
for i = 3, #M.LIST do byKey[M.LIST[i][1]] = M.LIST[i] end

local COVERED = 0.4 -- quanto sobra do fundo de um painel interno, para a textura da janela aparecer por trás

local roots = setmetatable({}, { __mode = "k" }) -- janela -> { fundo dela, textura (só depois da primeira escolha) }
local covers = setmetatable({}, { __mode = "k" }) -- fundos de painéis internos
local extras = setmetatable({}, { __mode = "k" }) -- enfeites do tema, que saem quando há textura

local titles = setmetatable({}, { __mode = "k" }) -- texto na cor de destaque -> quanto dela usar sem textura

local function Chosen()
	local key = ns.db.windowArt
	if key == "bars" then
		for _, entry in ipairs(ns.modules.media.MINE) do
			if entry[1] == ns.db.styleTexture then return byKey[entry[2]] end
		end
	end
	return byKey[key]
end

--- Nome da textura em uso, no idioma do addon.
function M.Name()
	local name = ns.T((Chosen() or M.LIST[2])[2])
	return ns.db.windowArt == "bars" and ns.T("Igual à das barras") .. ": " .. name or name
end

--- Na primeira versão a escolha vinha gravada como "nenhuma": passa, uma vez, a acompanhar as barras.
function M.Migrate(db)
	if db.windowArtBars then return end
	db.windowArtBars = true
	if db.windowArt == "none" then db.windowArt = "bars" end
end

--- Pinta uma textura com um dos desenhos, na cor de destaque.
function M.Paint(texture, entry, alpha)
	local across, down = entry[3] or false, entry[4] or false
	texture:SetHorizTile(across)
	texture:SetVertTile(down)
	texture:SetTexture(ROOT .. entry[1] .. ".tga", across and "REPEAT" or "CLAMP", down and "REPEAT" or "CLAMP")
	local c = ns.modules.style.Accent()
	texture:SetVertexColor(c.r, c.g, c.b, alpha)
end

local function Draw(frame, root)
	local entry = not root.gone and Chosen() or nil
	if entry then
		if not root.art then
			root.art = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
			root.art.ignoreInLayout = true
			root.art:SetAllPoints(root.back)
		end
		M.Paint(root.art, entry, ns.db.windowArtAlpha / 100)
	end
	if root.art then root.art:SetShown(entry ~= nil) end
end

--- Põe a textura escolhida numa janela, sobre o fundo liso dela.
function M.Add(frame, back)
	local root = roots[frame] or { back = back }
	roots[frame], root.gone = root, nil
	Draw(frame, root)
	ns.modules.borders.Add(frame, back)
end

--- Tira a textura de uma janela que deixou de ser nossa (peças divididas entre addons).
function M.Remove(frame)
	local root = roots[frame]
	if not root then return end
	root.gone = true
	Draw(frame, root)
	ns.modules.borders.Remove(frame)
end

--- Fundo liso de um painel dentro de uma janela: fica translúcido enquanto há textura.
function M.Cover(back)
	covers[back] = true
	back:SetAlpha(Chosen() and COVERED or 1)
end

--- Enfeite do tema que ocupa o mesmo lugar da textura.
function M.Extra(texture)
	extras[texture] = true
	texture:SetShown(not Chosen())
end

--- Texto na cor de destaque. Sobre a textura ou um tema ela é clareada: escura, não se leria sobre a mesma cor.
function M.Title(text, shade)
	titles[text] = shade or 1
	local style = ns.modules.style
	if Chosen() or ns.modules.themes.Get() then
		text:SetTextColor(style.Light())
	else
		local c = style.Accent()
		text:SetTextColor(c.r * titles[text], c.g * titles[text], c.b * titles[text])
	end
end

--- Caixa lisa que tanto pode ser a janela inteira quanto um painel dentro de uma já vestida.
function M.Panel(frame, back)
	local parent = frame:GetParent()
	while parent do
		if roots[parent] then return M.Cover(back) end
		parent = parent:GetParent()
	end
	M.Add(frame, back)
end

--- Aplica a escolha nova na hora, inclusive nas janelas abertas.
function M.Refresh()
	for frame, root in pairs(roots) do Draw(frame, root) end
	for back in pairs(covers) do M.Cover(back) end
	for texture in pairs(extras) do M.Extra(texture) end
	for text, shade in pairs(titles) do M.Title(text, shade) end
end
