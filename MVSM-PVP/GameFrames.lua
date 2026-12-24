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
	{ "gfHideReputation", "Fundo do nome (alvo)" },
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
					Child(context, "PrestigeBadge") },
				gfHideLevel = { unit == "player" and PlayerLevelText or Child(content, "LevelText") },
				gfHideName = { unit == "player" and PlayerName or Child(content, "Name") },
				gfHideLeader = { Child(context, "LeaderIcon") },
				gfHideGroup = { Child(context, "GroupIndicator") },
				gfHideRole = { Child(context, "RoleIcon") },
				gfHideGlow = { Child(content, "StatusTexture"), Child(context, "PlayerRestLoop"), Child(box, "Flash"),
					Child(box, "FrameFlash") },
				gfHideHits = { Child(content, "HitIndicator") },
				gfHideReputation = { Child(content, "ReputationColor") },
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

--- Segundos restantes ao lado da barra de cast.
local function CastTimer(bar, unit)
	local text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("LEFT", bar, "RIGHT", 4, 0)
	local elapsed = 0
	bar:HookScript("OnUpdate", function(_, delta)
		elapsed = elapsed + delta
		if elapsed < 0.05 then return end
		elapsed = 0
		local duration = ns.db.gfCastTimer and (UnitCastingDuration(unit) or UnitChannelDuration(unit))
		if duration then
			text:SetFormattedText("%.1f", duration:GetRemainingDuration())
		else
			text:SetText("")
		end
	end)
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
end
