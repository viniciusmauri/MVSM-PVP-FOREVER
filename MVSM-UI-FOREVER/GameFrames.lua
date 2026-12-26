-- Ajustes nos retratos do jogo (jogador, alvo e foco), na ideia do BetterBlizzFrames. Só mexe no que
-- foi escolhido: cor e textura das barras, moldura escura, ícone de classe, escala, esconder enfeites
-- e tempo nas barras de cast. A classe pode ser secreta em combate e vai direto para a barra.
local _, ns = ...

local M = {}
ns.modules.gameframes = M

local hidden = setmetatable({}, { __mode = "k" }) -- o que escondemos, para devolver
local changed = setmetatable({}, { __mode = "k" }) -- barras, molduras e retratos já alterados

-- opção, nome na janela
M.HIDE = {
	{ "gfHidePvp", "Ícone PvP e prestígio" }, { "gfHideLevel", "Nível" }, { "gfHideName", "Nomes" },
	{ "gfHideLeader", "Ícone de líder" }, { "gfHideGroup", "Número do grupo" }, { "gfHideRole", "Ícone de função" },
	{ "gfHideGlow", "Brilho de combate e descanso" }, { "gfHideHits", "Dano no retrato" },
	{ "gfHideReputation", "Fundo do nome (alvo)" }, { "gfNoPortrait", "Layout sem retrato" },
}

--- Caminha pelos filhos de um frame; nil se o jogo não tiver algum deles.
local function Child(object, path)
	for key in path:gmatch("[^%.]+") do
		object = object and object[key]
	end
	return object
end

--- Peças dos três retratos, conforme a árvore de frames do jogo.
function M.Frames()
	local list = {}
	local function Add(unit, frame, main, contextual, container, mana)
		if not frame then return end
		local content = Child(frame, main)
		local context = Child(frame, contextual)
		local box = Child(frame, container)
		list[#list + 1] = {
			unit = unit, frame = frame, health = Child(content, "HealthBarsContainer.HealthBar"), mana = Child(content, mana),
			textures = { Child(box, "FrameTexture"), Child(box, "AlternatePowerFrameTexture") },
			portrait = Child(box, unit == "player" and "PlayerPortrait" or "Portrait"),
			hide = {
				gfHidePvp = { Child(context, "PvpIcon"), Child(context, "PVPIcon"), Child(context, "PrestigePortrait"),
					Child(context, "PrestigeBadge"), unit == "player" and PlayerPVPTimerText or nil },
				gfHideLevel = { unit == "player" and PlayerLevelText or Child(content, "LevelText") },
				gfHideName = { unit == "player" and PlayerName or Child(content, "Name") },
				gfHideLeader = { Child(context, "LeaderIcon") },
				gfHideGroup = { Child(context, "GroupIndicator") },
				gfHideRole = { Child(context, "RoleIcon") },
				gfHideGlow = { Child(content, "StatusTexture"), Child(context, "PlayerRestLoop"), Child(box, "Flash"),
					Child(box, "FrameFlash") },
				gfHideHits = { Child(content, "HitIndicator") },
				gfHideReputation = { Child(content, "ReputationColor") },
				gfNoPortrait = { Child(box, unit == "player" and "PlayerPortrait" or "Portrait"), Child(box, "FrameTexture"),
					Child(box, "AlternatePowerFrameTexture") },
			},
		}
	end
	Add("player", PlayerFrame, "PlayerFrameContent.PlayerFrameContentMain", "PlayerFrameContent.PlayerFrameContentContextual",
		"PlayerFrameContainer", "ManaBarArea.ManaBar")
	for unit, frame in pairs({ target = TargetFrame, focus = FocusFrame }) do
		Add(unit, frame, "TargetFrameContent.TargetFrameContentMain", "TargetFrameContent.TargetFrameContentContextual",
			"TargetFrameContainer", "ManaBar")
	end
	return list
end

local skinned = setmetatable({}, { __mode = "k" }) -- barra -> textura que o jogo usava

local function Path() return ns.modules.media.Path(ns.db.styleTexture) end

