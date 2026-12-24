-- Rating, MMR e histórico dos seus personagens; rating de quem já caiu nas suas partidas.
local _, ns = ...

local M = {}
ns.modules.stats = M

-- index do GetPersonalRatedInfo; played/won são as posições dos retornos (Shuffle conta rounds).
local BRACKETS = {
	{ index = 1, name = "2v2", played = 4, won = 5 },
	{ index = 2, name = "3v3", played = 4, won = 5 },
	{ index = 7, name = "Solo Shuffle", played = 12, won = 13, perSpec = true },
	{ index = 9, name = "Blitz", played = 4, won = 5, perSpec = true },
	{ index = 4, name = "RBG", played = 4, won = 5 },
}
local HISTORY_LIMIT = 200

local matchID = 0 -- muda a cada tela de carregamento: junta as atualizações de uma mesma partida
local pendingMMR, inspectUnit

--- Devolve o valor, ou nil se ele for secreto.
local function Plain(value)
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end

--- "Nome-Reino" sem espaços, igual ao que o placar usa.
local function FullName(name, realm)
	if not name then return nil end
	if name:find("-", 1, true) then return name end
	return name .. "-" .. ((realm and realm ~= "") and realm or GetNormalizedRealmName() or "?")
end

--- Registro do personagem atual no banco da conta.
local function Char()
	local key = FullName(UnitFullName("player"))
	local char = ns.db.chars[key]
	if not char then
		char = { ratings = {}, history = {} }
		ns.db.chars[key] = char
	end
	char.class = select(2, UnitClass("player"))
	return char
end

