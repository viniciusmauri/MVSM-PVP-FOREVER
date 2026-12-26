-- Visual moderno em todas as janelas do jogo. Em vez de uma receita por tela, reconhece as peças que o jogo
-- repete em todas elas (moldura, botão, aba, caixa de texto, lista, barra de rolagem, caixa de marcar, item) e
-- veste cada uma. Só aparência: transparência, cor e texturas próprias; nada é movido, clicado ou substituído.
-- Leve: uma janela só é vestida quando abre; nada roda com as janelas fechadas nem em combate.
local _, ns = ...

local M = {}
ns.modules.windows = M
local style, backdrop, lines = ns.modules.style, ns.modules.backdrop, ns.modules.lines

-- grupo (chave da opção), nome na opção e janelas. O que não está aqui e abre como janela do jogo cai em "other".
M.GROUPS = {
	{ "character", "Personagem e equipamento", { "CharacterFrame", "InspectFrame", "DressUpFrame", "SideDressUpFrame", "GearManagerPopupFrame",
		"TokenDetailFrame", "CurrencyTransferMenu", "CurrencyTransferLog", "ItemSocketingFrame", "ItemUpgradeFrame",
		"ItemInteractionFrame", "ScrappingMachineFrame", "ObliterumForgeFrame", "AzeriteEssenceUI", "AzeriteRespecFrame", "AzeriteEmpoweredItemUI" } },
	{ "talents", "Talentos e magias", { "PlayerSpellsFrame", "HeroTalentsSelectionDialog", "ClassTalentLoadoutImportDialog",
		"ClassTalentLoadoutEditDialog", "ClassTalentLoadoutCreateDialog", "GenericTraitFrame", "ClassTrainerFrame", "ClickBindingFrame",
		"CooldownViewerSettings" } },
	{ "professions", "Profissões", { "ProfessionsFrame", "ProfessionsCustomerOrdersFrame", "InspectRecipeFrame", "SkillsFrame", "PetStableFrame",
		"ArchaeologyFrame" } },
	{ "collections", "Coleções e transmog", { "CollectionsJournal", "TransmogFrame" } },
	{ "map", "Mapa e missões", { "WorldMapFrame", "QuestMapFrame", "QuestLogPopupDetailFrame", "QuestFrame", "FlightMapFrame", "TaxiFrame",
		"AdventureMapQuestChoiceDialog" } },
	{ "npc", "Conversa, vendedor e troca", { "GossipFrame", "MerchantFrame", "TradeFrame", "ItemTextFrame", "PetitionFrame",
		"GuildRegistrarFrame", "TabardFrame", "BlackMarketFrame", "PlayerChoiceFrame", "ChromieTimeFrame", "AlliedRacesFrame" } },
	{ "bank", "Bolsas e bancos", { "ContainerFrameCombinedBags", "BankFrame", "GuildBankFrame", "GuildBankPopupFrame", "StackSplitFrame" } },
	{ "mail", "Correio e leilões", { "MailFrame", "OpenMailFrame", "AuctionHouseFrame" } },
	{ "social", "Amigos e guilda", { "FriendsFrame", "SocialUIFrame", "AddFriendFrame", "FriendsFriendsFrame", "RaidInfoFrame", "CommunitiesFrame",
		"CommunitiesAvatarPickerDialog", "CommunitiesTicketManagerDialog", "CommunitiesSettingsDialog", "CommunitiesGuildNewsFiltersFrame",
		"CommunitiesGuildTextEditFrame", "CommunitiesGuildLogFrame", "GuildControlUI", "GuildInviteFrame", "ChannelFrame", "CreateChannelPopup",
		"RecruitAFriendRewardsFrame", "RecruitAFriendRecruitmentFrame", "ReportFrame", "BattleNetInviteFrame", "BNToastFrame" } },
	{ "group", "Grupo e PvP", { "LFGParentFrame", "LFGListingFrame", "LFGBrowseFrame", "PVPRankFrame",
		"LFGInvitePopup", "PVPReadyDialog", "PVPRoleCheckPopup", "ReadyCheckFrame", "RolePollPopup", "PVPMatchScoreboard",
		"PVPMatchResults", "QuickJoinRoleSelectionFrame", "QueueStatusFrame" } },
	{ "journal", "Guias, conquistas e calendário", { "AchievementFrame", "WeeklyRewardsFrame", "CalendarFrame",
		"CalendarViewHolidayFrame", "CalendarViewRaidFrame", "CalendarViewEventFrame", "CalendarCreateEventFrame", "CalendarMassInviteFrame",
		"CalendarEventPickerFrame", "CalendarTexturePickerFrame", "LegacySystemFrame", "GuideFrame" } },
	{ "settings", "Opções, macros e ajuda", { "SettingsPanel", "AddonList", "AddonDialog", "MacroFrame", "MacroPopupFrame", "HelpFrame",
		"ChatConfigFrame", "ColorPickerFrame", "TimeManagerFrame", "QuickKeybindFrame", "EditModeManagerFrame", "EditModeSystemSettingsDialog",
		"EditModeLayoutDialog", "EditModeImportLayoutDialog", "EditModeUnsavedChangesDialog" } },
	{ "loot", "Saque e recompensas", { "LootFrame", "GroupLootHistoryFrame", "GroupLootFrame1", "GroupLootFrame2", "GroupLootFrame3",
		"GroupLootFrame4", "BonusRollFrame", "DeathRecapFrame" } },
	{ "popup", "Janelas de aviso", { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "BasicMessageDialog", "GhostFrame",
		"TicketStatusFrame" } },
	{ "menu", "Menus de opções e clique direito", {} },
	{ "tooltip", "Tooltips", {} },
	{ "bge", "Menu do MVSM BGE", {} },
	{ "other", "Todas as outras janelas", {} },
}

local group = {} -- janela -> grupo
for _, entry in ipairs(M.GROUPS) do
	for _, name in ipairs(entry[3]) do group[name] = entry[1] end
end
for i = 1, 13 do group["ContainerFrame" .. i] = "bank" end