--- Põe a textura escolhida na barra, ou devolve a do jogo. Verdadeiro se a barra está com a nossa.
local function Skin(bar)
	if not bar or not bar.SetStatusBarTexture then return false end
	local path = Path()
	if path then
		local region = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
		local atlas = region and region.GetAtlas and region:GetAtlas()
		if atlas then
			skinned[bar] = atlas -- as nossas são arquivos, então um atlas é sempre do jogo
		elseif skinned[bar] == nil then
			skinned[bar] = region and region.GetTexture and region:GetTexture() or false
		end
		bar:SetStatusBarTexture(path)
		return true
	end
	if skinned[bar] then bar:SetStatusBarTexture(skinned[bar]) end
	skinned[bar] = nil
	return false
end

--- A barra de recurso do jogo vem pintada na própria arte; com outra textura, a cor é nossa.
local function Power(set)
	local bar = set.mana
	if Skin(bar) then
		local _, token = UnitPowerType(set.unit)
		local color = not issecretvalue(token) and token and PowerBarColor[token]
		if color then
			bar:SetStatusBarColor(color.r, color.g, color.b)
		else
			bar:SetStatusBarColor(0.2, 0.4, 1)
		end
		changed[bar] = true
	elseif bar and changed[bar] then
		bar:SetStatusBarColor(1, 1, 1)
		changed[bar] = nil
	end
end

local backing = setmetatable({}, { __mode = "k" }) -- barra -> fundo do layout sem retrato

--- Sem a moldura do jogo, as barras ganham um fundo escuro próprio. Nada é movido (frames protegidos).
local function Backing(bar)
	if not bar or not (ns.db.gfNoPortrait or backing[bar]) then return end
	if not backing[bar] then
		local shade = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
		shade:SetColorTexture(0, 0, 0, 0.7)
		shade:SetPoint("TOPLEFT", -2, 2)
		shade:SetPoint("BOTTOMRIGHT", 2, -2)
		backing[bar] = shade
	end
	backing[bar]:SetShown(ns.db.gfNoPortrait)
end

local big = setmetatable({}, { __mode = "k" }) -- barra do jogo -> barra grande

--- Vida grande: barra própria por cima da do jogo e da mana. Não mexe no tamanho das barras do jogo,
--- que são protegidas e voltam ao normal a cada troca de alvo.
local function BigHealth(set)
	local game, unit = set.health, set.unit
	if not game then return end
	local on = ns.db.gfBigHealth and unit ~= "player" -- o seu frame tem barras próprias, na MyFrame.lua
	local bar = big[game]
	if not bar then
		if not on or InCombatLockdown() then return end
		bar = CreateFrame("StatusBar", nil, set.frame)
		bar:SetFrameLevel((game:GetFrameLevel() or 0) + 2)
		bar:SetPoint("TOPLEFT", game, "TOPLEFT")
		bar:SetPoint("TOPRIGHT", game, "TOPRIGHT")
		bar:SetHeight(31)
		local shade = bar:CreateTexture(nil, "BACKGROUND")
		shade:SetAllPoints()
		shade:SetColorTexture(0, 0, 0, 0.85)
		bar.name = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		bar.name:SetPoint("LEFT", 4, 0)
		bar.name:SetPoint("RIGHT", -40, 0)
		bar.name:SetJustifyH("LEFT")
		bar.name:SetWordWrap(false)
		bar.value = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		bar.value:SetPoint("RIGHT", -4, 0)
		big[game] = bar
	end
	bar:SetShown(on and true or false)
	if not on or not UnitExists(unit) then return end
	bar:SetStatusBarTexture(ns.modules.media.Path(ns.db.styleTexture) or "Interface\\TargetingFrame\\UI-StatusBar")
	if ns.db.lifeColor == "game" then
		bar:SetStatusBarColor(0.1, 0.8, 0.1)
	else
		M.Color({ unit = unit, health = bar })
	end
	bar:SetMinMaxValues(0, UnitHealthMax(unit))
	bar:SetValue(UnitHealth(unit))
	bar.name:SetText(UnitName(unit))
	bar.value:SetFormattedText("%.0f%%", UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100))
end

