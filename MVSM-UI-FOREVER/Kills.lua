-- Sequência de abates: Double Kill, Triple Kill, Multi Kill e Monster Kill quando o golpe final em um jogador é seu.
-- No mundo aberto o jogo diz quem matou quem. Em arena e campo de batalha esses nomes são secretos: ali vale a
-- estatística de golpes finais do próprio personagem, que sobe na hora do abate.
local ADDON, ns = ...

local M = {}
ns.modules.kills = M

M.NAMES = { "KILLING\nBLOW!", "DOUBLE\nKILL!", "TRIPLE\nKILL!", "MULTI\nKILL!", "MONSTER\nKILL!" }
local SOUNDS = { "abate", "double", "triple", "multi", "monster" }
local STATS = { arena = 1490, pvp = 1491 } -- Arena Killing Blows, Battleground Killing Blows
local FAST = 15 -- segundos entre um abate e outro, na contagem rápida
local SETTLE = 1.5 -- segundos que a honra pode demorar depois do golpe final
local MANY = 5 -- salto maior que isto é a estatística chegando do servidor, e não abates

local streak, last = 0, 0
local place, blows, honor -- onde está, e os totais já contados
local queued, settling

--- Toca um som da pasta Announcer.
function M.Play(name)
	PlaySoundFile("Interface\\AddOns\\" .. ADDON .. "\\Announcer\\" .. name .. ".ogg", "Master")
end

--- Mostra e fala o abate de número count da sequência.
function M.Announce(count)
	local index = math.min(count, #M.NAMES)
	local text = M.NAMES[index]
	if count > #M.NAMES then text = text .. " x" .. count end
	if ns.db.killPop then ns.modules.themes.Pop(text, 2) end
	if ns.db.killSound then M.Play(SOUNDS[index]) end
end

--- Mais um golpe final seu em um jogador.
function M.Kill()
	local now = GetTime()
	if ns.db.killFast and now - last > FAST then streak = 0 end
	streak, last = streak + 1, now
	M.Announce(streak)
end

--- Acabou de haver um abate? O aviso de crítico cede a vez.
function M.Recent()
	return GetTime() - last < 2
end

function M.Reset()
	streak = 0
end

local function Number(value)
	if value == nil or issecretvalue(value) then return end
	if type(value) == "number" then return value end
	return tonumber((value:match("^[%d.,]+") or "0"):gsub("%D", ""), 10) -- "--" antes do primeiro
end

--- Golpes finais neste tipo de lugar e abates com honra; nil se o jogo não disser.
local function Totals()
	return Number(GetStatistic(STATS[place])), Number((GetPVPLifetimeStats()))
end

--- Conta os golpes finais novos. No campo de batalha a estatística inclui NPC: só vale junto com um abate com honra.
local function Check(final)
	if not place then return end
	local nowBlows, nowHonor = Totals()
	if not nowBlows then return end
	local first = not blows
	local new, honored = nowBlows - (blows or nowBlows), nowHonor and nowHonor - (honor or nowHonor)
	if first or new < 0 or new > MANY then
		blows, honor = nowBlows, nowHonor
		return
	end
	local mine = (place == "arena" or not honored) and new or math.min(new, honored)
	if mine > 0 or final then
		blows, honor = nowBlows, nowHonor
		for _ = 1, mine do M.Kill() end
	elseif (new > 0 or honored and honored > 0) and not settling then
		settling = true
		C_Timer.After(SETTLE, function()
			settling = nil
			Check(true)
		end)
	end
end

--- O jogo avisa muitas vezes seguidas: confere uma vez só.
local function Later()
	if queued then return end
	queued = true
	C_Timer.After(0.1, function()
		queued = nil
		Check()
	end)
end

--- Abate no mundo aberto: diz de quem foi e em quem.
local function Named(killer, victim)
	if issecretvalue(killer) or issecretvalue(victim) or not killer or not victim then return end
	local me, pet = UnitGUID("player"), UnitGUID("pet")
	if issecretvalue(me) or issecretvalue(pet) then return end
	if (killer == me or killer == pet) and victim:find("^Player%-") then M.Kill() end
end

function M.Init()
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PARTY_KILL" }) do events:RegisterEvent(event) end
	events:SetScript("OnEvent", function(_, event, killer, victim)
		if event == "PLAYER_ENTERING_WORLD" then
			local _, kind = IsInInstance()
			place = STATS[kind] and kind or nil
			blows, honor = nil, nil
			M.Reset()
			if place then
				events:RegisterEvent("CRITERIA_UPDATE")
				events:RegisterUnitEvent("PLAYER_PVP_KILLS_CHANGED", "player")
				Later()
			else
				events:UnregisterEvent("CRITERIA_UPDATE")
				events:UnregisterEvent("PLAYER_PVP_KILLS_CHANGED")
			end
		elseif event == "PLAYER_DEAD" then
			M.Reset()
		elseif not ns.Enabled("kills") then
			blows, honor = nil, nil -- ligado de novo no meio da partida, começa do zero
		elseif place then
			Later()
		elseif event == "PARTY_KILL" then
			Named(killer, victim)
		end
	end)
end