--- Diz se o visual da janela (ou de um grupo de opções) foi desligado. Aceita "Janela.Parte" e "JanelaParte".
function M.Off(name)
	local off = ns.db.windowsOff
	if not next(off) then return false end
	name = name:match("^[^.]+")
	if group[name] then return off[group[name]] or false end
	if name:find("^PVE") then return off.group or false end
	if name:find("^PaperDoll") or name:find("^Character") or name:find("^Inspect") then return off.character or false end
	return off[name] or false
end

-- Arte ----------------------------------------------------------------------------------------------

-- pedaços de nome de atlas ou arquivo. Só moldura e fundo de enfeite: papel com texto escuro fica, senão não se lê
M.HIDE = { "ui%-frame%-", "ui%-background%-rock", "ui%-background%-marble", "uiframe", "questlog%-main%-background", "questlog%-frame",
	"questlog_line", "auctionhouse%-background", "auctionhouse%-nav%-button%-tertiary", "craftingorders%-categories", "professions%-background",
	"profession%-background", "professions%-qualitypane%-bg", "professions%-minimizedview", "character%-panel%-background", "common%-insideframe",
	"insetshadow", "filigree", "housing%-basic%-panel", "activities%-container", "activities%-background", "activities%-divider",
	"transmog%-tabs%-frame", "transmog%-outfit%-darkbg", "transfer%-panel%-background", "transfer%-log%-background", "groupfinder%-background$",
	"pvpqueue%-sidebar%-background", "pvpscoreboard%-background", "pvpscoreboard%-header", "bluemenu", "whoframe%-columntabs",
	"communities%-widebackground", "guildfinder%-card$", "macropopup", "ui%-stables%-footer", "ui%-stables%-subheader", "pet%-list%-bg",
	"ui%-mailframebg", "mailitemborder", "ui%-classtrainer%-horizontalbar", "ui%-lfg%-separator", "ui%-lfg%-bluebg",
	"ui%-guildbankframe%-slots", "guildvaultbg", "guildbankframe", "ui%-character%-scrollbar", "ui%-questitemnameframe", "questitemborder",
	"ui%-auctionitemnameframe", "ui%-merchant%-labelslots", "ui%-tradeframe", "woodframe", "blackmarketbackground", "options_innerframe",
	"evergreen%-weeklyrewards%-frame%-back", "evergreen%-weeklyrewards%-divider", "ui%-achievement%-borders", "ui%-achievement%-woodborder",
	"ui%-achievement%-metalborder", "ui%-achievement%-header", "ui%-achievement%-rightddlinset", "adventureguide%-pane", "mountequipment%-background",
	"ui%-goldborder", "ui%-dialogbox", "dialogbox%-header", "calendarframe_topandbottom", "calendarframe_sides" }
-- exceções: papel com texto escuro, ícones, realces e cores que informam alguma coisa
M.KEEP = { "choice", "bossportrait", "legionartifact", "jailerstower", "oribos", "dastardlyduos", "delves%-notification", "talebound",
	"progressbar", "enchanticon", "highlight", "newtab", "guildbankframe%-tab", "emblemborder", "dialogbox%-button", "goldbutton", "talents%-",
	"runecarving", "ui%-hud%-", "cyphersetupgrade", "loottoast", "toast%-", "reward%-green", "legacy%-tree", "qualitybar", "world%-quest", "selected" }
-- enfeite que ajuda a ler a tela: fica, mas sem o dourado
M.GRAY = { "redbutton", "minimal%-scrollbar", "common%-dropdown", "collapseexpand", "recipe%-header", "listexpand", "collapsibleheader",
	"questlog%-tab", "sidetab", "ui%-scrollbar", "arrow%-", "minimal_sliderbar_button_", "%-divider", "questlog%-icon%-shrink", "questlog%-icon%-expand" }
-- fundo de linha de lista: vira uma faixa clara e discreta
M.ROW = { "buttonbackground", "searchrowbg", "_search%-rowbg", "friends%-card", "auctionhouse%-rowstripe",
	"ui%-achievement%-category%-background", "listitem%-bg", "looting_itemcard_bg", "communitiesfinder%-card",
	"pet%-list%-default", "guildframe", "trainertextures" }
-- arte de altura fixa, maior que a linha a que pertence: lisa, viraria um bloco que não acompanha a lista
M.CLEAR = { "options_categoryheader", "auctionhouse%-nav%-button$", "auctionhouse%-nav%-button%-secondary$" }
-- linha escolhida e linha sob o mouse: uma cor de destaque só, em todas as listas
M.PICK = { "auctionhouse%-nav%-button.*%-select$", "auctionhouse%-ui%-row%-select$" }
M.OVER = { "auctionhouse%-nav%-button.*%-highlight$", "auctionhouse%-ui%-row%-highlight$" }
M.LINE = { "options_horizontaldivider" } -- separador: um filete de 1 pixel

local seen = setmetatable({}, { __mode = "k" }) -- o que já foi vestido; nunca um campo no quadro do jogo
local fonts

--- Nome do atlas ou arquivo de uma textura, em minúsculas e com as barras trocadas.
local function Art(texture)
	local name = texture:GetAtlas()
	if issecretvalue(name) then return end -- segredo não pode ser testado nem comparado
	if not name and texture.GetTextureFilePath then name = texture:GetTextureFilePath() end
	if issecretvalue(name) or type(name) ~= "string" then return end
	return name:lower():match("([^\\/]+)$")
end

local function Match(name, list)
	for _, pattern in ipairs(list) do
		if name:find(pattern) then return true end
	end
	return false
end

local kinds = {} -- cada nome de arte só é comparado com as listas uma vez

-- vêm antes das exceções: o nome delas também tem "highlight"
local FIRST = { { "clear", "CLEAR" }, { "pick", "PICK" }, { "over", "OVER" }, { "line", "LINE" } }

--- O que fazer com uma textura: "clear", "pick", "over", "line", "hide", "row", "gray" ou false.
function M.Kind(name)
	local kind = kinds[name]
	if kind == nil then
		for _, entry in ipairs(FIRST) do
			if Match(name, M[entry[2]]) then kind = entry[1] break end
		end
		kind = kind or not Match(name, M.KEEP) and (Match(name, M.HIDE) and "hide" or Match(name, M.ROW) and "row" or Match(name, M.GRAY) and "gray") or false
		kinds[name] = kind
	end
	return kind
