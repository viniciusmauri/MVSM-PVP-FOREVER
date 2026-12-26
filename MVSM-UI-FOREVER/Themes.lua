-- Temas do visual do MVSM UI: o próprio, Quadrinhos (ideia do Supervillain UI) e Pixel (ideia do ElvUI).
-- Código e texturas próprios. Um tema só muda cor, contorno, fonte e textura das peças que a Style.lua,
-- a Windows.lua e a Options.lua já desenham; nada roda por quadro. Vale depois de recarregar.
local _, ns = ...

local M = {}
ns.modules.themes = M

local ROOT = "Interface\\AddOns\\MVSM-UI-FOREVER\\"
local SIDES = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }

M.LIST = { { "mvsm", "MVSM (padrão)" }, { "comic", "Quadrinhos" }, { "pixel", "Pixel (estilo ElvUI)" } }

-- ink: cor do contorno; weight: espessura em cima, embaixo, à esquerda e à direita; paper: filete claro em volta
-- das janelas; heading: fonte dos títulos; font e texture: o que a escolha do tema grava na Identidade visual
M.LOOKS = {
	comic = {
		ink = { 0.02, 0.02, 0.04 }, weight = { 1, 3, 1, 3 },
		base = { 0.10, 0.11, 0.17 }, side = { 0.14, 0.15, 0.24 }, chip = { 0.24, 0.27, 0.42 },
		paper = { 0.96, 0.94, 0.86 }, hover = { 1, 0.84, 0.15, 0.22 }, dots = true, bars = true,
		heading = ROOT .. "Fonts\\Bangers-Regular.ttf", font = ROOT .. "Fonts\\ComicNeue-Bold.ttf", texture = "MVSM Gibi",
	},
	pixel = {
		ink = { 0, 0, 0 }, weight = { 1, 1, 1, 1 },
		base = { 0.07, 0.07, 0.07 }, side = { 0.10, 0.10, 0.10 }, chip = { 0.13, 0.13, 0.13 },
		rim = { 0.2, 0.2, 0.2 }, hover = { 1, 1, 1, 0.1 },
		font = ROOT .. "Fonts\\PTSansNarrow-Bold.ttf", texture = "MVSM Suave",
	},
}

-- as fontes dos temas só têm letras latinas
local NO_LATIN = { ruRU = true, koKR = true, zhCN = true, zhTW = true }

local current -- tema desta sessão: a escolha nova só vale depois de recarregar, para não misturar dois

--- Aparência do tema em uso, ou nil no visual próprio do addon.
function M.Get()
	if current == nil then current = M.LOOKS[ns.db.theme] or false end
	return current or nil
end

--- Retícula repetida no tamanho dela; a cor vem do SetVertexColor.
local function Dots(texture)
	texture:SetTexture(ROOT .. "Textures\\reticula-fundo.tga", "REPEAT", "REPEAT")
	texture:SetHorizTile(true)
	texture:SetVertTile(true)
end

--- Fundo de botão da janela do addon, que muda de cor por SetVertexColor.
function M.Chip(texture)
	local look = M.Get()
	if look.dots then Dots(texture) end
	texture:SetVertexColor(look.chip[1], look.chip[2], look.chip[3], 1)
end

--- Fundo de uma peça. O cinza de cada módulo vira o tom equivalente do tema; cor com significado fica como está.
function M.Fill(texture, r, g, b, alpha)
	local look = M.Get()
	local gray = math.abs(r - g) < 0.02 and math.abs(g - b) < 0.03
	local raised = r >= 0.09 -- botão, caixa ou aba; abaixo disso é fundo de janela
	if gray then
		local to = raised and look.chip or look.base
		r, g, b = to[1], to[2], to[3]
	end
	if look.dots and raised then
		Dots(texture)
		texture:SetVertexColor(r, g, b, alpha)
		-- outros módulos repintam este fundo com cor lisa: a tinta da retícula sai antes, senão as duas se multiplicam
		local paint = texture.SetColorTexture
		texture.SetColorTexture = function(self, ...)
			self:SetVertexColor(1, 1, 1, 1)
			paint(self, ...)
		end
	else
		texture:SetColorTexture(r, g, b, alpha)
	end
end

