-- Nameplates: ajustes do próprio jogo (CVars) e, por cima das placas, textura, cor, texto de vida,
-- número de arena e marca de alvo e foco. Vida e nome podem ser secretos no 12.x.
local _, ns = ...

local M = {}
ns.modules.plates = M

-- CVar do jogo e nome na janela
M.TOGGLES = {
	{ "nameplateShowEnemies", "Placas inimigas" },
	{ "nameplateShowFriendlyPlayers", "Placas aliadas" },
	{ "nameplateShowClassColor", "Cor de classe nos inimigos" },
	{ "nameplateShowFriendlyClassColor", "Cor de classe nos aliados" },
	{ "nameplateShowEnemyPets", "Pets inimigos" },
	{ "nameplateShowEnemyGuardians", "Guardiões inimigos" },
	{ "nameplateShowEnemyTotems", "Totens inimigos" },
	{ "nameplateShowEnemyMinions", "Lacaios inimigos" },
}
M.SCALES = { { "nameplateGlobalScale", "Escala geral" }, { "nameplateSelectedScale", "Escala do alvo" } }
M.TEXTS = { "percent", "health", "none" }

-- o que este módulo criou em cada placa; tabela própria para não gravar nada nos frames do jogo
local extras = setmetatable({}, { __mode = "k" })

--- Guarda o valor original e grava o CVar (o jogo recusa em combate).
function M.SetCVar(name, value)
	if InCombatLockdown() then return end
	if ns.db.cvarBackup[name] == nil then ns.db.cvarBackup[name] = C_CVar.GetCVar(name) end
	C_CVar.SetCVar(name, tostring(value))
end

--- Devolve os CVars ao que eram antes do primeiro ajuste.
function M.Restore()
	if InCombatLockdown() then return end
	for name, value in pairs(ns.db.cvarBackup) do C_CVar.SetCVar(name, value) end
	ns.db.cvarBackup = {}
end

--- Cria os textos e marcas sobre uma barra de vida (usado nas placas e na amostra da janela).
function M.Decorate(bar)
	local set = { bar = bar }
	for key, point in pairs({ text = { "CENTER", "CENTER", 0 }, number = { "RIGHT", "LEFT", -6 },
		left = { "RIGHT", "LEFT", -22 }, right = { "LEFT", "RIGHT", 6 } }) do
		local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint(point[1], bar, point[2], point[3], 0)
		set[key] = label
	end
	return set
end

--- Pinta a vida do inimigo: cor da classe (jogador) com NPC em vermelho, ou a cor própria.
-- A classe pode ser secreta, então a cor vai direto para a barra, sem comparar nada.
function M.Paint(set)
	local db = ns.db
	if set.enemy == false or db.lifeColor == "game" then return end
	if db.lifeColor == "custom" then
		set.bar:SetStatusBarColor(db.healthColor[1], db.healthColor[2], db.healthColor[3])
		return
	end
	local unit = set.unit or "player" -- a amostra da janela usa a classe do próprio personagem
	local player = UnitIsPlayer(unit)
	if not issecretvalue(player) and not player then
		set.bar:SetStatusBarColor(0.9, 0.15, 0.15)
		return
	end
	local _, class = UnitClass(unit)
	local color = C_ClassColor.GetClassColor(class)
	if color then set.bar:SetStatusBarColor(color:GetRGB()) end
end

--- Aplica textura, cor, tamanho e marcas. mark é "target", "focus" ou nil.
function M.Style(set, mark, number)
	local db = ns.db
	local frames = ns.modules.frames
	local path = ns.modules.media.Path(db.styleTexture)
	if path then set.bar:SetStatusBarTexture(path) end
	M.Paint(set)
	for _, key in ipairs({ "text", "number", "left", "right" }) do
		set[key]:SetFont(STANDARD_TEXT_FONT, key == "text" and db.plateFontSize or db.plateFontSize + 4, "OUTLINE")
	end
	local shown = (mark == "target" and db.plateTargetMark) or (mark == "focus" and db.plateFocusMark)
	set.left:SetText(shown and ">" or "")
	set.right:SetText(shown and "<" or "")
	if shown then
		local r, g = 1, mark == "target" and 1 or 0.5
		set.left:SetTextColor(r, g, mark == "target" and 1 or 0)
		set.right:SetTextColor(r, g, mark == "target" and 1 or 0)
	end
	set.number:SetText(db.plateArenaNumber and number or "")
end

--- Número da arena de uma unidade: pergunta ao jogo e, se ele não disser, compara o nome. Se o jogo
--- esconder o nome, ou dois baterem, não devolve nada: errado é pior.
local function ArenaNumber(unit)
	local _, instanceType = IsInInstance()
	if instanceType ~= "arena" then return end
	for i = 1, 3 do
		local ok, same = pcall(UnitIsUnit, unit, "arena" .. i)
		if ok and not issecretvalue(same) and same then return i end
	end
	local name = UnitName(unit)
	if issecretvalue(name) then return end
	local found
	for i = 1, 3 do
		local other = UnitName("arena" .. i)
		if not issecretvalue(other) and other and other == name then
			if found then return end
			found = i
		end
	end
	return found
end

M.ArenaNumber = ArenaNumber

--- Vida escrita na placa.
local function Health(set, unit)
	if ns.db.plateText == "percent" then
		set.text:SetFormattedText("%.0f%%", UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100))
	elseif ns.db.plateText == "health" then
		set.text:SetText(AbbreviateNumbers(UnitHealth(unit)))
	else
		set.text:SetText("")
	end
end

--- Placa e conjunto de uma unidade; nil se não há placa ou se o jogo a proíbe.
local function Get(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	local frame = plate and plate.UnitFrame
	if not frame or frame:IsForbidden() or not frame.healthBar then return end
	extras[frame] = extras[frame] or M.Decorate(frame.healthBar)
	return extras[frame], plate
end

--- Redesenha a placa de uma unidade.
local function Update(unit)
	local set, plate = Get(unit)
	if not set then return end
	local enemy = UnitCanAttack("player", unit)
	if issecretvalue(enemy) then enemy = true end -- sem saber, trata como inimigo
	set.enemy, set.unit = enemy, unit
	local mark = plate == C_NamePlate.GetNamePlateForUnit("target") and "target"
		or plate == C_NamePlate.GetNamePlateForUnit("focus") and "focus" or nil
	M.Style(set, mark, ArenaNumber(unit))
	Health(set, unit)
end

--- Redesenha todas as placas visíveis.
function M.Refresh()
	if not M.running then return end
	for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
		local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
		if unit then Update(unit) end
	end
end

--- Passa a acompanhar as placas.
function M.Init()
	if not ns.Enabled("plates") then return end
	M.running = true
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "UNIT_HEALTH", "UNIT_MAXHEALTH",
		"PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function(_, event, unit)
		if event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_FOCUS_CHANGED" then
			M.Refresh()
		elseif unit and unit:find("^nameplate") then
			if event == "NAME_PLATE_UNIT_ADDED" then
				Update(unit)
			else
				local set = Get(unit) -- vida muda o tempo todo: só o texto é refeito
				if set then Health(set, unit) end
			end
		end
	end)
	-- o jogo repinta a barra quando quer; o hook também dispara em frames de grupo, que não estão na tabela
	hooksecurefunc("CompactUnitFrame_UpdateHealthColor", function(frame)
		local set = extras[frame]
		if set and set.enemy then M.Paint(set) end
	end)
end