--- Cor da barra de vida: classe do jogador; NPC fica vermelho se atacável, verde se não.
local function Color(set)
	local bar = set.health
	if not bar then return end
	if ns.db.lifeColor == "game" then
		if Path() then
			-- textura própria não traz o verde na arte: sem isto a barra fica branca
			changed[bar] = true
			bar:SetStatusBarDesaturated(false)
			bar:SetStatusBarColor(0.1, 0.8, 0.1)
		elseif changed[bar] then
			bar:SetStatusBarDesaturated(false)
			bar:SetStatusBarColor(1, 1, 1)
			changed[bar] = nil
		end
		return
	end
	changed[bar] = true
	bar:SetStatusBarDesaturated(true)
	if ns.db.lifeColor == "custom" then
		local c = ns.db.healthColor
		bar:SetStatusBarColor(c[1], c[2], c[3])
		return
	end
	local player = UnitIsPlayer(set.unit)
	if not issecretvalue(player) and not player then
		local enemy = UnitCanAttack("player", set.unit)
		if issecretvalue(enemy) then enemy = true end
		bar:SetStatusBarColor(enemy and 0.9 or 0.1, enemy and 0.15 or 0.8, 0.1)
		return
	end
	local _, class = UnitClass(set.unit)
	local color = C_ClassColor.GetClassColor(class)
	if color then bar:SetStatusBarColor(color:GetRGB()) end
end

M.Color = Color

--- Barras de vida e recurso: textura primeiro, cor depois.
local function Paint(set)
	Skin(set.health)
	Color(set)
	Power(set)
end

--- Ajudante e alvo do alvo: só textura e cor.
function M.Extra()
	local list = { { unit = "pet", health = PetFrameHealthBar, mana = PetFrameManaBar } }
	for unit, frame in pairs({ targettarget = TargetFrameToT, focustarget = FocusFrameToT }) do
		list[#list + 1] = { unit = unit, health = frame.HealthBar, mana = frame.ManaBar }
	end
	return list
end

--- Frames de grupo e raide do jogo: a cor quem pinta é o jogo, então basta a textura.
local function Compact(frame)
	if not frame or not frame.healthBar or (frame.IsForbidden and frame:IsForbidden()) then return end
	Skin(frame.healthBar)
	Skin(frame.powerBar)
end

local function CompactAll()
	for i = 1, 5 do Compact(_G["CompactPartyFrameMember" .. i]) end
	for i = 1, 40 do Compact(_G["CompactRaidFrame" .. i]) end
end

local function CastColor(asset)
	asset = asset:lower()
	if asset:find("uninterrupt") then return 0.65, 0.65, 0.65 end
	if asset:find("interrupt") then return 0.9, 0.1, 0.1 end
	if asset:find("channel") then return 0.2, 0.8, 0.2 end
	return 1, 0.7, 0
end

--- O jogo troca a arte da barra de cast conforme o tipo. Trocamos a textura e mantemos a cor do tipo;
-- se o nome da arte vier secreto, fica a do jogo, para não esconder o que não dá para interromper.
function M.Cast(bar)
	local busy, ours
	hooksecurefunc(bar, "SetStatusBarTexture", function(self, asset)
		if busy then return end
		local path = Path()
		if path and not issecretvalue(asset) and type(asset) == "string" then
			busy, ours = true, true
			self:SetStatusBarTexture(path)
			self:SetStatusBarColor(CastColor(asset))
			busy = false
		elseif ours then
			ours = nil
			self:SetStatusBarColor(1, 1, 1)
		end
	end)
end

local function Portrait(set)
	local portrait = set.portrait
	if not portrait then return end
	if ns.db.gfPortrait == "class" then
		local player = UnitIsPlayer(set.unit)
		if not issecretvalue(player) and player then
			local _, class = UnitClass(set.unit)
			if not issecretvalue(class) and CLASS_ICON_TCOORDS[class] then
				portrait:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
				portrait:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class]))
				changed[portrait] = true
				return
			end
		end
	end
	if changed[portrait] then
		portrait:SetTexCoord(0, 1, 0, 1)
		SetPortraitTexture(portrait, set.unit)
		changed[portrait] = nil
	end
end

--- Aplica cor, retrato, enfeites, moldura e textura nos três frames.
function M.Refresh()
	if not M.running then return end
	local db = ns.db
	CompactAll()
	for _, set in ipairs(M.Extra()) do Paint(set) end
	for _, set in ipairs(M.Frames()) do
		Paint(set)
		Portrait(set)
		Backing(set.health)
		Backing(set.mana)
		BigHealth(set)
		if set.portrait then ns.modules.borders.Portrait(set.portrait, not db.gfNoPortrait) end
		for key, regions in pairs(set.hide) do
			for _, region in pairs(regions) do
				if db[key] then
					hidden[region] = true
					region:SetAlpha(0)
				elseif hidden[region] then
					hidden[region] = nil
					region:SetAlpha(1)
				end
			end
		end
		for _, texture in pairs(set.textures) do
			if db.styleDark > 0 then
				local shade = 1 - db.styleDark / 100
				texture:SetDesaturated(true)
				texture:SetVertexColor(shade, shade, shade)
				changed[texture] = true
			elseif changed[texture] then
				texture:SetDesaturated(false)
				texture:SetVertexColor(1, 1, 1)
				changed[texture] = nil
			end
		end
	end
	ns.modules.myframe.Refresh()
