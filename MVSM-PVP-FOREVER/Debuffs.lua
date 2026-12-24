-- Ideia do BigDebuffs: controle (CC) em ícone grande, em você, no grupo e nos frames de arena.
-- No 12.x o addon não lê qual aura caiu: o próprio jogo desenha dentro de um AuraContainer.
local _, ns = ...

local M = {}
ns.modules.debuffs = M

local samples, centre = {}, {}

--- Um ícone desenhado pelo jogo com a primeira aura da unidade que passar no filtro.
local function Container(parent, unit, filter, size, point, relative, x, y)
	local container = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	container:Hide() -- o jogo lê as auras ao mostrar, já com o grupo declarado
	container:SetPoint(point, relative, point, x, y)
	container:SetFrameStrata("HIGH")
	container:SetUnit(unit)
	container:AddAuraGroup("main", filter, {
		maxFrameCount = 1,
		sortMethod = AuraContainerSortMethod.AuraInstanceIDOnly,
		sortDirection = AuraContainerSortDirection.Normal,
		-- único momento em que o botão da aura pode ser montado
		initializeFrame = function(button)
			local icon = button:CreateTexture(nil, "ARTWORK")
			icon:SetAllPoints(button)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button:SetIcon(icon)
			local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
			cooldown:SetAllPoints(button)
			button:SetDurationCooldown(cooldown)
		end,
		layout = { elementWidth = size, elementHeight = size, elementSpacing = 0, lineSpacing = 0,
			elementSpacingX = 0, elementSpacingY = 0, layoutIndex = 1 },
	})
	container:Show()
	return container
end

--- Posições escolhidas: unidade, tamanho e deslocamento a partir do centro da tela.
local function Spots()
	local db = ns.db
	local spots = {}
	if db.debuffSelf then spots[#spots + 1] = { "player", db.debuffSize, db.debuffX, db.debuffY } end
	if db.debuffParty then
		for i = 1, 2 do
			local side = i == 1 and -1 or 1
			spots[#spots + 1] = { "party" .. i, db.debuffSize * 0.7, db.debuffX + side * db.debuffSize * 1.2, db.debuffY }
		end
	end
	return spots
end

--- Mostra ícones de exemplo por alguns segundos, onde os de verdade aparecem.
function M.Test()
	for _, sample in ipairs(samples) do sample:Hide() end
	for i, spot in ipairs(Spots()) do
		local sample = samples[i]
		if not sample then
			sample = CreateFrame("Frame", nil, UIParent)
			sample:SetFrameStrata("FULLSCREEN_DIALOG")
			sample.icon = sample:CreateTexture(nil, "ARTWORK")
			sample.icon:SetAllPoints()
			sample.label = sample:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			sample.label:SetPoint("TOP", sample, "BOTTOM", 0, -2)
			samples[i] = sample
		end
		sample:SetSize(spot[2], spot[2])
		sample:ClearAllPoints()
		sample:SetPoint("CENTER", UIParent, "CENTER", spot[3], spot[4])
		sample.icon:SetTexture(136071) -- ovelha
		sample.label:SetText(spot[1])
		sample:Show()
		C_Timer.After(4, function() sample:Hide() end)
	end
end

--- Reposiciona os ícones do centro depois de arrastar (fora de combate).
function M.Move()
	for _, spot in ipairs(Spots()) do
		local container = centre[spot[1]]
		if container then
			container:ClearAllPoints()
			container:SetPoint("CENTER", UIParent, "CENTER", spot[3], spot[4])
		end
	end
end

--- Cria os contêineres. Mudanças de tamanho e posição pedem recarregar.
function M.Init()
	if not ns.Enabled("debuffs") then return end
	for _, spot in ipairs(Spots()) do
		centre[spot[1]] = Container(UIParent, spot[1], "HARMFUL|CROWD_CONTROL", spot[2], "CENTER", UIParent, spot[3], spot[4])
	end
	for i, button in ipairs(ns.modules.frames.Buttons()) do
		local size = ns.db.frameHeight
		if ns.db.debuffArena then
			Container(button, "arena" .. i, "HARMFUL|CROWD_CONTROL", size, "RIGHT", button, -button:GetWidth() - 2, 0)
		end
		if ns.db.debuffDefensive then
			Container(button, "arena" .. i, "HELPFUL|BIG_DEFENSIVE", size, "RIGHT", button, -button:GetWidth() - size - 6, 0)
		end
	end
end