--- Quatro linhas em volta de uma região, por fora dela.
local function Outline(frame, around, layer, gap, color, weight)
	local lines = {}
	for i, side in ipairs(SIDES) do
		local line = frame:CreateTexture(nil, layer)
		line.ignoreInLayout = true
		line:SetColorTexture(color[1], color[2], color[3], 1)
		local size = weight[i]
		local x1, x2 = -gap - weight[3], gap + weight[4]
		local y1, y2 = gap + weight[1], -gap - weight[2]
		if i == 1 then
			line:SetPoint("BOTTOMLEFT", around, "TOPLEFT", x1, gap)
			line:SetPoint("BOTTOMRIGHT", around, "TOPRIGHT", x2, gap)
			line:SetHeight(size)
		elseif i == 2 then
			line:SetPoint("TOPLEFT", around, "BOTTOMLEFT", x1, -gap)
			line:SetPoint("TOPRIGHT", around, "BOTTOMRIGHT", x2, -gap)
			line:SetHeight(size)
		elseif i == 3 then
			line:SetPoint("TOPRIGHT", around, "TOPLEFT", -gap, y1)
			line:SetPoint("BOTTOMRIGHT", around, "BOTTOMLEFT", -gap, y2)
			line:SetWidth(size)
		else
			line:SetPoint("TOPLEFT", around, "TOPRIGHT", gap, y1)
			line:SetPoint("BOTTOMLEFT", around, "BOTTOMRIGHT", gap, y2)
			line:SetWidth(size)
		end
		lines[i] = line
	end
	return lines
end

local rims = setmetatable({}, { __mode = "k" }) -- janela -> linhas do contorno

--- Mostra ou esconde o contorno do tema numa janela.
function M.Rim(frame, on)
	for _, lines in ipairs(rims[frame] or {}) do
		for _, line in ipairs(lines) do line:SetShown(on) end
	end
end

local STRIP = 110 -- altura da faixa de retícula no pé da janela
local RAYS = 64 -- altura dos raios atrás do título

--- Acabamento de uma janela inteira. O filete e a tinta ficam por fora, para não cobrir nada dela.
function M.Window(frame, state, accent)
	local look = M.Get()
	if not state.dressed then
		state.dressed = true
		if look.paper then
			rims[frame] = { Outline(frame, frame, "BORDER", 0, look.paper, { 2, 2, 2, 2 }),
				Outline(frame, frame, "BORDER", 2, look.ink, { 2, 4, 2, 4 }) }
		else
			rims[frame] = { Outline(frame, frame, "BORDER", 0, look.rim, { 1, 1, 1, 1 }),
				Outline(frame, frame, "BORDER", 1, look.ink, { 1, 1, 1, 1 }) }
		end
	end
	if not look.dots or state.over then return end
	if not state.strip and frame:GetHeight() > STRIP * 2 then
		state.strip = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
		state.strip.ignoreInLayout = true
		state.strip:SetPoint("BOTTOMLEFT")
		state.strip:SetPoint("BOTTOMRIGHT")
		state.strip:SetHeight(STRIP)
		state.strip:SetTexture(ROOT .. "Textures\\reticula-faixa.tga", "REPEAT", "CLAMP")
		state.strip:SetHorizTile(true)
		state.rays = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
		state.rays.ignoreInLayout = true
		state.rays:SetPoint("TOPLEFT")
		state.rays:SetPoint("TOPRIGHT")
		state.rays:SetHeight(RAYS)
		state.rays:SetTexture(ROOT .. "Textures\\gibi-raios.tga")
	end
	if state.strip then
		state.strip:SetVertexColor(accent.r, accent.g, accent.b, 0.28)
		state.rays:SetVertexColor(accent.r, accent.g, accent.b, 0.3)
		ns.modules.backdrop.Extra(state.strip)
		ns.modules.backdrop.Extra(state.rays)
	end
end

--- Fonte de título do tema para textos grandes, ou nil.
function M.Heading(size)
	local look = M.Get()
	return look and look.heading and size >= 16 and not NO_LATIN[GetLocale()] and look.heading or nil
end

--- Título de uma janela do jogo.
function M.Title(text)
	local look = M.Get()
	if not (look and look.heading) or NO_LATIN[GetLocale()] then return end
	local _, size, flags = text:GetFont()
	text:SetFont(look.heading, (size or 12) + 3, flags or "")
end

--- Troca as barras antigas do tema pelas nossas do gibi (uma vez a retícula; sempre os nomes que saíram).
local GONE = { ["SVUI Halftone"] = "MVSM Gibi", ["SVUI Default"] = "MVSM Gibi liso",
	["SVUI Gloss"] = "MVSM Gibi brilho", ["SVUI Textured"] = "MVSM Gibi textura" }
function M.Migrate(db)
	db.styleTexture = GONE[db.styleTexture] or db.styleTexture
	if db.comicOriginal then return end
	db.comicOriginal = true
	if db.theme == "comic" and db.styleTexture == "MVSM Retícula" then db.styleTexture = M.LOOKS.comic.texture end
end

