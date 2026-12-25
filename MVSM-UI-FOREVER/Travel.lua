-- Viagem rápida (/mvsm viagem): tudo que leva o personagem a outro lugar, em uma janela. A lista sai do que ele
-- já tem: pedra de regresso, feitiços de xamã e druida, aparelhos de engenharia, teleportes e portais de mago.
-- Usar feitiço ou item é ação protegida: as linhas são o botão de ação do próprio jogo, que só funciona fora de combate.
local _, ns = ...

local M = {}
ns.modules.travel = M

local window

-- pedra de regresso e os aparelhos de engenharia de Gadgetzan e Visteterna
M.ITEMS = { 6948, 18986, 18984 }
M.SPELLS = { 556, 18960 } -- xamã e druida
-- mago, das duas facções: teleportes (Ventobravo, Altaforja, Darnassus; Orgrimmar, Cidade Baixa, Penhasco do Trovão) e portais na mesma ordem
M.CITIES = { 3561, 3562, 3565, 3567, 3563, 3566, 10059, 11416, 11419, 11417, 11418, 11420 }
local HEARTHSTONE = 6948

--- Segundos de recarga que faltam, ou nil.
local function Left(start, duration)
	if not start or issecretvalue(start) or issecretvalue(duration) or start == 0 or duration <= 2 then return end -- 2: recarga global
	local left = start + duration - GetTime()
	return left > 0 and left or nil
end

local function OneLine(text)
	return (text or ""):gsub("|n", " "):gsub("%s+", " ")
end

local function Spells(out, ids)
	for _, id in ipairs(ids) do
		if C_SpellBook.IsSpellKnown(id) then
			local info = C_Spell.GetSpellCooldown(id)
			out[#out + 1] = { type = "spell", id = id, name = C_Spell.GetSpellName(id) or "?", icon = C_Spell.GetSpellTexture(id),
				sub = OneLine(C_Spell.GetSpellDescription(id)), left = info and Left(info.startTime, info.duration) }
		end
	end
	return out
end

local function Home()
	local out = {}
	for _, id in ipairs(M.ITEMS) do
		local toy = PlayerHasToy(id) -- o aparelho pode estar na caixa de brinquedos em vez da bolsa
		if toy or C_Item.GetItemCount(id) > 0 then
			out[#out + 1] = { type = toy and "toy" or "item", id = id, name = C_Item.GetItemNameByID(id) or "?", icon = C_Item.GetItemIconByID(id),
				sub = id == HEARTHSTONE and GetBindLocation() or ns.T("Engenharia"), left = Left(C_Item.GetItemCooldown(id)) }
		end
	end
	return Spells(out, M.SPELLS)
end

local READ = {
	home = function() return Home(), "Nenhum atalho de viagem neste personagem." end,
	city = function() return Spells({}, M.CITIES), "Teleportes de cidade são do mago." end,
}

local function Time(seconds)
	if seconds >= 3600 then return ("%d h %02d"):format(seconds / 3600, seconds / 60 % 60) end
	return seconds >= 60 and ("%d min"):format(seconds / 60) or ("%d s"):format(seconds)
end

local function Paint(row, entry)
	row.icon:SetTexture(entry.icon)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.icon:SetDesaturated(entry.left ~= nil)
	row.name:SetText(entry.name)
	row.sub:SetText(entry.sub)
	row.right:SetText(entry.left and "|cff999999" .. Time(entry.left) .. "|r" or ns.T("Pronto"))
	row.under:SetText("")
	if InCombatLockdown() then return end
	row:SetAttribute("type1", entry.type)
	row:SetAttribute(entry.type .. "1", entry.type == "item" and "item:" .. entry.id or entry.id)
end

local function Tip(_, entry)
	if entry.type == "spell" then
		GameTooltip:SetSpellByID(entry.id)
	elseif entry.type == "toy" then
		GameTooltip:SetToyByItemID(entry.id)
	else
		GameTooltip:SetItemByID(entry.id)
	end
end

local function Create()
	window = ns.ListWindow("MVSMPVPTravel", {
		title = "Viagem rápida", key = "travelTab", rows = 10, seconds = 5, home = { "CENTER", 420, 60 },
		tabs = { { "home", "Geral" }, { "city", "Cidades" } },
		template = "InsecureActionButtonTemplate", -- a ação protegida, na versão do jogo para fora de combate
		events = { "SPELLS_CHANGED", "TOYS_UPDATED", "SPELL_UPDATE_COOLDOWN", "PLAYER_REGEN_DISABLED" },
		Setup = function(row)
			row:RegisterForClicks("LeftButtonUp")
			row:SetAttribute("useOnKeyDown", false)
		end,
		OnEvent = function(event)
			if event == "PLAYER_REGEN_DISABLED" then window:Hide() end
		end,
		Read = function(tab) return (READ[tab] or READ.home)() end,
		Paint = Paint, Tip = Tip,
	})
end

--- Abre ou fecha a janela.
function M.Toggle()
	if InCombatLockdown() then return ns.Print(ns.T("saia do combate para viajar.")) end
	if not window then Create() end
	window:SetShown(not window:IsShown())
end