end

--- Escala de cada retrato (fora de combate; só toca em quem saiu dos 100%).
function M.Scale()
	if not M.running or InCombatLockdown() then return end
	for _, entry in ipairs({ { PlayerFrame, "gfScalePlayer" }, { TargetFrame, "gfScaleTarget" }, { FocusFrame, "gfScaleFocus" } }) do
		local frame, percent = entry[1], ns.db[entry[2]]
		if frame and (percent ~= 100 or changed[frame]) then
			local SetScale = frame.SetScaleBase or frame.SetScale
			SetScale(frame, percent / 100)
			changed[frame] = percent ~= 100 or nil
		end
	end
end

local healers = setmetatable({}, { __mode = "k" }) -- dono -> ícone

--- Marca de healer em quem está no seu grupo com essa função. Do inimigo o jogo não diz a função.
function M.Healer(parent, anchor, unit, size, point, relative, x, y, on)
	local icon = healers[parent]
	if not icon then
		if not on then return end
		icon = parent:CreateTexture(nil, "OVERLAY", nil, 7)
		icon:SetAtlas("UI-LFG-RoleIcon-Healer")
		icon:SetPoint(point, anchor, relative, x, y)
		healers[parent] = icon
	end
	local role = on and UnitExists(unit) and UnitGroupRolesAssigned(unit)
	icon:SetSize(size, size)
	icon:SetShown(not issecretvalue(role) and role == "HEALER")
end

-- raça -> magia racial (só o ícone)
local RACIALS = { Human = 20600, Orc = 20572, Dwarf = 20594, NightElf = 20580, Scourge = 7744, Tauren = 20549, Gnome = 20589, Troll = 20554 }
local racials = setmetatable({}, { __mode = "k" }) -- retrato -> ícone

local function Racial(set)
	local portrait = set.portrait
	if not portrait or not (ns.db.gfRacial or racials[portrait]) then return end
	if not racials[portrait] then
		local icon = set.frame:CreateTexture(nil, "OVERLAY", nil, 6)
		icon:SetSize(22, 22)
		icon:SetPoint("BOTTOMRIGHT", portrait, "BOTTOMRIGHT", 4, -4)
		racials[portrait] = icon
	end
	local spell
	if ns.db.gfRacial and UnitExists(set.unit) then
		local player = UnitIsPlayer(set.unit)
		if not issecretvalue(player) and player then
			local _, race = UnitRace(set.unit)
			if not issecretvalue(race) then spell = race and RACIALS[race] end
		end
	end
	if spell then racials[portrait]:SetTexture(C_Spell.GetSpellTexture(spell)) end
	racials[portrait]:SetShown(spell and true or false)
end

--- Segundos restantes ao lado da barra de cast.
local function CastTimer(bar, unit)
	local text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("LEFT", bar, "RIGHT", 4, 0)
	local elapsed, icon = 0, nil
	bar:HookScript("OnUpdate", function(_, delta)
		elapsed = elapsed + delta
		if elapsed < 0.05 then return end
		elapsed = 0
		-- a sua barra vem sem o ícone da magia; alvo e foco já têm o do jogo
		if unit == "player" and (ns.db.gfCastIcon or icon) then
			if not icon then
				icon = bar:CreateTexture(nil, "OVERLAY")
				icon:SetSize(22, 22)
				icon:SetPoint("RIGHT", bar, "LEFT", -5, 0)
			end
			local texture = select(3, UnitCastingInfo(unit))
			if texture == nil then texture = select(3, UnitChannelInfo(unit)) end
			icon:SetShown(ns.db.gfCastIcon and texture ~= nil)
			if texture ~= nil then icon:SetTexture(texture) end
		end
		local duration = ns.db.gfCastTimer and (UnitCastingDuration(unit) or UnitChannelDuration(unit))
		if duration then
			text:SetFormattedText("%.1f", duration:GetRemainingDuration())
		else
			text:SetText("")
		end
	end)
end

local absorbs = setmetatable({}, { __mode = "k" }) -- barra -> texto
local swords = setmetatable({}, { __mode = "k" }) -- retrato -> ícone