end

--- Troca a arte por cor lisa. Devolve false quando a arte não é desse tipo.
local function Flat(texture, kind)
	if kind == "row" then
		texture:SetColorTexture(1, 1, 1, 0.05)
	elseif kind == "clear" then
		texture:SetColorTexture(0, 0, 0, 0) -- cor, e não alfa: o jogo repõe o alfa ao reaproveitar a linha
	elseif kind == "pick" then
		local c = style.Accent()
		texture:SetColorTexture(c.r, c.g, c.b, 0.22)
	elseif kind == "over" then
		texture:SetColorTexture(1, 1, 1, 0.07)
	else
		return false
	end
	return true
end

--- O jogo põe a arte de novo quando a linha passa a mostrar outra coisa.
local function Again(texture, atlas)
	if issecretvalue(atlas) or type(atlas) ~= "string" then return end
	Flat(texture, M.Kind(atlas:lower()))
end

local TALL = 150 -- acima disso não é linha, é o fundo de uma lista inteira

--- Tipo de uma textura de linha, conforme o papel e o tamanho dela. A arte pode ser mais alta que a linha.
local function Fit(texture)
	local row = texture:GetParent()
	if row then
		if row.lock == texture or row.Lock == texture or row.icon == texture then return end -- cadeado e ícone no mesmo arquivo do fundo
		if row.selectedTex == texture then return "pick" end
		local height, limit = texture:GetHeight(), row:GetHeight()
		if height > TALL then return "clear" end
		if limit > 0 and height > limit then texture:SetHeight(limit - 1) end
	end
	return "row"
end

local function Paint(texture)
	if seen[texture] or texture:IsForbidden() then return end
	seen[texture] = true
	local name = Art(texture)
	local kind = name and M.Kind(name)
	if kind == "row" then kind = Fit(texture) end
	if Flat(texture, kind) then
		hooksecurefunc(texture, "SetAtlas", Again)
	elseif kind == "line" then
		texture:SetColorTexture(1, 1, 1, 0.12)
		texture:SetHeight(1)
	elseif kind == "hide" then
		texture:SetAlpha(0)
	elseif kind == "gray" then
		texture:SetDesaturated(true)
	end
end

local function PaintAll(...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region:GetObjectType() == "Texture" then Paint(region) end
	end
end

local function Hide(part)
	if type(part) == "table" and part.SetAlpha then part:SetAlpha(0) end
end

local function IsTexture(part)
	return type(part) == "table" and part.GetObjectType and part:GetObjectType() == "Texture"
end

local function HideKeys(frame, ...)
	for i = 1, select("#", ...) do Hide(frame[(select(i, ...))]) end
end

--- Quadro que calcula o próprio tamanho pelos filhos: uma textura nossa ali entraria na conta e contaminaria o jogo.
local function IsLayout(frame)
	return frame.GetLayoutChildren ~= nil
end

local boxed = setmetatable({}, { __mode = "k" }) -- quadro que já ganhou caixa -> o fundo dela

local function Box(frame, ...)
	local parts = style.Box(frame, ...)
	boxed[frame] = parts[1]
	return parts
end

-- Peças ---------------------------------------------------------------------------------------------

local CORNERS = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }
local THIN = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder", "Bg" }

--- Moldura de nove pedaços. Acima do conteúdo só desenha o contorno, para não tapar a janela.
local function NineSlice(frame)
	for _, key in ipairs(CORNERS) do Hide(frame[key]) end
	Hide(frame.Bg)
	if IsLayout(frame) then return end
	local parent = frame:GetParent()
	local over = parent and frame:GetFrameLevel() > parent:GetFrameLevel() + 1
	local back = Box(frame, 2, -2, -2, 2, 0.06, 0.06, 0.065, over and 0 or ns.db.modernAlpha / 100)[1]
	if not over then backdrop.Panel(frame, back) end
end

local FONTS = { GameFontNormal = "GameFontHighlight", GameFontNormalSmall = "GameFontHighlightSmall", GameFontNormalLarge = "GameFontHighlightLarge" }

--- Troca o texto dourado do botão pelo branco de mesmo tamanho.
local function White(button)
	if not fonts then
		fonts = {}
		for from, to in pairs(FONTS) do
			if _G[from] and _G[to] then fonts[_G[from]] = _G[to] end
		end
	end
	local font = button:GetNormalFontObject()
	if font and fonts[font] then button:SetNormalFontObject(fonts[font]) end
end

--- Botão vermelho ou cinza do jogo, em qualquer tamanho.
local function Button(button)
	HideKeys(button, "Left", "Middle", "Right", "Center")
	Hide(button:GetHighlightTexture())
	Box(button, 0, 0, 0, 0)
	style.Hover(button, 1, -1, -1, 1)
	White(button)
end

local STRETCH = { "TopLeft", "TopMiddle", "TopRight", "MiddleLeft", "MiddleMiddle", "MiddleRight", "BottomLeft", "BottomMiddle", "BottomRight" }

--- Botão prateado de nove pedaços: campos de atalho e botões pequenos. O jogo usa o alfa do realce para dizer
--- qual campo espera a tecla, então ali só a cor muda.
local function Stretch(button)
	HideKeys(button, unpack(STRETCH))
	Box(button, 1, 0, -1, 0)
	local c = style.Accent()
	for alpha, glow in pairs({ [0.25] = button:GetHighlightTexture(), [0.45] = button.SelectedHighlight }) do
		seen[glow] = true
		glow:SetColorTexture(c.r, c.g, c.b, alpha)
		glow:ClearAllPoints()
		glow:SetPoint("TOPLEFT", 2, -1)
		glow:SetPoint("BOTTOMRIGHT", -2, 1)
	end
	White(button)
end

local TEXT, QUIET = 0.87, 0.68 -- texto comum e texto de item não escolhido

local function Tone(text, shade)
	text:SetTextColor(shade, shade, shade)
end

