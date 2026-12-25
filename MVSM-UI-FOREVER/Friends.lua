-- Ideia do FriendGroups: amigos separados em grupos. Usa o mesmo formato dele na anotação do amigo
-- ("texto#Grupo1#Grupo2"), então os grupos que você já criou continuam valendo.
local _, ns = ...

local M = {}
ns.modules.friends = M

--- Separa a anotação em texto livre e grupos.
function M.Split(note)
	local parts = { strsplit("#", note or "") }
	local text = table.remove(parts, 1)
	local groups = {}
	for _, group in ipairs(parts) do
		group = strtrim(group)
		if group ~= "" then groups[#groups + 1] = group end
	end
	return text, groups
end

--- Monta a lista de amigos (Battle.net e do personagem).
function M.List()
	local list = {}
	for i = 1, BNGetNumFriends() do
		local info = C_BattleNet.GetFriendAccountInfo(i)
		if info then
			local game = info.gameAccountInfo or {}
			list[#list + 1] = { level = game.characterLevel, area = game.areaName, className = game.className,
				classID = game.classID, guid = game.playerGuid, bnet = true,
				faction = game.factionName, race = game.raceName, client = game.clientProgram, rich = game.richPresence, project = game.wowProjectID,
				afk = info.isAFK or game.isGameAFK, dnd = info.isDND or game.isGameBusy, favorite = info.isFavorite,
				lastOnline = info.lastOnlineTime, accountName = info.accountName, id = info.bnetAccountID, name = info.battleTag, note = info.note,
				online = game.isOnline, character = game.characterName, realm = game.realmName, game = game.gameAccountID }
		end
	end
	for i = 1, C_FriendList.GetNumFriends() do
		local info = C_FriendList.GetFriendInfoByIndex(i)
		if info then
			list[#list + 1] = { level = info.level, area = info.area, className = info.className, guid = info.guid,
				afk = info.afk, dnd = info.dnd,
				name = info.name, note = info.notes, online = info.connected, character = info.name:match("^[^-]+"),
				realm = info.name:match("-(.+)$") or GetRealmName() }
		end
	end
	return list
end

-- online, ausente, ocupado, offline
local function Status(friend)
	if not friend.online then return 4 end
	return friend.dnd and 3 or friend.afk and 2 or 1
end

-- WoW primeiro, depois os outros jogos, o launcher e quem está offline
local function Game(friend)
	if not friend.online then return "4" end
	local client = friend.client or "WoW" -- amigo de personagem não tem o campo
	if client == "WoW" then return "1" end
	if client == "App" or client == "BSAp" then return "3" end
	return "2" .. client
end

local SORTS = { status = Status, game = Game }

--- Ordem dentro do grupo: pela escolha (status ou jogo), depois online e nome.
function M.Sort(friends, by)
	local key = SORTS[by]
	table.sort(friends, function(a, b)
		if key then
			local x, y = key(a), key(b)
			if x ~= y then return x < y end
		end
		if not a.online ~= not b.online then return a.online and true or false end
		if by == "game" and Status(a) ~= Status(b) then return Status(a) < Status(b) end
		return (a.name or "") < (b.name or "")
	end)
end

--- Agrupa os amigos, na ordem escolhida. Sem grupo vai para o fim.
function M.Groups()
	local byName, order = {}, {}
	local none = ns.T("Sem grupo")
	for _, friend in ipairs(M.List()) do
		local _, groups = M.Split(friend.note)
		if #groups == 0 then groups = { none } end
		for _, group in ipairs(groups) do
			if not byName[group] then
				byName[group] = {}
				order[#order + 1] = group
			end
			table.insert(byName[group], friend)
		end
	end
	table.sort(order, function(a, b)
		if (a == none) ~= (b == none) then return b == none end
		return a < b
	end)
	for _, friends in pairs(byName) do M.Sort(friends, ns.db.friendsSort) end
	return order, byName
end

--- Troca os grupos de um amigo, mantendo o texto da anotação.
function M.SetGroups(friend, value)
	local note = M.Split(friend.note)
	for group in (value or ""):gmatch("[^#,]+") do
		group = strtrim(group)
		if group ~= "" then note = note .. "#" .. group end
	end
	if friend.bnet then
		local set = C_BattleNet.SetFriendNote or BNSetFriendNote
		set(friend.id, note)
	else
		C_FriendList.SetFriendNotes(friend.name, note)
	end
	friend.note = note
end

--- Convida para o grupo.
function M.Invite(friend)
	if friend.bnet then
		if friend.game then C_BattleNet.InviteFriend(friend.game) end
	else
		C_PartyInfo.InviteUnit(friend.name)
	end
end

--- Arquivo da classe ("MAGE") do personagem em que o amigo está agora. O jogo nem sempre manda o
-- nome da classe, então vale também o número da classe ou o identificador do personagem.
function M.Class(friend)
	if not friend.online then return end
	for _, names in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
		for class, name in pairs(names or {}) do
			if name == friend.className then return class end
		end
	end
	local info = friend.classID and C_CreatureInfo.GetClassInfo(friend.classID)
	if info then return info.classFile end
	if friend.guid then return (select(2, GetPlayerInfoByGUID(friend.guid))) end
end

-- código que o Battle.net manda -> nome do jogo
local GAMES = { App = "Battle.net", BSAp = "Battle.net Mobile", WoW = "World of Warcraft", WTCG = "Hearthstone",
	Pro = "Overwatch 2", Hero = "Heroes of the Storm", S1 = "StarCraft", S2 = "StarCraft II", W3 = "Warcraft III",
	D3 = "Diablo III", Fen = "Diablo IV", OSI = "Diablo II: Resurrected", ANBS = "Diablo Immortal",
	GRY = "Warcraft Rumble", RTRO = "Blizzard Arcade Collection", VIPR = "Call of Duty: BO4",
	ODIN = "Call of Duty: MW", ZEUS = "Call of Duty: Cold War", FORE = "Call of Duty: Vanguard",
	AUKS = "Call of Duty", PNTA = "Call of Duty", SPOT = "Call of Duty" }
-- versão do WoW (WOW_PROJECT_ID); 1 é o Retail
local VERSIONS = { [2] = "WoW Classic Era", [5] = "WoW Burning Crusade Classic", [11] = "WoW Wrath Classic",
	[14] = "WoW Cataclysm Classic", [19] = "WoW Mists Classic" }

--- Nome do jogo em que o amigo online está. Amigo de personagem está sempre no WoW.
function M.GameName(friend)
	local client = friend.client or "WoW"
	if client == "WoW" and friend.project and friend.project ~= 1 then return VERSIONS[friend.project] or "WoW Classic" end
	return GAMES[client] or client
end

local STATUS = "|TInterface\\FriendsFrame\\StatusIcon-%s:12|t"

--- Há quanto tempo a conta saiu, em dias, horas ou minutos.
local function Since(moment)
	local seconds = time() - moment
	if seconds >= 86400 then return ns.T("há %d d"):format(seconds / 86400) end
	if seconds >= 3600 then return ns.T("há %d h"):format(seconds / 3600) end
	return ns.T("há %d min"):format(seconds / 60)
end

--- Texto da linha: status, conta, personagem na cor da classe e nível; embaixo zona, reino ou o que
-- o amigo está fazendo, e a anotação. Devolve também a cor da classe e a facção.
function M.RowText(friend)
	local name = (friend.accountName or friend.name or "?")
	if not friend.accountName then name = name:match("^[^#]+") end
	local note = M.Split(friend.note)
	local details = {}
	local status = STATUS:format(not friend.online and "Offline" or friend.dnd and "DnD" or friend.afk and "Away" or "Online")
	local favorite = friend.favorite and "|cffffd100* |r" or ""
	if not friend.online then
		if friend.lastOnline and friend.lastOnline > 0 then details[#details + 1] = Since(friend.lastOnline) end
		if note ~= "" then details[#details + 1] = note end
		return ("%s %s|cff808080%s|r\n|cff808080%s|r"):format(status, favorite, name, table.concat(details, "  ·  "))
	end
	local class = M.Class(friend)
	local color = class and C_ClassColor.GetClassColor(class)
	local character = friend.character or ""
	if color and character ~= "" then character = color:WrapTextInColorCode(character) end
	local level = friend.level and friend.level > 0 and (" " .. friend.level) or ""
	local first = friend.bnet and (name .. "  " .. character .. level) or (character .. level)
	if friend.realm and friend.realm ~= "" then first = first .. "  |cff66c0ff" .. friend.realm .. "|r" end
	local played = M.GameName(friend)
	details[#details + 1] = "|cffffd100" .. played .. "|r|cff999999"
	if friend.area and friend.area ~= "" then
		details[#details + 1] = friend.area
	elseif friend.rich and friend.rich ~= "" and friend.rich ~= played then
		details[#details + 1] = friend.rich -- outro jogo ou no launcher
	end
	if friend.race and friend.race ~= "" then details[#details + 1] = friend.race end
	if note ~= "" then details[#details + 1] = note end
	return ("%s %s%s\n|cff999999%s|r"):format(status, favorite, first, table.concat(details, "  ·  ")), color, friend.faction, class
end

local overlays = {} -- uma lista agrupada por janela de amigos do jogo

--- Redesenha a lista agrupada de uma janela.
local function Fill(overlay)
	if not overlay:IsShown() or not overlay:IsVisible() then return end
	local order, byName = M.Groups()
	local index, y = 0, 0
	local function Row(height)
		index = index + 1
		local row = overlay.rows[index]
		if not row then
			row = CreateFrame("Button", nil, overlay.content)
			row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			ns.modules.lines.Add(row, nil, 0, 0, 0, 0)
			row.stripe = row:CreateTexture(nil, "BACKGROUND")
			row.stripe:SetAllPoints()
			row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			row.text:SetPoint("LEFT", 34, 0)
			row.class = row:CreateTexture(nil, "ARTWORK")
			row.class:SetSize(24, 24)
			row.class:SetPoint("LEFT", 5, 0)
			row.text:SetPoint("RIGHT", -28, 0)
			row.text:SetWordWrap(true)
			row.text:SetMaxLines(2)
			row.faction = row:CreateTexture(nil, "ARTWORK")
			row.faction:SetSize(24, 24)
			row.faction:SetPoint("RIGHT", -3, 0)
			row.text:SetJustifyH("LEFT")
			row:SetScript("OnClick", function(self, button) self.click(button) end)
			overlay.rows[index] = row
		end
		row:SetPoint("TOPLEFT", 0, -y)
		row:SetPoint("RIGHT", overlay.content, "RIGHT")
		row:SetHeight(height)
		row:Show()
		y = y + height + 1
		return row
	end
	for _, group in ipairs(order) do
		local friends = byName[group]
		local online = 0
		for _, friend in ipairs(friends) do
			if friend.online then online = online + 1 end
		end
		local collapsed = ns.db.collapsed[group]
		if online > 0 or not ns.db.friendsOnline then
			local header = Row(20)
			header.faction:Hide()
			header.class:Hide()
			header.stripe:SetColorTexture(1, 0.82, 0, 0.14)
			header.text:SetText(("|cffffd100%s %s  (%d/%d)|r"):format(collapsed and "+" or "-", group, online, #friends))
			header.click = function()
				ns.db.collapsed[group] = not collapsed or nil
				Fill(overlay)
			end
			if not collapsed then
				for _, friend in ipairs(friends) do
					if friend.online or not ns.db.friendsOnline then
						local row = Row(30)
						local text, color, faction, class = M.RowText(friend)
						if class then row.class:SetAtlas(GetClassAtlas(class)) end
						row.class:SetShown(class ~= nil)
						local known = faction == "Alliance" or faction == "Horde"
						if known then row.faction:SetTexture("Interface\\FriendsFrame\\PlusManz-" .. faction) end
						row.faction:SetShown(known)
						row.text:SetText(text)
						if color then
							row.stripe:SetColorTexture(color.r, color.g, color.b, 0.16)
						else
							row.stripe:SetColorTexture(1, 1, 1, 0.03)
						end
						row.click = function(button) M.Menu(row, friend, overlay) end
					end
				end
			end
		end
	end
	for i = index + 1, #overlay.rows do overlay.rows[i]:Hide() end
	overlay.content:SetHeight(math.max(1, y))
end

--- Menu de um amigo: sussurrar, convidar e escolher os grupos.
function M.Menu(row, friend, overlay)
	MenuUtil.CreateContextMenu(row, function(_, root)
		root:CreateTitle((friend.name or "?"):match("^[^#]+"))
		root:CreateButton(ns.T("Sussurrar"), function()
			if friend.bnet then
				ChatFrameUtil.SendBNetTell(friend.name)
			else
				ChatFrameUtil.SendTell(friend.name)
			end
		end)
		if friend.online then root:CreateButton(ns.T("Convidar"), function() M.Invite(friend) end) end
		root:CreateButton(ns.T("Editar grupos"), function()
			overlay.selected = friend
			local _, groups = M.Split(friend.note)
			overlay.box:SetText(table.concat(groups, ", "))
			overlay.box:Show()
			overlay.box:SetFocus()
		end)
	end)
end

--- Menu de filtro e ordem, no topo da lista.
local function Filters(_, root)
	root:CreateCheckbox(ns.T("Somente online"), function() return ns.db.friendsOnline end, function()
		ns.db.friendsOnline = not ns.db.friendsOnline
		M.Refresh()
	end)
	root:CreateDivider()
	for _, choice in ipairs({ { "name", "Ordenar por nome" }, { "status", "Ordenar por status" }, { "game", "Ordenar por jogo" } }) do
		root:CreateRadio(ns.T(choice[2]), function() return ns.db.friendsSort == choice[1] end, function()
			ns.db.friendsSort = choice[1]
			M.Refresh()
		end, choice[1])
	end
end

--- Cobre a lista do jogo com a lista agrupada (a do jogo fica intacta por baixo).
local function Cover(view)
	local box = view and view.ScrollBox
	if not box or overlays[view] then return end
	local overlay = CreateFrame("Frame", nil, view)
	overlays[view] = overlay
	overlay:SetPoint("TOPLEFT", box, "TOPLEFT")
	overlay:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 20, 0)
	overlay:SetFrameLevel(box:GetFrameLevel() + 20)
	overlay:EnableMouse(true)
	local back = overlay:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0.04, 0.05, 0.06, 1)
	local scroll = ns.Flat(CreateFrame("ScrollFrame", nil, overlay, "UIPanelScrollFrameTemplate"), "scroll")
	scroll:SetPoint("TOPLEFT", 0, -28)
	local filters = ns.Flat(CreateFrame("DropdownButton", nil, overlay, "WowStyle1FilterDropdownTemplate"), "dropdown")
	filters:SetPoint("TOPRIGHT", -26, -3)
	filters:SetWidth(100)
	filters:SetupMenu(Filters)
	scroll:SetPoint("BOTTOMRIGHT", -24, 2)
	overlay.content = CreateFrame("Frame", nil, scroll)
	overlay.content:SetSize(280, 1)
	scroll:SetScrollChild(overlay.content)
	scroll:SetScript("OnSizeChanged", function(_, width) overlay.content:SetWidth(width) end)
	overlay.rows = {}
	-- campo dos grupos: aparece ao escolher "Editar grupos"; separe por vírgula e tecle Enter
	overlay.box = ns.Flat(CreateFrame("EditBox", nil, overlay, "InputBoxTemplate"), "input")
	overlay.box:SetPoint("BOTTOMLEFT", 10, 4)
	overlay.box:SetPoint("BOTTOMRIGHT", -30, 4)
	overlay.box:SetHeight(22)
	overlay.box:SetFrameLevel(overlay:GetFrameLevel() + 5)
	overlay.box:SetAutoFocus(false)
	overlay.box:SetScript("OnEnterPressed", function(self)
		if overlay.selected then M.SetGroups(overlay.selected, self:GetText()) end
		self:Hide()
		Fill(overlay)
	end)
	overlay.box:SetScript("OnEscapePressed", function(self) self:Hide() end)
	overlay.box:Hide()
	overlay:SetScript("OnShow", Fill)
	overlay:SetShown(ns.db.friends)
	Fill(overlay)
end

local function Hook()
	Cover(FriendsListFrame)
	Cover(SocialUIFrame and SocialUIFrame.FriendsList)
end

--- Mostra ou esconde a lista agrupada e a redesenha.
function M.Refresh()
	for _, overlay in pairs(overlays) do
		overlay:SetShown(ns.db.friends)
		Fill(overlay)
	end
end

--- Passa a agrupar a lista de amigos do jogo (a janela nova pode carregar depois).
function M.Init()
	if not ns.Enabled("friends") then return end
	Hook()
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "ADDON_LOADED", "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED",
		"BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE", "PLAYER_ENTERING_WORLD" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function()
		Hook()
		M.Refresh()
	end)
end