--- Escudo de absorção escrito na vida e espadas em alvo ou foco em combate.
function M.Status()
	if not M.running then return end
	for _, set in ipairs(M.Frames()) do
		local bar = ns.modules.myframe.Bar(set.unit) or set.health
		if bar and (ns.db.gfAbsorb or absorbs[bar]) then
			if not absorbs[bar] then
				absorbs[bar] = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
				absorbs[bar]:SetPoint("BOTTOM", bar, "TOP", 0, 1)
				absorbs[bar]:SetTextColor(0.6, 0.85, 1)
			end
			if ns.db.gfAbsorb then
				absorbs[bar]:SetText(C_StringUtil.TruncateWhenZero(UnitGetTotalAbsorbs(set.unit)))
			else
				absorbs[bar]:SetText("")
			end
		end
		local portrait = set.portrait
		if portrait and set.unit ~= "player" then
			M.Healer(set.frame, portrait, set.unit, 22, "TOPRIGHT", "TOPRIGHT", 6, 6, ns.db.gfHealer)
			Racial(set)
		end
		if portrait and set.unit ~= "player" and (ns.db.gfCombatIcon or swords[portrait]) then
			if not swords[portrait] then
				local icon = set.frame:CreateTexture(nil, "OVERLAY", nil, 7)
				icon:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
				icon:SetTexCoord(0.5, 1, 0, 0.49)
				icon:SetSize(28, 28)
				icon:SetPoint("LEFT", portrait, "RIGHT", -6, 0)
				swords[portrait] = icon
			end
			swords[portrait]:SetShown(ns.db.gfCombatIcon and UnitAffectingCombat(set.unit) and true or false)
		end
	end
end

--- Só as barras grandes: a vida muda o tempo todo.
function M.Health(unit)
	for _, set in ipairs(M.Frames()) do
		if set.unit == unit then BigHealth(set) end
	end
end

--- Liga os ajustes e reaplica quando o jogo redesenha os frames.
function M.Init()
	if not ns.Enabled("gameframes") then return end
	M.running = true
	for unit, bar in pairs({ player = PlayerCastingBarFrame, target = TargetFrameSpellBar, focus = FocusFrameSpellBar }) do
		CastTimer(bar, unit)
		M.Cast(bar)
	end
	if PetCastingBarFrame then M.Cast(PetCastingBarFrame) end
	local events = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
		"UNIT_PORTRAIT_UPDATE", "PLAYER_REGEN_ENABLED", "UNIT_DISPLAYPOWER", "UNIT_PET", "GROUP_ROSTER_UPDATE", "PLAYER_UPDATE_RESTING" }) do
		events:RegisterEvent(event)
	end
	events:SetScript("OnEvent", function()
		M.Refresh()
		M.Scale()
		M.Status()
	end)
	local status = CreateFrame("Frame")
	-- um quadro por unidade: RegisterUnitEvent não aceita a lista toda
	for _, unit in ipairs({ "target", "focus" }) do
		local health = CreateFrame("Frame")
		health:RegisterUnitEvent("UNIT_HEALTH", unit)
		health:RegisterUnitEvent("UNIT_MAXHEALTH", unit)
		health:SetScript("OnEvent", function()
			if ns.db.gfBigHealth then M.Health(unit) end
		end)
	end
	status:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED")
	status:RegisterEvent("UNIT_FLAGS")
	status:SetScript("OnEvent", function(_, _, unit)
		if unit == "player" or unit == "target" or unit == "focus" then M.Status() end
	end)
	-- dica do mundo (dono é a tela, não um botão) some em combate
	GameTooltip:HookScript("OnShow", function(tooltip)
		if ns.db.gfTooltipCombat and InCombatLockdown() and tooltip:GetOwner() == UIParent then tooltip:Hide() end
	end)
	-- o jogo repinta a barra e o retrato por conta própria
	for _, name in ipairs({ "UnitFrameHealthBar_Update", "UnitFramePortrait_Update", "UnitFrameManaBar_UpdateType" }) do
		if _G[name] then
			hooksecurefunc(name, function()
				for _, set in ipairs(M.Frames()) do
					Paint(set)
					Portrait(set)
				end
			end)
		end
	end
	if DefaultCompactUnitFrameSetup then hooksecurefunc("DefaultCompactUnitFrameSetup", Compact) end
	M.Refresh()
	M.Scale()
	M.Status()
end