--- Aba das Opções: texto no meio da caixa (o jogo o cola embaixo) e traço de destaque só na escolhida.
local function PlainTab(tab)
	HideKeys(tab, "Left", "Middle", "Right")
	Box(tab, 0, -6, 0, 7)
	style.Hover(tab, 1, -7, -1, 8)
	local c = style.Accent()
	local mark = tab:CreateTexture(nil, "ARTWORK")
	mark:SetPoint("BOTTOMLEFT", 1, 8)
	mark:SetPoint("BOTTOMRIGHT", -1, 8)
	mark:SetHeight(2)
	mark:SetColorTexture(c.r, c.g, c.b, 1)
	local function Update()
		local selected = tab:IsSelected() and true or false
		mark:SetShown(selected)
		tab.Text:ClearAllPoints()
		tab.Text:SetPoint("CENTER")
		Tone(tab.Text, (selected or tab:IsMouseOver()) and 1 or QUIET)
	end
	hooksecurefunc(tab, "OnSelected", Update)
	tab:HookScript("OnEnter", Update)
	tab:HookScript("OnLeave", Update)
	Update()
end

--- Linha do menu das Opções: um botão por linha; a escolhida na cor de destaque, sem o brilho dourado.
local function MenuRow(row)
	local art = row.Texture
	local active = art:IsShown() and Art(art) == "options_list_active"
	seen[art] = true
	art:SetAlpha(0)
	lines.Add(row, true, 0, 0, 0, 0)
	local function Update(_, selected)
		selected = selected and true or false
		local over = row.over and true or false
		lines.Choose(row, selected, over)
		Tone(row.Label, (selected or over) and 1 or TEXT)
	end
	hooksecurefunc(row, "UpdateStateInternal", Update)
	Update(row, active)
	local sign = row.Toggle:GetNormalTexture()
	if sign then sign:SetDesaturated(true) end
end

--- Título que abre e fecha uma seção: caixa lisa e um sinal no lugar da ponta desenhada.
local function Section(button)
	HideKeys(button, "Left", "Middle", "Right", "HighlightLeft", "HighlightMiddle", "HighlightRight")
	for _, region in ipairs({ button:GetRegions() }) do
		if IsTexture(region) and (Art(region) or ""):find("options_listexpand") then Hide(region) end
	end
	local bottom = button:GetHeight() > 28 and 5 or 1 -- nas Opções a caixa sobra embaixo do texto
	Box(button, 0, -1, 0, bottom)
	style.Hover(button, 1, -2, -1, bottom + 1)
	local sign = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	sign:SetPoint("RIGHT", -10, bottom > 1 and 2 or 0)
	local function Update(_, atlas)
		if issecretvalue(atlas) or type(atlas) ~= "string" then return end
		sign:SetText(atlas:lower():find("expanded") and "-" or "+")
	end
	hooksecurefunc(button.Right, "SetAtlas", Update)
	Update(nil, Art(button.Right))
end

--- Barra deslizante: trilho fino, a parte já percorrida na cor de destaque e um puxador liso.
local function Slider(slider)
	HideKeys(slider, "Left", "Middle", "Right")
	local c, thumb = style.Accent(), slider.Thumb
	for i, layer in ipairs({ "BACKGROUND", "BORDER", "ARTWORK" }) do -- contorno, trilho e parte percorrida
		local line = slider:CreateTexture(nil, layer)
		line:SetPoint("LEFT", i == 1 and 0 or 1, 0)
		if i == 3 then line:SetPoint("RIGHT", thumb, "CENTER") else line:SetPoint("RIGHT", i == 1 and 0 or -1, 0) end
		line:SetHeight(i == 1 and 6 or 4)
		if i == 1 then line:SetColorTexture(0, 0, 0, 1) elseif i == 2 then line:SetColorTexture(0.2, 0.2, 0.21, 1) else line:SetColorTexture(c.r, c.g, c.b, 1) end
	end
	thumb:SetColorTexture(0.9, 0.9, 0.9, 1)
	thumb:SetSize(8, 16)
end

local VALUES = { "LeftText", "RightText", "TopText", "MinText", "MaxText" }

--- Números em volta da barra deslizante: brancos; desligada, continua o cinza do jogo.
local function SliderValues(frame)
	local function Update(_, enabled)
		if not enabled then return end
		for _, key in ipairs(VALUES) do
			if frame[key] then frame[key]:SetVertexColor(TEXT, TEXT, TEXT) end
		end
	end
	hooksecurefunc(frame, "SetEnabled", Update)
	Update(frame, frame.sliderEnabled ~= false)
end

--- Lista suspensa. O texto dourado de um dos modelos do jogo volta a cada mudança de estado.
local function Dropdown(button)
	ns.Flat(button, "dropdown")
	if IsTexture(button.Arrow) then button.Arrow:SetDesaturated(true) end
	if not (button.GetBackgroundAtlas and button.OnButtonStateChanged and button.Text) then return end
	local function Update()
		if button:IsEnabled() then Tone(button.Text, TEXT) end
	end
	hooksecurefunc(button, "OnButtonStateChanged", Update)
	Update()
end

--- Seta ao lado de uma lista suspensa.
local function Stepper(button)
	Hide(button.Background)
	Box(button, 0, 0, 0, 0)
	style.Hover(button, 1, -1, -1, 1)
	button.Icon:SetDesaturated(true)
end

--- Linha de opção: nome em cinza claro. Desligada, continua o cinza do jogo.
local function OptionRow(row)
	local function Update(_, enabled)
		if enabled then Tone(row.Text, TEXT) end
	end
	hooksecurefunc(row, "DisplayEnabled", Update)
	local _, _, blue = row.Text:GetTextColor()
	Update(row, not issecretvalue(blue) and blue < 0.2) -- dourado: ligada
end

--- Aviso de novidade: só o texto, sem o brilho azul.
local function NewTag(tag)
	seen[tag.Glow] = true
	tag.Glow:SetColorTexture(0, 0, 0, 0) -- uma animação mexe no alfa dele
	Hide(tag.BGLabel)
	Tone(tag.Label, TEXT)
	tag.Label:SetShadowColor(0, 0, 0, 1)
end

