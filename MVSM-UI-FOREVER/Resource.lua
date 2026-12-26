-- Barra de recurso da classe: a do próprio jogo (Personal Resource Display), com o visual do addon.
-- O jogo continua dono dela, então mana, raiva, energia e combo points seguem certos em toda classe e forma.
-- Tamanho e quando aparece vão para o layout "MVSM UI" do Modo de Edição; a posição muda em Editar UI.
local _, ns = ...

local M = {}
ns.modules.resource = M

local CVAR = "nameplateShowSelf" -- a opção do jogo que liga a barra

local function Frame()
	return PersonalResourceDisplayFrame
end

--- O jogo pode desligar a barra por regra do servidor.
function M.Missing()
	return not Frame() or C_GameRules.IsGameRuleActive(Enum.GameRule.PersonalResourceDisplayDisabled)
end

--- Barras de vida, recurso e recurso alternativo, as que existirem.
local function Bars()
	local frame, list = Frame(), {}
	if not frame then return list end
	list[1] = frame.HealthBarsContainer and frame.HealthBarsContainer.healthBar
	list[#list + 1] = frame.PowerBar
	list[#list + 1] = frame.AlternatePowerBar
	return list
end

local done = {}
local tinted

--- Vida na cor da classe do personagem. O jogo repõe a dele quando relê o layout.
local function Tint()
	local frame = Frame()
	local health = frame.HealthBarsContainer and frame.HealthBarsContainer.healthBar
	if not health then return end
	if not tinted then
		tinted = true
		if frame.UpdateHealthColor then hooksecurefunc(frame, "UpdateHealthColor", function() if ns.db.resClass then Tint() end end) end
	end
	local _, class = UnitClass("player")
	local color = ns.db.resClass and C_ClassColor.GetClassColor(class) or PERSONAL_RESOURCE_DISPLAY_DEFAULT_HEALTH_COLOR
	if color then health:SetStatusBarColor(color:GetRGB()) end
end

--- Troca o fundo do jogo pela caixa do addon, uma vez, e a textura e a fonte sempre que mudarem.
function M.Refresh()
	if not M.running then return end
	local frame = Frame()
	local path = ns.modules.media.Path(ns.db.styleTexture)
	for _, bar in ipairs(Bars()) do
		if not done[bar] then
			done[bar] = true
			for _, region in ipairs({ bar:GetRegions() }) do
				if region.GetAtlas and region:GetAtlas() == "UI-HUD-CoolDownManager-Bar-BG" then region:SetAlpha(0) end
			end
			ns.modules.style.Box(bar, -1, 1, 1, -1)
		end
		-- a alternativa (mana do Druid em forma e do Priest) tem arte própria, que o jogo repõe
		if path and bar ~= frame.AlternatePowerBar then bar:SetStatusBarTexture(path) end
		for _, key in ipairs({ "TextString", "LeftText", "RightText" }) do
			if bar[key] then
				local _, size = bar[key]:GetFont()
				ns.FrameFont(bar[key], math.max(11, size or 0))
			end
		end
	end
	Tint()
end

--- Liga ou desliga a barra no jogo.
function M.Show(on)
	if InCombatLockdown() then return end
	C_CVar.SetCVar(CVAR, on and "1" or "0")
end

function M.IsShown()
	return C_CVar.GetCVarBool(CVAR) and true or false
end

--- Embaixo dos pés do personagem, que fica no meio da tela; a conta segue a altura dela.
local function Under()
	return -math.max(190, UIParent:GetHeight() * 0.22)
end

--- Grava os ajustes no layout MVSM UI e pede para recarregar. Os valores vão como o jogo guarda: em passos do mínimo.
--- center também leva a barra para o meio, embaixo do personagem.
function M.Apply(center)
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para editar.")) end
	if M.Missing() then return end
	local db, S = ns.db, Enum.EditModePersonalResourceDisplaySetting
	local Visible = Enum.PersonalResourceDisplayVisibleSetting
	local saved = ns.modules.unlock.SaveSettings(Frame(), {
		[S.Size] = (db.resSize - 70) / 10,
		[S.BarWidth] = (db.resWidth - 50) / 10,
		[S.HealthBarHeight] = db.resHeight - 10,
		[S.PowerBarHeight] = db.resHeight - 10,
		[S.VisibleSetting] = db.resCombat and Visible.InCombat or Visible.Always,
		[S.HideHealth] = db.resHealth and 0 or 1,
		[S.ShowBarText] = db.resText and 1 or 0,
		[S.HideClassInfoOnPlayerFrame] = db.resPlayer and 0 or 1,
		[S.ShowClassColor] = db.resClass and 1 or 0,
	}, center == true and { 0, Under() / (db.resSize / 100) } or nil) -- o jogo mede o deslocamento na escala da barra
	if saved then ns.modules.unlock.AskReload() end
end

--- A barra vem desligada no jogo: liga uma vez, e depois vale o que a pessoa escolher.
local First
function First()
	if ns.db.resStarted then return end
	if InCombatLockdown() then
		local wait = CreateFrame("Frame")
		wait:RegisterEvent("PLAYER_REGEN_ENABLED")
		wait:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			First()
		end)
		return
	end
	ns.db.resStarted = true
	M.Show(true)
end

function M.Center()
	M.Apply(true)
end

--- De fábrica o jogo põe a barra em cima do retrato do jogador. Oferece o centro uma vez, a quem nunca a mudou de lugar.
local function Offer()
	if ns.db.resAsked or InCombatLockdown() or IsInInstance() or not M.IsShown() then return end
	if not ns.modules.unlock.IsDefault(Frame()) then return end
	ns.db.resAsked = true
	ns.modules.unlock.Ask(ns.T("A barra de vida e recurso está em cima do seu retrato. Pôr no centro, embaixo do personagem?"), ns.T("Centralizar"), M.Center)
end

function M.Init()
	if not ns.Enabled("resource") or M.Missing() then return end
	M.running = true
	First()
	M.Refresh()
	C_Timer.After(4, Offer)
end