--- Troca o tema. Guarda a fonte e a textura de antes e as devolve na volta; o que você mudou no meio fica.
function M.Set(key)
	local db = ns.db
	local old, new = M.LOOKS[db.theme], M.LOOKS[key]
	if key == db.theme then return end
	if not old then db.themeBefore = { font = db.styleFont, texture = db.styleTexture } end
	local before = db.themeBefore or { font = 0, texture = 0 }
	local font = new and not NO_LATIN[GetLocale()] and new.font or before.font
	if not old or db.styleFont == old.font or db.styleFont == before.font then db.styleFont = font end
	if not old or db.styleTexture == old.texture or db.styleTexture == before.texture then
		db.styleTexture = new and new.texture or before.texture
	end
	if not new then db.themeBefore = nil end
	db.theme = key
	ns.modules.style.Refresh()
	ns.modules.style.Bars()
end

-- Onomatopeia do tema Quadrinhos --------------------------------------------------------------------

M.WORDS = { "POW!", "BAM!", "CRACK!", "ZAP!", "BOOM!", "KRAK!" }
local burst, last

-- cor do estouro e tamanho da letra: crítico, onomatopeia do tema e abate seu
local RANKS = { [0] = { 1, 0.5, 0.1, 30 }, { 1, 0.82, 0.12, 34 }, { 0.92, 0.16, 0.12, 27 } }

--- Mostra um estouro com uma palavra ao lado do personagem, por um segundo. Sem palavra, sorteia uma onomatopeia.
--- Só há um estouro na tela: o de rank maior não é trocado por um menor. Devolve se apareceu.
function M.Pop(word, rank)
	rank = rank or 1
	if burst and burst:IsShown() and burst.rank > rank then return false end
	if not burst then
		burst = CreateFrame("Frame", nil, UIParent)
		burst:SetSize(170, 170)
		burst:SetPoint("CENTER", 300, 110)
		burst:SetFrameStrata("HIGH")
		burst:Hide()
		local rays = burst:CreateTexture(nil, "BACKGROUND")
		rays:SetPoint("CENTER")
		rays:SetSize(250, 250)
		rays:SetTexture(ROOT .. "Textures\\gibi-estouro.tga")
		local star = burst:CreateTexture(nil, "ARTWORK")
		star:SetAllPoints()
		star:SetTexture(ROOT .. "Textures\\gibi-balao.tga")
		burst.star = star
		burst.text = burst:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
		burst.text:SetPoint("CENTER")
		burst.text:SetTextColor(1, 1, 1)
		burst.play = burst:CreateAnimationGroup()
		local grow = burst.play:CreateAnimation("Scale")
		grow:SetScaleFrom(0.3, 0.3)
		grow:SetScaleTo(1, 1)
		grow:SetDuration(0.12)
		local fade = burst.play:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetStartDelay(0.8)
		fade:SetDuration(0.25)
		burst.play:SetScript("OnFinished", function() burst:Hide() end)
	end
	if not word then
		local index = math.random(#M.WORDS - (last and 1 or 0))
		if last and index >= last then index = index + 1 end -- nunca a mesma palavra duas vezes seguidas
		last, word = index, M.WORDS[index]
	end
	local look = RANKS[rank]
	burst.rank = rank
	burst.star:SetVertexColor(look[1], look[2], look[3]) -- o miolo é branco; o contorno preto não muda
	burst.text:SetFont(M.LOOKS.comic.heading, look[4], "OUTLINE")
	burst.text:SetText(word)
	burst.play:Stop()
	burst:Show()
	burst.play:Play()
	return true
end

--- Total de abates com honra; nil se o jogo não disser.
local function Kills()
	local kills = GetPVPLifetimeStats()
	if issecretvalue(kills) then return end
	return kills
end

--- Contorno de tinta nas barras de habilidade.
local function Ink(look)
	if ns.Enabled("bars") and ns.db.barSkin then
		for _, entry in ipairs(ns.modules.bars.LIST) do
			for i = 1, 12 do
				local button = _G[entry[2] .. i]
				if button and button.icon then Outline(button, button, "BORDER", 0, look.ink, { 2, 3, 2, 3 }) end
			end
		end
	end
end

function M.Init()
	local look = M.Get()
	if not (look and look.bars) then return end
	Ink(look)
	local kills
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterUnitEvent("PLAYER_PVP_KILLS_CHANGED", "player")
	events:SetScript("OnEvent", function(_, event)
		local now = Kills()
		-- o jogo também dispara o evento sem abate novo
		if event ~= "PLAYER_ENTERING_WORLD" and ns.db.comicPop and now and kills and now > kills then M.Pop() end
		kills = now or kills
	end)
end
