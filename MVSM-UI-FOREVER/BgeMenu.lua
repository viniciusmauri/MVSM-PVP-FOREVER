-- Visual moderno no menu do MVSM BGE. O menu usa uma biblioteca que divide as mesmas peças entre todos os addons:
-- uma peça usada aqui pode aparecer depois no menu de outro. Por isso cada peça é vestida só enquanto está neste menu
-- e volta ao que era quando a biblioteca a recolhe. Nenhum arquivo, opção ou perfil do BGE é alterado.
local _, ns = ...

local M = {}
ns.modules.bgemenu = M
local style = ns.modules.style

M.APP = "BattleGroundEnemiesFixed"

local skins = setmetatable({}, { __mode = "k" }) -- peça -> texturas nossas e o que desfazer
local current -- peça que está sendo vestida agora

local LABEL = { 0.9, 0.9, 0.92 }

-- Mudanças que sabem voltar atrás -------------------------------------------------------------------

local function Undo(fn)
	current.undo[#current.undo + 1] = fn
end

local function Hide(texture)
	if not texture then return end
	local alpha = texture:GetAlpha()
	texture:SetAlpha(0)
	Undo(function() texture:SetAlpha(alpha) end)
end

local function Gray(texture)
	if not texture then return end
	texture:SetDesaturated(true)
	Undo(function() texture:SetDesaturated(false) end)
end

--- Cria uma vez as texturas de um lugar da peça e, nas próximas, só as mostra de novo.
local function Own(key, create)
	local made = current.made[key]
	if not made then
		made = create()
		current.made[key] = made
	end
	for _, texture in ipairs(made) do texture:Show() end
	return made
end

local function Box(frame, x1, y1, x2, y2, r, g, b, alpha)
	return Own(frame, function() return style.Box(frame, x1, y1, x2, y2, r, g, b, alpha) end)
end

local function Edge(parts, r, g, b)
	for i = 2, #parts do parts[i]:SetColorTexture(r, g, b, 1) end
end

local function Hover(frame, x1, y1, x2, y2)
	Own("hover" .. tostring(frame), function() return { style.Hover(frame, x1, y1, x2, y2) } end)
end

local function Fill(key, frame, layer)
	return Own(key, function() return { frame:CreateTexture(nil, layer) } end)[1]
end

local function Backdrop(frame)
	local r, g, b, a = frame:GetBackdropColor()
	local br, bg, bb, ba = frame:GetBackdropBorderColor()
	frame:SetBackdropColor(0, 0, 0, 0)
	frame:SetBackdropBorderColor(0, 0, 0, 0)
	Undo(function()
		frame:SetBackdropColor(r or 1, g or 1, b or 1, a or 1)
		frame:SetBackdropBorderColor(br or 1, bg or 1, bb or 1, ba or 1)
	end)
end

--- Texto dourado vira claro; o cinza de opção desligada fica.
local function Text(text, color)
	if not text then return end
	local r, g, b = text:GetTextColor()
	if not color and not (r > 0.9 and b < 0.2) then return end
	color = color or LABEL
	text:SetTextColor(color[1], color[2], color[3])
	Undo(function() text:SetTextColor(r, g, b) end)
end

local function Title(text)
	local r, g, b = style.Light()
	Text(text, { r, g, b })
end

-- Peças ---------------------------------------------------------------------------------------------

--- Botão com contorno sempre visível, como as abas do /mvsm.
local function Button(button)
	Hide(button.Left)
	Hide(button.Middle)
	Hide(button.Right)
	Hide(button:GetHighlightTexture())
	Edge(Box(button, 0, 0, 0, 0, 0.17, 0.17, 0.19), 0.38, 0.38, 0.42)
	Hover(button, 1, -1, -1, 1)
	local font = button:GetNormalFontObject()
	if font then
		button:SetNormalFontObject("GameFontHighlight")
		Undo(function() button:SetNormalFontObject(font) end)
	end
end

local function Pane(frame, shade)
	Backdrop(frame)
	local parts = Box(frame, 0, 0, 0, 0, shade, shade, shade + 0.005)
	Edge(parts, 0.22, 0.22, 0.25)
	ns.modules.backdrop.Cover(parts[1])
end

local function Thumb(slider, width, height)
	local thumb = slider:GetThumbTexture()
	if not thumb then return end
	Hide(thumb)
	local c = style.Accent()
	local fill = Fill("thumb" .. tostring(slider), slider, "OVERLAY")
	fill:ClearAllPoints()
	fill:SetPoint("CENTER", thumb)
	fill:SetSize(width, height)
	fill:SetColorTexture(c.r, c.g, c.b, 0.9)
end

local function ScrollBar(bar)
	local name = bar:GetName()
	Hide(bar.ScrollUpButton or name and _G[name .. "ScrollUpButton"])
	Hide(bar.ScrollDownButton or name and _G[name .. "ScrollDownButton"])
	Thumb(bar, 6, 28)
end

--- Lista suspensa: a caixa fica nos 24 pixels de baixo, sob o rótulo.
local function Drop(frame, button)
	local parts = Own(frame, function()
		local made = style.Box(frame, 0, 0, 0, 0, 0.14, 0.14, 0.16)
		made[1]:ClearAllPoints()
		made[1]:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, 25)
		made[1]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 1)
		return made
	end)
	Edge(parts, 0.38, 0.38, 0.42)
	Gray(button:GetNormalTexture())
	Gray(button:GetPushedTexture())
