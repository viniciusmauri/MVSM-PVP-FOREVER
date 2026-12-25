-- Janela de chat do jogo: links clicáveis, copiar a conversa, sem botões, histórico maior e horário.
-- (A chave "chat" é das conversas de sussurro, em Messages.lua.)
local _, ns = ...

local M = {}
ns.modules.chatbox = M

local EVENTS = { "SAY", "YELL", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "INSTANCE_CHAT",
	"INSTANCE_CHAT_LEADER", "WHISPER", "WHISPER_INFORM", "BN_WHISPER", "BN_WHISPER_INFORM", "CHANNEL" }
local box

--- Troca endereços por links que abrem a caixa de copiar.
function M.Links(text)
	local function Link(url)
		local clean, tail = url:match("^(.-)([%.,;:!%?%)]*)$")
		return ("|Haddon:MVSM:%s|h|cff66ccff[%s]|r|h%s"):format(clean, clean, tail)
	end
	if text:find("|H", 1, true) then return end -- já tem link do jogo: não mexe
	local new, count = text:gsub("https?://[^%s|]+", Link)
	if count == 0 then new, count = text:gsub("www%.[^%s|]+%.[^%s|]+", Link) end
	return count > 0 and new or nil
end

local function Filter(_, _, text, ...)
	if text == nil or issecretvalue(text) then return false end
	local new = M.Links(text)
	if new then return false, new, ... end
	return false
end

--- Caixa com o texto selecionado, pronta para Ctrl+C.
function M.Copy(text)
	if not box then
		box = CreateFrame("Frame", "MVSMPVPCopy", UIParent)
		box:SetSize(560, 360)
		box:SetFrameStrata("DIALOG")
		ns.Skin(box)
		ns.Flat(CreateFrame("Button", nil, box, "UIPanelCloseButton"), "close"):SetPoint("TOPRIGHT", -4, -4)
		local scroll = ns.Flat(CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate"), "scroll")
		scroll:SetPoint("TOPLEFT", 12, -34)
		scroll:SetPoint("BOTTOMRIGHT", -32, 12)
		box.edit = CreateFrame("EditBox", nil, scroll)
		box.edit:SetMultiLine(true)
		box.edit:SetAutoFocus(false)
		box.edit:SetFontObject("GameFontHighlight")
		box.edit:SetWidth(510)
		box.edit:SetScript("OnEscapePressed", function() box:Hide() end)
		scroll:SetScrollChild(box.edit)
		table.insert(UISpecialFrames, "MVSMPVPCopy")
		ns.modules.own.Add(box, { lock = { -32, -8 }, home = function() box:SetPoint("CENTER") end })
	end
	box.edit:SetText(text)
	box:Show()
	box.edit:SetFocus()
	box.edit:HighlightText()
end

--- Tira cores, links e ícones de uma linha.
function M.Plain(text)
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", "")
	text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "?")
	return text
end