--- Aba: o próprio jogo mostra e esconde as peças "Active"; a do meio vira o traço da aba escolhida.
local function Tab(tab)
	HideKeys(tab, "Left", "Middle", "Right", "LeftActive", "RightActive", "LeftHighlight", "MiddleHighlight", "RightHighlight")
	Box(tab, 2, -2, -2, 2)
	style.Hover(tab, 3, -3, -3, 3)
	local c = style.Accent()
	local mark = tab.MiddleActive
	mark:SetColorTexture(c.r, c.g, c.b, 1)
	mark:ClearAllPoints()
	mark:SetPoint("BOTTOMLEFT", 3, 3)
	mark:SetPoint("BOTTOMRIGHT", -3, 3)
	mark:SetHeight(2)
end

--- Caixa de marcar: quadrado escuro, cheio na cor de destaque quando ligada.
local function Check(box)
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do Hide(box[get](box)) end
	local inset = math.max(1, math.floor(math.min(box:GetSize()) * 0.2))
	Box(box, inset, -inset, -inset, inset)
	style.Hover(box, inset, -inset, -inset, inset)
	local c = style.Accent()
	for i, mark in ipairs({ box:GetCheckedTexture() or false, box.GetDisabledCheckedTexture and box:GetDisabledCheckedTexture() or false }) do
		if mark then
			local shade = i == 1 and 1 or 0.4
			mark:SetColorTexture(c.r * shade, c.g * shade, c.b * shade, 1)
			mark:ClearAllPoints()
			mark:SetPoint("TOPLEFT", inset + 2, -inset - 2)
			mark:SetPoint("BOTTOMRIGHT", -inset - 2, inset + 2)
		end
	end
end

--- Barra de rolagem: puxador fino e cinza; não é informação, então não leva a cor de destaque.
local function ScrollBar(bar)
	Hide(bar.Backplate)
	Hide(bar.Background)
	HideKeys(bar, "Back", "Forward") -- setas: continuam clicáveis
	HideKeys(bar.Track, "Begin", "Middle", "End")
	local thumb = bar.Track.Thumb or bar.Thumb
	if not thumb then return end
	HideKeys(thumb, "Begin", "Middle", "End")
	local fill = thumb:CreateTexture(nil, "ARTWORK")
	fill:SetPoint("TOP")
	fill:SetPoint("BOTTOM")
	fill:SetWidth(5)
	fill:SetColorTexture(1, 1, 1, 0.3)
end

M.ScrollBar = ScrollBar

local function OldScrollBar(bar)
	Hide(bar.ScrollUpButton)
	Hide(bar.ScrollDownButton)
	bar.ThumbTexture:SetColorTexture(1, 1, 1, 0.3)
	bar.ThumbTexture:SetSize(6, 32)
end

--- Botão de item: ícone sem a borda arredondada; a cor de raridade continua sendo a do jogo.
local function Item(button, icon)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	Hide(button.GetNormalTexture and button:GetNormalTexture())
	Box(button, 0, 0, 0, 0) -- o espaço vazio continua visível
end

local INPUT = { "TopLeftTex", "TopRightTex", "TopTex", "BottomLeftTex", "BottomRightTex", "BottomTex", "LeftTex", "RightTex", "MiddleTex" }

local function IsNineSlice(frame)
	return IsTexture(frame.TopLeftCorner) and IsTexture(frame.TopEdge)
end

local function IsCheck(button)
	local normal = button:GetNormalTexture()
	local name = normal and Art(normal)
	return name and (name:find("checkbox") or name:find("check%-box") or name:find("ticksquare")) and true or false
end

-- Linhas e colunas -----------------------------------------------------------------------------------

-- como cada lista do jogo chama a textura da linha escolhida
local CHOSEN = { "SelectedTexture", "selectedTexture", "Selected", "selected", "SelectedBar", "Selection", "SelectedHighlight", "selectedTex",
	"SelectedOverlay", "selectedHighlight" }
local CLICK = { Button = true, CheckButton = true, DropdownButton = true, ItemButton = true, EditBox = true, Slider = true, EventButton = true }
local TILE = 2.2 -- mais estreito que isto não é linha, é um quadro de uma grade

--- Título e espaço entre grupos também chegam como linha de lista; só o que se clica ou traz rótulo e valor ganha bloco.
local function IsLine(row, kind)
	if CLICK[kind] then return true end
	local texts = 0
	for _, region in ipairs({ row:GetRegions() }) do
		if region:GetObjectType() == "FontString" then texts = texts + 1 end
	end
	if texts > 1 or row.DisplayEnabled then return true end
	local cells = { row:GetChildren() }
	for _, child in ipairs(cells) do
		if CLICK[child:GetObjectType()] then return true end
	end
	return #cells > 2 -- linha de tabela: cada coluna é um quadro
end

--- Textura de linha escolhida na cor de destaque. O jogo continua mostrando e escondendo.
local function Chosen(texture, alpha)
	local c = style.Accent()
	seen[texture] = true
	texture:SetColorTexture(c.r, c.g, c.b, alpha)
	texture:SetVertexColor(1, 1, 1)
	texture:SetBlendMode("BLEND")
end

--- A linha escolhida pinta o próprio bloco; row é quem tem o bloco, owner é quem tem as texturas do jogo.
local function PickLine(row, owner)
	local found
	for _, key in ipairs(CHOSEN) do
		local texture = owner[key]
		if IsTexture(texture) then
			found = true
			local function Show() lines.Choose(row, texture:IsShown()) end
			local function Clear() Chosen(texture, 0) end
			Clear()
			hooksecurefunc(texture, "SetAtlas", Clear)
			hooksecurefunc(texture, "SetTexture", Clear)
			for _, method in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(texture, method, Show) end
			Show()
		end
	end
	if IsTexture(owner.HighlightBar) then Chosen(owner.HighlightBar, 0.15) end -- mouse em cima, nos conjuntos de equipamento
	-- sem textura própria, o jogo prende o realce do mouse na linha escolhida
	local glow = not found and owner.GetHighlightTexture and owner:GetHighlightTexture()
	if glow then Chosen(glow, 0.25) end
end

local lined = setmetatable({}, { __mode = "k" })

