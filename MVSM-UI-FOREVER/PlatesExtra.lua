-- O resto das nameplates: totens importantes, ícone de classe, seta dos aliados, barra de cast na cor
-- certa, placas menores apagadas e os ajustes que o jogo só tem espalhados nas opções.
local _, ns = ...

local M = {}
ns.modules.platesextra = M

local extras = setmetatable({}, { __mode = "k" })

-- id do NPC -> id da magia (só para o ícone)
M.TOTEMS = {
	[5925] = 8177, -- Grounding
	[5913] = 8143, -- Tremor
	[2630] = 2484, -- Earthbind
	[5923] = 8166, -- Poison Cleansing
	[5924] = 8170, -- Disease Cleansing
	[10467] = 16190, [11100] = 16190, [11101] = 16190, -- Mana Tide, um por nível da magia
	[3527] = 5394, [3906] = 5394, [3907] = 5394, [3908] = 5394, [3909] = 5394, -- Healing Stream
	[6112] = 8512, [7483] = 8512, [7484] = 8512, -- Windfury
}

-- ajuste do jogo, nome na janela e opções { valor, texto }
M.CHOICES = {
	{ "nameplateStyle", "Estilo da placa", { { "0", "Moderno" }, { "1", "Fino" }, { "2", "Bloco" }, { "3", "Foco na vida" },
		{ "4", "Foco no cast" }, { "5", "Antigo" }, { "6", "Clássico" } } },
	{ "nameplateSize", "Tamanho da placa", { { "1", "Pequeno" }, { "2", "Médio" }, { "3", "Grande" }, { "4", "Muito grande" }, { "5", "Enorme" } } },
	{ "nameplateAuraScale", "Tamanho das auras", { { "0.8", "80%" }, { "1", "100%" }, { "1.2", "120%" }, { "1.4", "140%" }, { "1.6", "160%" } } },
}
-- ajuste do jogo guardado em bits: nome do ajuste, bit e nome na janela
M.BITS = {
	{ "nameplateEnemyPlayerAuraDisplay", 1, "Buffs nos inimigos" },
	{ "nameplateEnemyPlayerAuraDisplay", 2, "Meus debuffs nos inimigos" },
	{ "nameplateEnemyPlayerAuraDisplay", 3, "CC nos inimigos" },
	{ "nameplateFriendlyPlayerAuraDisplay", 3, "CC nos aliados" },
	{ "nameplateCastBarDisplay", 1, "Nome da magia no cast" },
	{ "nameplateCastBarDisplay", 2, "Ícone no cast" },
	{ "nameplateCastBarDisplay", 3, "Alvo do cast" },
	{ "nameplateCastBarDisplay", 4, "Destacar casts importantes" },
	{ "nameplateSimplifiedTypes", 1, "Placas simples nos lacaios" },
	{ "nameplateSimplifiedTypes", 3, "Placas simples nos aliados" },
}

--- Lê ou troca um bit. Guarda o ajuste original como os outros (Restaurar ajustes do jogo).
function M.Bit(name, index, value)
	if value ~= nil and not InCombatLockdown() then
		local backup = ns.db.cvarBackup
		if backup[name] == nil then backup[name] = C_CVar.GetCVar(name) end
		C_CVar.SetCVarBitfield(name, index, value)
	end
	return C_CVar.GetCVarBitfield(name, index)
end

local function Known(value)
	if value ~= nil and not issecretvalue(value) then return value end
end

--- Texturas de uma placa, criadas na primeira vez.
local function Create(frame)
	local set = {}
	for _, key in ipairs({ "class", "totem", "pointer" }) do
		set[key] = frame.healthBar:CreateTexture(nil, "OVERLAY")
		set[key]:Hide()
	end
	set.class:SetPoint("RIGHT", frame.healthBar, "LEFT", -26, 0)
	set.totem:SetPoint("BOTTOM", frame.healthBar, "TOP", 0, 14)
	set.totem:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	set.glow = frame.healthBar:CreateTexture(nil, "ARTWORK", nil, 7)
	set.glow:SetPoint("TOPLEFT", set.totem, -2, 2)
	set.glow:SetPoint("BOTTOMRIGHT", set.totem, 2, -2)
	set.glow:Hide()
	set.pointer:SetPoint("BOTTOM", frame.healthBar, "TOP", 0, 16)
	set.pointer:SetTexture("Interface\\Minimap\\MinimapArrow")
	set.pointer:SetRotation(math.pi)
	return set