--- Copia a janela de chat; as linhas que o jogo esconde ficam de fora.
function M.CopyWindow(frame)
	local lines = {}
	for i = 1, frame:GetNumMessages() do
		local text = frame:GetMessageInfo(i)
		if text ~= nil and not issecretvalue(text) then lines[#lines + 1] = M.Plain(text) end
	end
	M.Copy(table.concat(lines, "\n"))
end

--- Botão de copiar, visível só com o mouse na janela.
local function CopyButton(frame)
	local button = CreateFrame("Button", nil, frame)
	button:SetSize(18, 18)
	button:SetPoint("TOPRIGHT", -2, -2)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints()
	icon:SetTexture("Interface\\Buttons\\UI-GuildButton-PublicNote-Up")
	button:SetAlpha(0.15)
	button:SetScript("OnEnter", function() button:SetAlpha(1) end)
	button:SetScript("OnLeave", function() button:SetAlpha(0.15) end)
	button:SetScript("OnClick", function() M.CopyWindow(frame) end)
end

-- As letras dos comandos do jogo (/p, /r, /i, /g, /o), iguais em todos os idiomas. L é o líder.
local SHORT = { PARTY = "P", RAID = "R", INSTANCE_CHAT = "I", GUILD = "G", OFFICER = "O" }

--- Encurta o canal no começo da linha: [2. Comércio - Cidade] vira [2]. O link continua o mesmo.
function M.Short(text)
	return (text:gsub("|Hchannel:(.-)|h%[(.-)%]|h", function(target, name)
		local short = target:match("^channel:(%d+)") or SHORT[target]
		if not short then return end
		if SHORT[target] and name == (_G["CHAT_" .. target .. "_LEADER_GET"] or ""):match("%[(.-)%]") then short = short .. "L" end
		return ("|Hchannel:%s|h[%s]|h"):format(target, short)
	end, 1))
end

--- Só o texto desenhado muda. A mensagem guardada pelo jogo fica intacta, e a que ele esconde nem é lida.
local function Shorten(frame)
	if not ns.db.chatShort then return end
	for _, line in ipairs(frame.visibleLines) do
		local text = line:GetText()
		if text ~= nil and not issecretvalue(text) and text:find("|Hchannel:", 1, true) then
			local new = M.Short(text)
			if new ~= text then line:SetText(new) end
		end
	end
end

--- Liga ou desliga os nomes curtos nas linhas que já estão na tela.
function M.ShortRefresh()
	if not M.running then return end
	for _, name in ipairs(CHAT_FRAMES) do
		local frame = _G[name]
		if frame and ns.db.chatShort then
			Shorten(frame)
		elseif frame then
			for _, line in ipairs(frame.visibleLines) do
				local message = line:IsShown() and line.messageInfo and line.messageInfo.message
				if message ~= nil and not issecretvalue(message) and message then line:SetText(message) end
			end
		end
	end
end

--- Aplica os ajustes numa janela de chat.
local function Style(frame)
	local db = ns.db
	if db.chatFont > 0 then
		local path, _, flags = frame:GetFont()
		frame:SetFont(db.styleFont ~= 0 and db.styleFont or path, db.chatFont, flags)
	end
	frame:SetFading(not db.chatNoFade)
	if db.chatLong and frame:GetMaxLines() < 1000 then frame:SetMaxLines(1000) end
	if db.chatClean then
		for _, part in ipairs({ frame.buttonFrame, frame.ScrollToBottomButton }) do
			part:SetAlpha(0)
			if part.EnableMouse then part:EnableMouse(false) end
		end
	end
	local edit = frame.editBox
	if edit and db.chatTop then
		edit:ClearAllPoints()
		edit:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -5, 22)
		edit:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 5, 22)
	end
end

function M.Refresh()
	if not M.running then return end
	for _, name in ipairs(CHAT_FRAMES) do
		if _G[name] then Style(_G[name]) end
	end
end

--- Horário nas mensagens: o ajuste é do próprio jogo.
function M.Stamp(on)
	if on ~= nil then ns.modules.plates.SetCVar("showTimestamps", on and "%H:%M " or "none") end
	return C_CVar.GetCVar("showTimestamps") ~= "none"
end

function M.Init()
	if not ns.Enabled("chatbox") then return end
	M.running = true
	M.Refresh()
	for _, name in ipairs(CHAT_FRAMES) do
		if _G[name] then hooksecurefunc(_G[name], "RefreshDisplay", Shorten) end
	end
	M.ShortRefresh()
	if ns.db.chatCopy then
		for _, name in ipairs(CHAT_FRAMES) do
			if _G[name] then CopyButton(_G[name]) end
		end
	end
	if ns.db.chatUrl then
		for _, event in ipairs(EVENTS) do ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_" .. event, Filter) end
		EventRegistry:RegisterCallback("SetItemRef", function(_, link)
			local url = link:match("^addon:MVSM:(.+)$")
			if url then M.Copy(url) end
		end, M)
	end
	if ns.db.chatClean and QuickJoinToastButton then QuickJoinToastButton:SetAlpha(0) end
end