--- Bloco com contorno numa linha de lista. O jogo cria a linha antes de lhe dar tamanho: sem altura, fica para depois.
local function Line(row, menu)
	if lined[row] or row:IsForbidden() then return end
	local width, height = row:GetSize()
	if issecretvalue(width) or issecretvalue(height) or width <= 0 or height <= 0 then return end
	lined[row] = true
	local kind = row:GetObjectType()
	if boxed[row] or style.done[row] or IsLayout(row) or height < 12 or height > 110 or width < height * TILE or not IsLine(row, kind) then return end
	lines.Add(row, menu, 0, height > 18 and -1 or 0, 0, height > 18 and 1 or 0)
	Hide(row.ResultBG) -- faixa do jogo no Group Finder, por cima do bloco
	PickLine(row, row)
	if type(row.Button) == "table" and row.Button.GetHighlightTexture then PickLine(row, row.Button) end
end

--- Bordas de um quadro na tela; nil se o jogo ainda não as calculou.
local function Rect(frame)
	local left, bottom, width, height = frame:GetRect()
	if issecretvalue(left) or not left or issecretvalue(width) or width <= 0 then return end
	return left, bottom, width, height
end

--- Menu lateral: lista encostada na esquerda da janela e com menos da metade da largura dela.
local function IsMenu(list)
	local window = list
	while window:GetParent() and window:GetParent() ~= UIParent do window = window:GetParent() end
	local left, _, width = Rect(list)
	local edge, _, whole = Rect(window)
	return left and edge and left - edge < 60 and width < whole * 0.5 or false
end

--- Painel interno que já envolve a lista, se houver.
local function Panel(list)
	local left, bottom, width, height = Rect(list)
	if not left then return end
	for frame, back in pairs(boxed) do
		if IsNineSlice(frame) and frame:IsVisible() then
			local x, y, w, h = Rect(frame)
			if x and x <= left + 2 and y <= bottom + 2 and x + w >= left + width - 2 and y + h >= bottom + height - 2 and w - width < 70 and h - height < 90 then
				return back
			end
		end
	end
end

local cut = setmetatable({}, { __mode = "k" }) -- lista -> tem linhas encurtadas

--- Prévia do quadro de raide, nas Opções do jogo: ela fica por cima das linhas seguintes. Essas linhas terminam antes
--- dela, e a prévia ganha um bloco próprio na mesma altura. As linhas são reaproveitadas ao rolar: refaz a cada vez.
local function Preview(box, row)
	local left, bottom, width, height, edge, base, _, tall
	if row then
		left, bottom, width, height = Rect(row.RaidFrame)
		edge, base, _, tall = Rect(row)
	end
	if not (left and edge) then
		if cut[box] then
			cut[box] = nil
			box:ForEachFrame(function(other) lines.Cut(other, 0) end)
		end
		return
	end
	cut[box] = true
	local start, low, high = left - 14, bottom - 8, bottom + height + 24 -- 24: o rótulo "Prévia"
	local floor, ceiling = low, high
	box:ForEachFrame(function(other)
		if other == row then return end
		local x, y, w, h = Rect(other)
		local over = x and y < ceiling and y + h > floor
		if lines.Cut(other, over and math.max(0, x + w - start + 8) or 0) and over then
			low, high = math.min(low, y + 1), math.max(high, y + h - 1)
		end
	end)
	lines.Add(row)
	lines.Place(row, start - edge, high - base - tall, 0, low - base)
end

local columns = setmetatable({}, { __mode = "k" }) -- lista -> é menu lateral?

--- Separa a coluna de uma lista do resto da janela.
local function Column(list)
	if columns[list] ~= nil or not Rect(list) then return columns[list] end
	local host, parent = list, list:GetParent()
	-- a lista das Opções e parecidas: o quadro de fora, que inclui o título e a barra de rolagem
	if parent.ScrollBox == list and not IsLayout(parent) and not boxed[parent] and Rect(parent) then
		local _, _, width, height = Rect(list)
		local _, _, w, h = Rect(parent)
		if math.abs(w - width) < 70 and h - height < 80 then host = parent end
	end
	local menu = IsMenu(host)
	columns[list] = menu
	local back = Panel(list)
	if back then
		if menu then lines.Tint(back) end
	elseif not IsLayout(host) then
		local out = host == list and 0 or 4
		lines.Column(host, menu, -out, out, out, -out)
	end
	return menu
end

--- Janela com título: some a moldura inteira e entra o fundo liso.
local function IsWindow(frame)
	return type(frame.NineSlice) == "table" and (frame.TitleContainer or frame.TitleText or frame.PortraitContainer or frame.ClosePanelButton) and true or false
end

local ITEMS = { "^MerchantItem%d+$", "^MerchantBuyBackItem$", "^MailItem%d$", "^TradePlayerItem%d$", "^TradeRecipientItem%d$" }

--- Vendedor, correio e troca não usam lista: cada item é um quadro fixo, com nome.
local function IsItemLine(frame)
	local name = frame:GetName()
	return name and Match(name, ITEMS) or false
end

