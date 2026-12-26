-- Ideia do WhisperMessenger: sussurros guardados por conversa, com resposta pela janela do addon.
-- Dentro de instâncias o 12.x pode entregar o texto como secreto: aí não dá para guardar.
local _, ns = ...

local M = {}
ns.modules.chat = M

local MAX_LINES, MAX_CHATS = 100, 30
M.hidden = 0

--- Acha o amigo Battle.net pelo BattleTag (o ID muda a cada sessão, então não é salvo).
local function AccountID(battleTag)
	for i = 1, BNGetNumFriends() do
		local info = C_BattleNet.GetFriendAccountInfo(i)
		if info and info.battleTag == battleTag then return info.bnetAccountID end
	end
end

--- Guarda uma linha na conversa, criando a conversa se preciso.
function M.Add(name, bnet, text, out)
	local chats = ns.db.chats
	local chat = chats[name]
	if not chat then
		chat = { bnet = bnet, unread = 0, lines = {} }
		chats[name] = chat
	end
	chat.time = time()
	chat.lines[#chat.lines + 1] = { time = chat.time, out = out, text = text }
	if #chat.lines > MAX_LINES then table.remove(chat.lines, 1) end
	if out then chat.unread = 0 else chat.unread = chat.unread + 1 end
	local names = M.Names()
	for i = MAX_CHATS + 1, #names do chats[names[i]] = nil end
	if M.onChange then M.onChange() end
end

--- Conversas, da mais recente para a mais antiga.
function M.Names()
	local names = {}
	for name in pairs(ns.db.chats) do names[#names + 1] = name end
	table.sort(names, function(a, b) return (ns.db.chats[a].time or 0) > (ns.db.chats[b].time or 0) end)
	return names
end

--- Quantas mensagens ainda não foram vistas, a conversa mais recente com alguma e quem escreveu.
-- M.hidden conta os sussurros cujo texto o jogo escondeu: só dá para ler no chat dele.
function M.Unread()
	local count, who = M.hidden, {}
	for _, name in ipairs(M.Names()) do
		local unread = ns.db.chats[name].unread
		if unread > 0 then
			count = count + unread
			who[#who + 1] = { name, unread }
		end
	end
	return count, who
end

--- Abre a conversa mais recente com mensagem nova, ou a aba como estava.
function M.OpenUnread()
	local _, who = M.Unread()
	M.hidden = 0
	if who[1] then M.selected = who[1][1] end
	ns.modules.options.Open("chat")
end

--- Envia uma resposta. O histórico é gravado quando o jogo confirma o envio.
function M.Send(name, text)
	local chat = ns.db.chats[name]
	if not chat or text == "" then return end
	if chat.bnet then
		local id = AccountID(name)
		if not id then
			ns.Print(ns.T("esse amigo Battle.net não foi encontrado."))
			return
		end
		C_BattleNet.SendWhisper(id, text)
	else
		C_ChatInfo.SendChatMessage(text, "WHISPER", nil, name)
	end
end

--- Abre (ou cria) a conversa com alguém, sem escrever nada.
function M.Open(name, bnet)
	ns.db.chats[name] = ns.db.chats[name] or { bnet = bnet, unread = 0, lines = {}, time = time() }
	M.selected = name
	ns.modules.options.Open("chat")
end

--- Conversa de exemplo para ver a janela sem receber nada.
function M.Test()
	M.Add("Teste-Nemesis", false, ns.T("Bora BG?"), false)
	M.selected = "Teste-Nemesis"
	if M.onChange then M.onChange() end
end

--- Passa a guardar os sussurros.
function M.Init()
	if not ns.Enabled("chat") then return end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
		"CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event, text, sender, ...)
		local out = event:find("INFORM$") ~= nil
		if issecretvalue(text) or issecretvalue(sender) then
			if not out then M.hidden = M.hidden + 1 end
			return
		end
		if event:find("_BN_") then
			local bnSenderID = select(11, ...)
			local info = bnSenderID and C_BattleNet.GetAccountInfoByID(bnSenderID)
			if info and info.battleTag then M.Add(info.battleTag, true, text, out) end
		else
			M.Add(sender, false, text, out)
		end
	end)
end