--- Compara o rating atual com o último visto e grava uma linha no histórico quando houve partida.
local function Snapshot()
	local char = Char()
	local index = C_SpecializationInfo.GetSpecialization() -- no Forever pode não haver spec
	local spec = index and select(2, C_SpecializationInfo.GetSpecializationInfo(index)) or "?"
	for _, bracket in ipairs(BRACKETS) do
		local info = { GetPersonalRatedInfo(bracket.index) }
		local rating, played, won = info[1], info[bracket.played], info[bracket.won]
		if rating and played then
			local key = bracket.perSpec and (bracket.name .. " " .. spec) or bracket.name
			local old = char.ratings[key]
			char.ratings[key] = { rating = rating, played = played, won = won or 0, best = info[2] }
			-- Mais de 6 rounds/partidas de uma vez não é uma partida só (dados atrasados do servidor): não registra.
			if old and played > old.played and played - old.played <= 6 then
				local last = char.history[#char.history]
				if not (last and last.key == key and last.match == matchID) then
					last = { key = key, match = matchID, time = time(), games = 0, won = 0, delta = 0 }
					char.history[#char.history + 1] = last
					if #char.history > HISTORY_LIMIT then table.remove(char.history, 1) end
				end
				last.rating = rating
				last.delta = last.delta + rating - old.rating
				last.games = last.games + played - old.played
				last.won = last.won + (won or 0) - old.won
				last.mmr = pendingMMR or last.mmr
				pendingMMR = nil
			end
		end
	end
end

--- Lê o placar no fim da partida: seu MMR e o rating de todo mundo que jogou.
local function ReadScoreboard()
	for i = 1, GetNumBattlefieldScores() do
		local score = C_PvP.GetScoreInfo(i)
		local name = score and Plain(score.name)
		local rating = score and Plain(score.rating)
		if name and rating and rating > 0 then
			ns.db.seen[FullName(name)] = {
				rating = rating,
				spec = Plain(score.talentSpec),
				bracket = C_PvP.IsSoloShuffle() and "Solo Shuffle" or "arena/BG",
				time = time(),
			}
		end
	end
	local mine = C_PvP.GetScoreInfoByPlayerGuid(UnitGUID("player"))
	local mmr = mine and Plain(mine.postmatchMMR)
	if mmr and mmr > 0 then
		pendingMMR = mmr
		local history = Char().history
		local last = history[#history]
		if last and last.match == matchID then
			last.mmr = mmr
			pendingMMR = nil
		end
	end
end

--- Acrescenta no tooltip o último rating visto daquele jogador (fora de combate).
local function AddTooltip(tooltip)
	if tooltip ~= GameTooltip or InCombatLockdown() then return end
	local _, unit = tooltip:GetUnit()
	unit = Plain(unit)
	if not unit or not Plain(UnitIsPlayer(unit)) then return end
	local name, realm = UnitFullName(unit)
	if not Plain(name) then return end
	local seen = ns.db.seen[FullName(name, Plain(realm))]
	if not seen then return end
	tooltip:AddLine(ns.T("PvP visto %s: %d (%s%s)"):format(date("%d/%m", seen.time), seen.rating, seen.bracket,
		seen.spec and (", " .. seen.spec) or ""), 0.2, 1, 0.6)
	if seen.inspect then tooltip:AddLine(seen.inspect, 0.2, 1, 0.6) end
end

--- Mostra o resultado do inspect pedido com /mvsm inspect.
local function ShowInspect()
	local unit = inspectUnit
	inspectUnit = nil
	if not unit or not UnitExists(unit) then return end
	local shuffle = C_PaperDollInfo.GetInspectRatedSoloShuffleData()
	local text = ("2v2 %d, 3v3 %d, Shuffle %d"):format(GetInspectArenaData and GetInspectArenaData(1) or 0,
		GetInspectArenaData and GetInspectArenaData(2) or 0,
		shuffle and shuffle.rating or 0)
	local name = FullName(UnitFullName(unit))
	local seen = ns.db.seen[name] or { rating = 0, bracket = "inspect", time = time() }
	seen.inspect = text
	ns.db.seen[name] = seen
	ns.Print(name .. ": " .. text)
end

--- Pede ao servidor o PvP do alvo (precisa estar perto, fora de combate).
function M.Inspect()
	if InCombatLockdown() or not UnitIsPlayer("target") or not CanInspect("target") then
		ns.Print(ns.T("selecione um jogador da sua facção que esteja perto, fora de combate."))
		return
	end
	inspectUnit = "target"
	NotifyInspect("target")
end

--- Texto da aba de estatísticas: cada personagem com seus ratings e as últimas partidas.
function M.Report()
	local names = {}
	for name in pairs(ns.db.chars) do names[#names + 1] = name end
	table.sort(names)
	local lines = {}
	for _, name in ipairs(names) do
		local char = ns.db.chars[name]
		local color = C_ClassColor.GetClassColor(char.class or "PRIEST")
		lines[#lines + 1] = color and color:WrapTextInColorCode(name) or name
		if not next(char.ratings) then lines[#lines + 1] = "   " .. ns.T("Sem partidas ranqueadas nesta temporada ainda.") end
		for key, r in pairs(char.ratings) do
			if r.played > 0 then lines[#lines + 1] = "   " .. ns.T("%s: %d (melhor %d), %d de %d ganhos (%d%%)"):format(key, r.rating, r.best or 0, r.won, r.played,
				math.floor(100 * r.won / r.played + 0.5)) end
		end
		for i = #char.history, math.max(1, #char.history - 9), -1 do
			local h = char.history[i]
			lines[#lines + 1] = ("      %s %s: %d (%+d)%s, %d/%d"):format(date("%d/%m %H:%M", h.time), h.key, h.rating, h.delta,
				h.mmr and (" MMR " .. h.mmr) or "", h.won, h.games)
		end
		lines[#lines + 1] = " "
	end
	if #lines == 0 then return ns.T("Entre em cada personagem uma vez para ele aparecer aqui.") end
	return table.concat(lines, "\n")
end

--- Liga os eventos e o tooltip.
function M.Init()
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PVP_RATED_STATS_UPDATE", "PVP_MATCH_COMPLETE", "INSPECT_HONOR_UPDATE" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event)
		if event == "PVP_RATED_STATS_UPDATE" then
			Snapshot()
		elseif event == "INSPECT_HONOR_UPDATE" then
			ShowInspect()
		else
			if event == "PLAYER_ENTERING_WORLD" then
				local _, instanceType = IsInInstance()
				if instanceType == "arena" or instanceType == "pvp" then matchID = time() end
			else
				ReadScoreboard()
			end
			RequestRatedInfo()
		end
	end)
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, AddTooltip)
	RequestRatedInfo()
end