--- Reconhece um quadro e o veste. Devolve false para o que não se deve percorrer por dentro.
local function Dress(frame, kind)
	if IsTexture(frame.CustomBG) then HideKeys(frame, "CustomBG", "Border") end -- pedra no fundo do Group Finder
	if IsTexture(frame.BackgroundArt) then Hide(frame.BackgroundArt) end
	if kind == "Button" or kind == "DropdownButton" or kind == "CheckButton" or kind == "ItemButton" then
		local icon = frame.icon or frame.Icon
		if frame.IconBorder and IsTexture(icon) then
			Item(frame, icon)
		elseif IsTexture(frame.LeftActive) and IsTexture(frame.MiddleActive) then
			Tab(frame)
		elseif kind == "CheckButton" then
			if IsCheck(frame) then Check(frame) end
		elseif (kind == "DropdownButton" or frame.IsMenuOpen) and IsTexture(frame.Background) then
			Dropdown(frame) -- o jogo diz "Button" para esse tipo
		elseif frame.normalAtlas and IsTexture(frame.Background) and IsTexture(frame.Icon) then
			Stepper(frame)
		elseif IsTexture(frame.StorylineTexture) and frame.Checkbox then
			lines.Add(frame, nil, 0, 0, 0, 0) -- título de missão no registro
		elseif frame.UpdateStateInternal and IsTexture(frame.Texture) and frame.Label and frame.Toggle then
			MenuRow(frame)
		elseif IsTexture(frame.TopLeft) and IsTexture(frame.MiddleMiddle) then
			Stretch(frame)
		elseif frame.selectedLeftTexture and frame.OnSelected and IsTexture(frame.Left) and frame.Text then
			PlainTab(frame)
		elseif IsTexture(frame.Left) and IsTexture(frame.Right) and (Art(frame.Left) or ""):find("options_listexpand") then
			Section(frame)
		elseif IsTexture(frame.Left) and IsTexture(frame.Right) and (IsTexture(frame.Middle) or IsTexture(frame.Center)) then
			Button(frame)
		else
			local normal = frame:GetNormalTexture()
			local name = normal and Art(normal)
			if name and (name:find("redbutton%-exit") or name:find("ui%-panel%-minimizebutton")) then
				ns.Flat(frame, "close")
			elseif name and (name:find("dialogbox%-button%-") or name:find("ui%-panel%-button%-")) then
				for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do Hide(frame[get](frame)) end
				Button(frame) -- janelas de aviso: uma textura só por estado
			end
		end
	elseif kind == "EditBox" then
		if IsTexture(frame.Left) and IsTexture(frame.Right) then ns.Flat(frame, "input") end
		if type(frame.Instructions) == "table" and frame.Instructions.SetTextColor then Tone(frame.Instructions, QUIET) end
	elseif frame.Track and (frame.Track.Thumb or frame.Thumb) then
		ScrollBar(frame)
	elseif kind == "Slider" and frame.ScrollUpButton and IsTexture(frame.ThumbTexture) then
		OldScrollBar(frame)
	elseif kind == "Slider" and IsTexture(frame.Thumb) and IsTexture(frame.Left) and IsTexture(frame.Middle) then
		Slider(frame)
	elseif type(frame.Slider) == "table" and frame.Back and frame.Forward and frame.RightText and frame.SetEnabled then
		SliderValues(frame)
	elseif frame.DisplayEnabled and frame.Text and type(frame.Tooltip) == "table" and IsTexture(frame.Tooltip.HoverBackground) then
		OptionRow(frame)
	elseif IsTexture(frame.ModifierWarning) and frame.Label then
		Tone(frame.Label, TEXT) -- linha da página de atalhos
	elseif IsTexture(frame.Glow) and frame.BGLabel and frame.Label then
		NewTag(frame)
	elseif kind == "ScrollFrame" and IsTexture(frame.TopLeftTex) then
		HideKeys(frame, unpack(INPUT))
		Box(frame, -4, 4, 4, -4)
	elseif IsItemLine(frame) then
		lines.Add(frame, nil, -2, 2, 2, -2)
	elseif IsWindow(frame) then
		if IsLayout(frame) then return true end -- a NineSlice dela, logo abaixo, recebe o fundo
		-- no mapa a moldura fica por cima do conteúdo: ali só o contorno, e o fundo vai na janela de baixo
		local parent = frame:GetParent()
		local over = parent and parent ~= UIParent and frame:GetFrameStrata() ~= parent:GetFrameStrata() or false
		style.Theme(frame, over)
		if over and not IsLayout(parent) then backdrop.Add(parent, Box(parent, 0, 0, 0, 0, 0.06, 0.06, 0.065, ns.db.modernAlpha / 100)[1]) end
		seen[frame.NineSlice] = true
		local title = frame.TitleText or frame.TitleContainer and frame.TitleContainer.TitleText
		if title and title.SetTextColor then
			backdrop.Title(title)
			ns.modules.themes.Title(title)
		end
	elseif IsNineSlice(frame) then
		NineSlice(frame)
	elseif IsTexture(frame.TopLeftCorner) and IsTexture(frame.TopBorder) then
		HideKeys(frame, unpack(THIN))
		if not IsLayout(frame) then backdrop.Panel(frame, Box(frame, 0, 0, 0, 0, 0.06, 0.06, 0.065, ns.db.modernAlpha / 100)[1]) end
	elseif IsTexture(frame.LeftBG) and IsTexture(frame.CenterBG) then
		HideKeys(frame, "LeftBG", "CenterBG", "RightBG") -- título dos diálogos
	elseif frame.Top and frame.Bottom and kind == "Frame" and IsTexture(frame.Bottom) and (Art(frame.Bottom) or ""):find("ui%-dialogbox") then
		HideKeys(frame, "Top", "Bottom") -- fundo das janelas de aviso
		backdrop.Panel(frame, Box(frame, 4, -4, -4, 4, 0.06, 0.06, 0.065, ns.db.modernAlpha / 100)[1])
	end
	return true
end

-- Percurso ------------------------------------------------------------------------------------------

-- por dentro destes não há peça de janela, só cena, mapa ou recarga
local SKIP = { Cooldown = true, ModelScene = true, PlayerModel = true, DressUpModel = true, CinematicModel = true, TabardModel = true,
	GameTooltip = true, Minimap = true, Browser = true, MovieFrame = true, FogOfWarFrame = true, ScrollingMessageFrame = true, SimpleHTML = true }

local Walk

local function WalkAll(...)
	for i = 1, select("#", ...) do Walk((select(i, ...))) end
end

--- Uma lista reaproveita e cria linhas ao rolar: veste só as que ainda não viu.
local function Rows(box)
	if InCombatLockdown() or not box:IsVisible() or not box:GetView() then return end
	-- conversa sobre o papel do jogo tem texto escuro: um bloco escuro o apagaria
	if GossipFrame and GossipFrame.GreetingPanel and box == GossipFrame.GreetingPanel.ScrollBox and ns.db.questTextBefore == nil then return end
	local menu, preview = Column(box), nil
	box:ForEachFrame(function(row)
		if not seen[row] then Walk(row) end
		Line(row, menu)
		if type(row.RaidFrame) == "table" and row.RaidFrame.GetRect then preview = row end
	end)
	Preview(box, preview)
end

