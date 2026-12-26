-- Configuração do addon: uma para a conta ou uma só do personagem.
-- ns.db é uma tabela só. As chaves de configuração em uso ficam nela; as dos outros ficam guardadas à parte e
-- trocam de lugar no login, antes de qualquer módulo ler. Dados (ouro, histórico, preços...) nunca trocam.
local _, ns = ...

local M = {}
ns.modules.settings = M

-- Chaves dos padrões que são dado, não configuração.
M.DATA = {}
for key in ([[lang chars cvarBackup waypoints chats collapsed bugLog bugSession wardrobeFilters wardrobeList
	auctionLists auctionListIndex auctionHistory auctionScan prices auctionDays auctionPosts auctionBatch inventory warband
	reagentUses reagentBuild builds goldNodes goldLog goldTargets barSets barUndo resStarted cooldownNumbers]]):gmatch("%S+") do
	M.DATA[key] = true
end
-- Configuração sem valor padrão: só existe depois que a pessoa mexe.
local EXTRA = { "position", "arrowPos", "coordsPos", "uiPrevious", "profile", "profileBackup", "themeBefore" }

local function Copy(value)
	return type(value) == "table" and CopyTable(value) or value
end

local function Each(run)
	for key in pairs(ns.DEFAULTS) do
		if not M.DATA[key] then run(key) end
	end
	for _, key in ipairs(EXTRA) do run(key) end
end

local function Read(db)
	local copy = {}
	Each(function(key) copy[key] = Copy(db[key]) end)
	return copy
end

--- Põe uma configuração em uso. O que ela não tiver volta ao padrão.
local function Put(db, from)
	Each(function(key)
		local value = from[key]
		if value == nil then value = ns.DEFAULTS[key] end
		db[key] = Copy(value)
	end)
end

--- Chave do personagem. Serve já no carregamento, quando o jogo ainda não dá o GUID que ns.Me usa; no Forever o
-- nome é único na região.
function M.Me()
	return ns.Short(UnitNameUnmodified("player") .. "-" .. (GetRealmName() or ""))
end

--- No carregamento: põe em uso a configuração deste personagem, ou a da conta se ele não tiver uma só dele.
function M.Load(db)
	db.ownSettings = db.ownSettings or {}
	local me = M.Me()
	local want = db.ownSettings[me] and me or nil
	if db.activeSettings == want then return end
	if db.activeSettings then db.ownSettings[db.activeSettings] = Read(db) else db.sharedSettings = Read(db) end
	Put(db, want and db.ownSettings[want] or db.sharedSettings or {})
	db.activeSettings = want
end

function M.IsOwn()
	return ns.db.activeSettings ~= nil
end

--- Separa este personagem (começa igual ao que está em uso) ou o devolve à configuração da conta.
function M.SetOwn(on)
	local db, me = ns.db, M.Me()
	if on == M.IsOwn() then return end
	if on then
		db.sharedSettings = Read(db)
		db.ownSettings[me], db.activeSettings = {}, me
	else
		db.ownSettings[me], db.activeSettings = nil, nil
		Put(db, db.sharedSettings or {})
	end
end

--- A configuração deste personagem passa a ser a da conta. Quem tem uma só sua continua com ela.
-- Devolve a que a conta usava.
function M.ToAccount()
	local db = ns.db
	if not M.IsOwn() then return end
	local before = db.sharedSettings
	db.sharedSettings = nil
	db.ownSettings[M.Me()], db.activeSettings = nil, nil
	return before
end

--- Desfaz o ToAccount: a conta volta à de antes e o personagem fica com a dele.
function M.FromAccount(before)
	M.SetOwn(true)
	ns.db.sharedSettings = before
end

--- Cópia da configuração que um personagem usa hoje.
function M.Of(who)
	local db = ns.db
	if (db.ownSettings[who] and who or nil) == db.activeSettings then return Read(db) end
	return CopyTable(db.ownSettings[who] or db.sharedSettings or {})
end

--- Este personagem passa a usar uma cópia, só dele.
function M.Use(copy)
	M.SetOwn(true)
	Put(ns.db, copy)
end

--- Os dois usam a mesma configuração da conta? Aí não há o que copiar.
function M.SameAs(who)
	return who == M.Me() or not M.IsOwn() and not ns.db.ownSettings[who]
end
