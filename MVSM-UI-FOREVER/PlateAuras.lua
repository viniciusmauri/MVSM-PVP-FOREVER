-- Filtro de auras por magia nas nameplates inimigas, na ideia do BetterBlizzPlates. O jogo desenha os
-- ícones num AuraContainer e é ele que compara o id: o addon não lê a aura. Pela regra do 12.x isso só
-- vale para debuffs em inimigos; buffs de inimigo não podem ser filtrados por id.
local _, ns = ...

local M = {}
ns.modules.plateauras = M

local containers = setmetatable({}, { __mode = "k" }) -- placa -> contêiner

--- "118, 33786" -> { [118] = true, [33786] = true }
function M.Set(text)
	local set = {}
	for id in (text or ""):gmatch("%d+") do set[tonumber(id)] = true end
	return set
end

--- Os dois grupos: os destacados (de qualquer pessoa) e os meus debuffs sem os escondidos.
function M.Groups()
	local watch, hide = M.Set(ns.db.plateAuraWatch), M.Set(ns.db.plateAuraHide)
	local skip = {}
	for id in pairs(hide) do skip[id] = true end
	for id in pairs(watch) do skip[id] = true end
	local size = ns.db.plateIconSize
	return {
		{ key = "watch", filter = "HARMFUL", size = size + 8, max = next(watch) and 4 or 0, filters = { includeSpellIDs = watch } },
		{ key = "mine", filter = "HARMFUL|PLAYER", size = size, max = next(hide) and 6 or 0, filters = { excludeSpellIDs = skip } },
	}
end

--- Há alguma lista preenchida?
local function Wanted()
	return next(M.Set(ns.db.plateAuraWatch)) ~= nil or next(M.Set(ns.db.plateAuraHide)) ~= nil
end

local function Create(frame)
	local container = CreateFrame("AuraContainer", nil, frame, "CustomAuraContainerTemplate")
	container:Hide() -- o jogo lê as auras ao mostrar, já com os grupos declarados
	container:SetPoint("BOTTOM", frame.healthBar, "TOP", 0, 36)
	for index, group in ipairs(M.Groups()) do
		container:AddAuraGroup(group.key, group.filter, {
			maxFrameCount = group.max,
			candidateFilters = group.filters,
			sortMethod = AuraContainerSortMethod.AuraInstanceIDOnly,
			sortDirection = AuraContainerSortDirection.Normal,
			initializeFrame = function(button)
				local icon = button:CreateTexture(nil, "ARTWORK")
				icon:SetAllPoints(button)
				icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				button:SetIcon(icon)
				local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
				cooldown:SetAllPoints(button)
				button:SetDurationCooldown(cooldown)
			end,
			layout = { elementWidth = group.size, elementHeight = group.size, elementSpacing = 2, lineSpacing = 2, layoutIndex = index },
		})
	end
	return container
end

--- Chamado a cada placa redesenhada (Plates.lua). Só placas inimigas.
function M.Update(frame, unit, enemy)
	local container = containers[frame]
	if not enemy or not (container or Wanted()) then
		if container then container:Hide() end
		return
	end
	if not container then
		container = Create(frame)
		containers[frame] = container
	end
	container:SetUnit(unit)
	container:Show()
end

--- Listas mudaram: atualiza os contêineres que já existem e redesenha as placas.
function M.Refresh()
	local groups = M.Groups()
	for _, container in pairs(containers) do
		for _, group in ipairs(groups) do
			container:SetAuraGroupCandidateFilters(group.key, group.filters)
			container:SetAuraGroupMaxFrameCount(group.key, group.max)
		end
	end
	ns.modules.plates.Refresh()
end