end

--- Abas: contorno sempre visível; o jogo mostra e esconde as peças "Disabled", e a do meio vira o traço da escolhida.
local function Tabs(widget)
	local c = style.Accent()
	for i, tab in ipairs(widget.tabs) do
		if not current.seen[tab] then
			current.seen[tab] = true
			for _, key in ipairs({ "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do Hide(tab[key]) end
			Hide(tab:GetHighlightTexture())
			local parts = Box(tab, 6, -2, -6, 2, 0.17, 0.17, 0.19)
			Hover(tab, 7, -3, -7, 3)
			local line = Fill("line" .. i, tab, "ARTWORK")
			line:SetPoint("BOTTOMLEFT", 6, 2)
			line:SetPoint("BOTTOMRIGHT", -6, 2)
			line:SetHeight(2)
			line:SetColorTexture(c.r, c.g, c.b, 1)
			current.tabs = current.tabs or {}
			current.tabs[tab] = { parts = parts, line = line }
		end
		local look = current.tabs[tab]
		if tab.selected then
			look.parts[1]:SetColorTexture(0.1 + c.r * 0.25, 0.1 + c.g * 0.25, 0.1 + c.b * 0.25, 1)
			Edge(look.parts, c.r, c.g, c.b)
		else
			look.parts[1]:SetColorTexture(0.17, 0.17, 0.19, 1)
			Edge(look.parts, 0.38, 0.38, 0.42)
		end
		look.line:SetShown(tab.selected and true or false)
	end
end

--- Itens da lista à esquerda: criados e reaproveitados pela biblioteca a cada atualização.
local function Tree(widget)
	local c = style.Accent()
	for _, button in ipairs(widget.buttons) do
		if not current.seen[button] then
			current.seen[button] = true
			Hide(button:GetHighlightTexture())
			current.rows = current.rows or {}
			local line = Fill("row" .. tostring(button), button, "ARTWORK")
			line:SetPoint("TOPLEFT", 4, -1)
			line:SetPoint("BOTTOMLEFT", 4, 1)
			line:SetWidth(3)
			line:SetColorTexture(c.r, c.g, c.b, 1)
			current.rows[button] = { parts = Box(button, 4, -1, -4, 1, 0.13, 0.13, 0.145), line = line }
			Hover(button, 5, -2, -5, 2)
		end
		local row = current.rows[button]
		local on = button.selected and true or false
		if on then
			row.parts[1]:SetColorTexture(0.1 + c.r * 0.25, 0.1 + c.g * 0.25, 0.1 + c.b * 0.25, 1)
		else
			row.parts[1]:SetColorTexture(0.13, 0.13, 0.145, 1)
		end
		Edge(row.parts, on and c.r or 0.26, on and c.g or 0.26, on and c.b or 0.29)
		row.line:SetShown(on)
		if button.level == 1 then button:SetNormalFontObject("GameFontHighlight") end -- a biblioteca repõe a cada atualização
	end
end

--- Roda uma função com a peça como a atual, só se ela ainda estiver neste menu.
local function With(widget, fn)
	local skin = skins[widget]
	if not skin or not skin.on then return end
	local before = current
	current = skin
	fn(widget)
	current = before
end

--- Chama de novo a cada atualização da peça. O gancho fica nela para sempre, mas só age neste menu.
local function Follow(widget, method, fn)
	if current.followed then return end
	current.followed = true
	hooksecurefunc(widget, method, function() With(widget, fn) end)
end

local SKIN = {}

function SKIN.Frame(w)
	Backdrop(w.frame)
	for _, region in ipairs({ w.frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" and region:GetDrawLayer() == "OVERLAY" then Hide(region) end -- placa do título
	end
	ns.modules.backdrop.Add(w.frame, Box(w.frame, 0, 0, 0, 0, 0.06, 0.06, 0.065, math.max(0.94, ns.db.modernAlpha / 100))[1])
	Undo(function() ns.modules.backdrop.Remove(w.frame) end)
	Title(w.titletext)
	local c = style.Accent()
	local line = Fill("top", w.frame, "ARTWORK")
	line:SetPoint("TOPLEFT", 1, -1)
	line:SetPoint("TOPRIGHT", -1, -1)
	line:SetHeight(2)
	line:SetColorTexture(c.r, c.g, c.b, 1)
	Pane(w.statustext:GetParent(), 0.09)
	for _, child in ipairs({ w.frame:GetChildren() }) do
		if child:GetObjectType() == "Button" and child.Left and child.Middle then Button(child) end
	end
end

function SKIN.InlineGroup(w)
	Pane(w.content:GetParent(), 0.09)
	Title(w.titletext)
end

function SKIN.TabGroup(w)
	Pane(w.border, 0.08)
	Title(w.titletext)
	Tabs(w)
	Follow(w, "BuildTabs", Tabs)
	-- trocar de aba não refaz as abas, só chama SelectTab
	if not current.select then
		current.select = true
		hooksecurefunc(w, "SelectTab", function() With(w, Tabs) end)
	end
end

function SKIN.TreeGroup(w)
	Pane(w.treeframe, 0.08)
	Pane(w.border, 0.08)
	ScrollBar(w.scrollbar)
	Tree(w)
	Follow(w, "RefreshTree", Tree)
end

function SKIN.DropdownGroup(w)
	Pane(w.border, 0.08)
	Title(w.titletext)
	M.Dress(w.dropdown)
end

function SKIN.ScrollFrame(w)
	ScrollBar(w.scrollbar)
end

function SKIN.Button(w)
	Button(w.frame)
end

function SKIN.Keybinding(w)
	Button(w.button)
	Text(w.label)
end

function SKIN.CheckBox(w)
	Hide(w.checkbg)
	Hide(w.highlight)
	local c = style.Accent()
	local parts = Own("box", function()
		local made = style.Box(w.frame, 0, 0, 0, 0, 0.14, 0.14, 0.16)
		made[1]:ClearAllPoints()
		made[1]:SetPoint("CENTER", w.checkbg)
		made[1]:SetSize(16, 16)
		return made
	end)
	Edge(parts, 0.45, 0.45, 0.5)
	-- a marca é a da biblioteca, que a mostra e esconde; ela mesma repõe a textura quando a peça volta a ser usada
	w.check:SetColorTexture(c.r, c.g, c.b, 1)
	w.check:SetBlendMode("BLEND")
	w.check:ClearAllPoints()
	w.check:SetPoint("CENTER", w.checkbg)
	w.check:SetSize(10, 10)
	Undo(function()
		w.check:ClearAllPoints()
		w.check:SetAllPoints(w.checkbg)
	end)
end

function SKIN.Slider(w)
	Backdrop(w.slider)
	Edge(Box(w.slider, 0, -5, 0, 5, 0.2, 0.2, 0.22), 0.3, 0.3, 0.34)
	Thumb(w.slider, 8, 15)
	Backdrop(w.editbox)
	Edge(Box(w.editbox, 0, 0, 0, 0, 0.14, 0.14, 0.16), 0.32, 0.32, 0.36)
	Text(w.label)
end

function SKIN.EditBox(w)
	Hide(w.editbox.Left)
	Hide(w.editbox.Middle)
	Hide(w.editbox.Right)
	Edge(Box(w.editbox, -6, 0, 0, 0, 0.14, 0.14, 0.16), 0.38, 0.38, 0.42)
	Button(w.button)
	Text(w.label)
end

function SKIN.MultiLineEditBox(w)
	Pane(w.scrollBG, 0.09)
	ScrollBar(w.scrollBar)
	Button(w.button)
	Text(w.label)
end

function SKIN.Dropdown(w)
	local name = w.dropdown:GetName()
	for _, side in ipairs({ "Left", "Middle", "Right" }) do Hide(w.dropdown[side] or name and _G[name .. side]) end
	Drop(w.frame, w.button)
	Hover(w.button_cover, 1, -1, -1, 2)
	Text(w.label)
	if w.pullout then M.Dress(w.pullout) end
end

SKIN["Dropdown-Pullout"] = function(w)
	Backdrop(w.frame)
	Edge(Box(w.frame, 0, 0, 0, 0, 0.08, 0.08, 0.09), 0.38, 0.38, 0.42)
end

--- Listas de fonte e textura.
local function Media(w)
	local frame = w.frame
	Hide(frame.DLeft)
	Hide(frame.DMiddle)
	Hide(frame.DRight)
	Drop(frame, frame.dropButton)
	Text(frame.label)
end
SKIN.LSM30_Font, SKIN.LSM30_Statusbar = Media, Media

function SKIN.ColorPicker(w)
	-- a cor escolhida continua sendo a da biblioteca, aplicada por cima do branco
	w.colorSwatch:SetColorTexture(1, 1, 1, 1)
	local parts = Own("box", function()
		local made = style.Box(w.frame, 0, 0, 0, 0, 0.14, 0.14, 0.16)
		made[1]:ClearAllPoints()
		made[1]:SetPoint("TOPLEFT", w.colorSwatch, -1, 1)
		made[1]:SetPoint("BOTTOMRIGHT", w.colorSwatch, 1, -1)
		return made
	end)
	Edge(parts, 0.45, 0.45, 0.5)
	Undo(function() w.colorSwatch:SetTexture(130939) end) -- Interface\ChatFrame\ChatFrameColorSwatch
end

function SKIN.Heading(w)
	local c = style.Accent()
	for _, side in ipairs({ "left", "right" }) do
		Hide(w[side])
		local line = Fill(side, w.frame, "ARTWORK")
		line:SetPoint("LEFT", w[side])
		line:SetPoint("RIGHT", w[side])
		line:SetHeight(1)
		line:SetColorTexture(c.r, c.g, c.b, 0.5)
	end
	Title(w.label)
end

-- Vestir e devolver ---------------------------------------------------------------------------------

--- Devolve a peça como a biblioteca a entregou.
function M.Undress(widget)
	local skin = skins[widget]
	if not skin or not skin.on then return end
	skin.on = false
	for i = #skin.undo, 1, -1 do skin.undo[i]() end
	skin.undo, skin.seen = {}, {}
	for _, parts in pairs(skin.made) do
		for _, texture in ipairs(parts) do texture:Hide() end
	end
end

--- Veste uma peça e tudo o que está dentro dela.
function M.Dress(widget)
	local skin = skins[widget]
	local fn = SKIN[widget.type]
	if fn and not (skin and skin.on) then
		if not skin then
			skin = { made = {}, undo = {}, seen = {} }
			skins[widget] = skin
		end
		skin.on = true
		local before = current
		current = skin
		xpcall(fn, geterrorhandler(), widget) -- uma peça diferente do esperado não pode parar o menu
		current = before
	end
	if widget.children then
		for _, child in ipairs(widget.children) do M.Dress(child) end
	end
end

function M.Running()
	return ns.modules.windows.Running() and not ns.db.windowsOff.bge and C_AddOns.IsAddOnLoaded("MVSM-UI_BGE")
end

function M.Init()
	if not M.Running() or not LibStub then return end
	local gui, dialog = LibStub("AceGUI-3.0", true), LibStub("AceConfigDialog-3.0", true)
	if not gui or not dialog then return end
	hooksecurefunc(gui, "Release", function(_, widget) M.Undress(widget) end)
	-- a biblioteca monta por aqui cada página, aba e grupo do menu
	hooksecurefunc(dialog, "FeedGroup", function(_, app, _, container)
		if app == M.APP then M.Dress(container) end
	end)
	local bge = BattleGroundEnemies
	if bge and bge.ImportExportFrameSetupForMode then
		hooksecurefunc(bge, "ImportExportFrameSetupForMode", function(self)
			if self.ImportExportFrame then M.Dress(self.ImportExportFrame) end
		end)
	end
end