--- Veste o quadro e tudo que está dentro dele; o que já foi vestido só é percorrido atrás de peça nova.
function Walk(frame)
	if frame:IsForbidden() then return end
	local kind = frame:GetObjectType()
	-- peça de menu dividida entre vários addons (AceGUI): vestida aqui, mudaria o menu dos outros
	if type(frame.obj) == "table" and frame.obj.frame == frame then return end
	if SKIP[kind] or kind == "ScrollFrame" and frame.GetCanvasScale or style.done[frame] then return end -- mapa, cena ou componente do próprio addon
	if not seen[frame] then
		seen[frame] = true
		-- uma peça fora do padrão não pode parar a janela inteira
		if not xpcall(Dress, geterrorhandler(), frame, kind) then return end
		PaintAll(frame:GetRegions())
		if frame.ForEachFrame and frame.GetView and frame.Update then hooksecurefunc(frame, "Update", Rows) end
	end
	WalkAll(frame:GetChildren())
	if frame.ForEachFrame and frame.GetView and frame.Update then Rows(frame) end
end

local open = {} -- janelas vestidas e abertas
local clicks = CreateFrame("Frame")
local waiting

--- Percorre de novo as janelas abertas: abas criam peças ao serem clicadas.
local function Revisit()
	waiting = nil
	for frame in pairs(open) do
		if not frame:IsVisible() then
			open[frame] = nil
		elseif not InCombatLockdown() then
			Walk(frame)
		end
	end
	if not next(open) then clicks:UnregisterAllEvents() end
end

local function Later()
	if waiting then return end
	waiting = true
	C_Timer.After(0.1, Revisit)
end

--- Veste uma janela ao abrir.
function M.Open(frame)
	if frame:IsForbidden() then return end
	if not InCombatLockdown() then Walk(frame) end -- em combate fica para o fim dele
	open[frame] = true
	clicks:RegisterEvent("GLOBAL_MOUSE_UP")
	clicks:RegisterEvent("PLAYER_REGEN_ENABLED")
	Later() -- o conteúdo de algumas chega um instante depois
end

local hooked = {}

local function Hook(name)
	local frame = _G[name]
	if hooked[name] or type(frame) ~= "table" or not frame.HookScript or frame:IsForbidden() then return end
	hooked[name] = true
	if M.Off(name) then return end
	frame:HookScript("OnShow", M.Open)
	if frame:IsVisible() then M.Open(frame) end
end

--- Procura as janelas da lista que já existem; as outras chegam com o addon delas.
local function Find()
	for name in pairs(group) do Hook(name) end
end

-- Tooltips e menus ----------------------------------------------------------------------------------

local tips = setmetatable({}, { __mode = "k" })

--- Fundo liso no tooltip. Embutido em outra janela, o jogo não desenha fundo, e nós também não.
local function Tooltip(tip, _, embedded)
	if type(tip) ~= "table" or tip:IsForbidden() or not tip.NineSlice then return end
	local shown = not (embedded or tip.IsEmbedded)
	if not tips[tip] then
		if not shown then return end
		tips[tip] = Box(tip, 0, 0, 0, 0, 0.06, 0.06, 0.065, math.max(0.9, ns.db.modernAlpha / 100))
	end
	tip.NineSlice:SetAlpha(0)
	for _, part in ipairs(tips[tip]) do part:SetShown(shown) end
end

local MENU = { ["common-dropdown-bg"] = true, ["common-dropdown-c-bg"] = true }

--- Fundo dos menus. Só troca a cor da textura que o jogo já pôs: criar algo aqui contaminaria o clique do menu.
local function Menu(menu)
	for _, region in ipairs({ menu:GetRegions() }) do
		if region:GetObjectType() == "Texture" and MENU[region:GetAtlas() or ""] then
			local r, g, b = style.Base()
			region:SetColorTexture(r, g, b, 0.97)
		end
	end
end

--- Texto claro sobre fundo escuro nas missões: é uma opção do próprio jogo. Guarda e devolve a sua escolha.
function M.QuestText()
	local db, running, rival = ns.db, M.Running()
	-- a tela de conversa e missões tira o pergaminho, então também precisa do texto claro
	local on = running and not db.windowsOff.map and db.windowsQuest or not rival and ns.Enabled("dialogue")
	if C_CVar.GetCVar("questTextContrast") == nil then return end
	if on and db.questTextBefore == nil then
		db.questTextBefore = C_CVar.GetCVar("questTextContrast")
		C_CVar.SetCVar("questTextContrast", "4")
	elseif not on and db.questTextBefore ~= nil then
		C_CVar.SetCVar("questTextContrast", db.questTextBefore)
		db.questTextBefore = nil
	end
end

--- Liga ou desliga o visual de um grupo de janelas (vale depois de recarregar).
function M.Set(key, on)
	ns.db.windowsOff[key] = not on or nil
	M.QuestText()
end

-- addons que vestem as mesmas janelas: dois visuais um por cima do outro
M.RIVALS = { "ElvUI", "Aurora", "GW2_UI", "NDui" }

function M.Running()
	if not ns.Enabled("modern") or not ns.db.modernWindows then return false end
	for _, name in ipairs(M.RIVALS) do
		if C_AddOns.IsAddOnLoaded(name) then return false, name end
	end
	return true
end

function M.Init()
	M.QuestText()
	if not M.Running() then return end
	local off = ns.db.windowsOff
	Find()
	local loader = CreateFrame("Frame")
	loader:RegisterEvent("ADDON_LOADED")
	loader:SetScript("OnEvent", Find)
	clicks:SetScript("OnEvent", Later)
	if not off.other then
		hooksecurefunc("ShowUIPanel", function(frame)
			if type(frame) ~= "table" or frame:IsForbidden() or open[frame] or frame == GameMenuFrame or not frame:IsShown() then return end
			local name = frame:GetName()
			if not name or not hooked[name] then M.Open(frame) end
		end)
	end
	if not off.tooltip then
		if SharedTooltip_SetBackdropStyle then hooksecurefunc("SharedTooltip_SetBackdropStyle", Tooltip) end
		for _, name in ipairs({ "GameTooltip", "MVSMPVPTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
			"ItemRefShoppingTooltip2", "EmbeddedItemTooltip", "SettingsTooltip" }) do
			if _G[name] then Tooltip(_G[name]) end
		end
	end
	if not off.menu then
		for _, mixin in ipairs({ MenuStyle1Mixin or false, MenuStyle2Mixin or false }) do
			if mixin then hooksecurefunc(mixin, "Generate", Menu) end
		end
	end
end
