-- Cor do ícone nas barras do jogo: vermelho fora de alcance, azul sem recurso, cinza sem poder usar.
-- Não mede nada por conta própria: só pinta quando o jogo avisa que o alcance ou o uso mudou.
local _, ns = ...

local M = {}
ns.modules.barcolor = M

local far = {} -- botão -> espaço que o jogo disse estar fora de alcance

local function Paint(button)
	-- o próprio jogo está escurecendo o ícone (combate assistido)
	if button.actionCombatIndicationEnabled or not button.action or not button.icon then return end
	local color
	if far[button] == button.action then
		color = ns.db.barColorRange
	else
		local usable, short = C_ActionBar.IsUsableAction(button.action)
		if usable then return button.icon:SetVertexColor(1, 1, 1) end
		if not short then return button.icon:SetVertexColor(0.4, 0.4, 0.4) end
		color = ns.db.barColorPower
	end
	button.icon:SetVertexColor(color[1], color[2], color[3])
end

--- Repinta todos os botões, para quando a cor muda nas Opções.
function M.Refresh()
	if not M.running then return end
	for button in pairs(M.buttons) do
		if C_ActionBar.HasAction(button.action) then Paint(button) end
	end
end

function M.Init()
	if not ns.Enabled("barcolor") then return end
	M.buttons = {}
	for _, entry in ipairs(ns.modules.bars.LIST) do
		for i = 1, 12 do
			local button = _G[entry[2] .. i]
			if button and button.UpdateUsable then -- as de pet e de postura não têm
				M.buttons[button] = true
				hooksecurefunc(button, "UpdateUsable", Paint)
			end
		end
	end
	hooksecurefunc("ActionButton_UpdateRangeIndicator", function(button, checks, inRange)
		if not M.buttons[button] then return end
		far[button] = checks and not inRange and button.action or nil
		Paint(button)
	end)
	M.running = true
	M.Refresh()
end