end

--- Totem importante: ícone grande em cima da placa.
local function Totem(set, unit, enemy)
	local spell
	if ns.db.plateTotems then
		local id = Known(UnitCreatureID(unit))
		spell = id and M.TOTEMS[id]
	end
	set.totem:SetShown(spell ~= nil)
	set.glow:SetShown(spell ~= nil)
	if not spell then return end
	set.totem:SetSize(ns.db.plateIconSize + 6, ns.db.plateIconSize + 6)
	set.totem:SetTexture(C_Spell.GetSpellTexture(spell))
	if enemy then set.glow:SetColorTexture(0.9, 0.15, 0.1, 1) else set.glow:SetColorTexture(0.1, 0.8, 0.3, 1) end
	return true
end

--- Ícone da classe. A classe pode ser secreta: vai direto para a textura, sem comparar.
local function Class(set, unit, enemy, player)
	local shown = player and ((enemy and ns.db.plateClassIcon) or (not enemy and ns.db.platePartyIcon and Known(UnitInParty(unit))))
	local ok
	if shown then
		local _, class = UnitClass(unit)
		ok = class ~= nil and pcall(function() set.class:SetAtlas(GetClassAtlas(class)) end)
		set.class:SetSize(ns.db.plateIconSize, ns.db.plateIconSize)
	end
	set.class:SetShown(ok and true or false)
end

--- Seta em cima dos aliados do grupo.
local function Pointer(set, unit, enemy, player)
	local shown = ns.db.platePointer and player and not enemy and Known(UnitInParty(unit)) and true or false
	set.pointer:SetShown(shown)
	if not shown then return end
	set.pointer:SetSize(ns.db.plateIconSize + 10, ns.db.plateIconSize + 10)
	local _, class = UnitClass(unit)
	local color = class and C_ClassColor.GetClassColor(class)
	if color then set.pointer:SetVertexColor(color:GetRGB()) end
end

--- Barra de cast com a textura do addon: laranja dá para interromper, cinza não dá.
function M.Cast(bar)
	if not M.running or not ns.db.plateCast then return end
	local path = ns.modules.media.Path(ns.db.styleTexture) or "Interface\\Buttons\\WHITE8X8"
	bar:SetStatusBarTexture(path)
	local kind = Known(bar.barType)
	local color = ns.db.plateCastColor
	if kind == "uninterruptable" or kind == "uninterruptible" then color = { 0.55, 0.55, 0.58 } end
	if kind == "interrupted" then color = { 0.8, 0.15, 0.1 } end
	bar:SetStatusBarColor(color[1], color[2], color[3])
end

--- Chamado a cada placa redesenhada (Plates.lua).
function M.Update(frame, unit, enemy)
	if not M.running then return end
	local set = extras[frame]
	if not set then
		set = Create(frame)
		extras[frame] = set
		local cast = frame.CastBarsContainer and frame.CastBarsContainer.castBar
		if cast and cast.UpdateBarFillTexture then hooksecurefunc(cast, "UpdateBarFillTexture", M.Cast) end
	end
	local player = Known(UnitIsPlayer(unit))
	local totem = Totem(set, unit, enemy)
	Class(set, unit, enemy, player)
	Pointer(set, unit, enemy, player)
	-- lacaios e guardiões mais apagados; totem importante e alvo ficam inteiros
	local minion = not totem and enemy and Known(UnitIsMinion(unit))
	local target = Known(UnitIsUnit(unit, "target"))
	frame.HealthBarsContainer:SetAlpha(minion and not target and ns.db.plateMinor / 100 or 1)
end

function M.Init()
	M.running = ns.Enabled("plates")
end
