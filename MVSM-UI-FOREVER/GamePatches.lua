-- Patches do jogo: resumo do que mudou no Forever em cada leva, com o PvP e as classes primeiro. Texto próprio, feito
-- a partir das notas oficiais; o endereço delas vai junto. O jogo segue no 1.60.1 e muda por hotfix, por isso as
-- abas são datas. Leva nova = uma entrada no topo de M.PATCHES, a build em M.BUILD e o inglês na Locale.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

local M = {}
ns.modules.gamepatches = M

M.BUILD = 71619 -- build do 1.60.1 coberta pelo resumo mais novo
M.PATCHES = {
	{ tab = "22/12", name = "Ajuste de Mage", date = "22/12/2026", url = "https://us.forums.blizzard.com/en/wow/t/2457893/1",
		pvp = {
			"Mage Fire: Fireball 13%, Scorch 12%, Pyroblast 11% e Fire Blast 9% mais fortes no dano direto.",
			"Mage Arcane: Arcane Wrath 19%, Arcane Blast 14% e Arcane Missiles 13% mais fortes.",
		},
		new = {
			"O 1.60.2 está no PTR desde 16/12, com o modo Hardcore em teste e sem data de lançamento.",
		},
	},
	{ tab = "15/12", name = "Cura, Warrior e raides", date = "15 a 18/12/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24315281",
		pvp = {
			"Paladin: a cura base de Holy Shock dobrou.",
			"Priest: a cura de Penance dobrou, e Soul Warding tira 60% da mana de Power Word: Shield (era 15%).",
			"Shaman: Riptide volta em 8 segundos (eram 12) e ganha 20% do spell power por tick (eram 10%).",
			"Warrior Arms: Mortal Strike dá 150% do dano da arma (eram 100%).",
			"Warrior Protection: Iron Will tem 3 pontos e reduz fear e stun em até 15%.",
		},
		new = {
			"Chefes e inimigos de Barrow Deeps e Hyjal Summit bem mais fracos.",
			"As plantas rendem o dobro, em média.",
		},
	},
	{ tab = "07/12", name = "Classes e honra de Warsong", date = "04 a 11/12/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24315281",
		pvp = {
			"Warsong Gulch: capturar a bandeira dá 180 de honra (eram 80).",
			"Rogue: Deadly Poison 35%, Instant Poison 20%, Garrote e Rupture 18% e Eviscerate 11% mais fortes.",
			"Hunter: Arcane Shot perde cerca de 30% do dano, e Volley passa a ter 30 segundos de cooldown.",
			"Pets de Hunter e Warlock: 25% a mais de vida e ataque automático 20% mais fraco.",
			"Priest: Shadow Weaving dá 3% por acúmulo (eram 2%), e os ranks baixos de Power Word: Shield absorvem até 30% a mais.",
			"Shaman: Lightning Mastery volta em 2 minutos (eram 3).",
		},
		new = {
			"As raides Barrow Deeps, Hyjal Summit e Onyxia's Lair abriram em 09/12.",
			"Consumíveis de cura e absorção 25% mais fortes.",
		},
	},
	{ tab = "01/12", name = "Mais vida para todos", date = "01/12/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24315281",
		pvp = {
			"Cada ponto de Stamina acima de 20 dá 15 de vida (eram 10).",
			"Bandagens, comidas e poções de cura restauram 25% a mais de vida.",
			"Frigid Power passou a ser Magic e pode ser dissipada.",
		},
		new = {
			"Inimigos do mundo aberto dão 20% a mais de dano.",
		},
	},
	{ tab = "25/11", name = "Alterac Valley", date = "25/11/2026", url = "https://worldofwarcraft.blizzard.com/en-us/news/24315281",
		pvp = {
			"Alterac Valley: matar o General rende bem menos honra e reputação, e os objetivos rendem mais reputação.",
			"Alterac Valley: o General e os Warmasters ficam mais fortes enquanto houver objetivos de pé.",
			"Druid Balance: talentos refeitos, com Dreamstate no lugar de Moonfury.",
		},
	},
	{ tab = "04/11", name = "Lançamento", date = "04/11/2026", url = "https://news.blizzard.com/en-us/article/24315820",
		pvp = {
			"Battle for the Darkspear Islands: campo de batalha novo, de 15 contra 15.",
			"Combinações novas, como Undead Paladin, Dwarf Shaman, Orc Mage e Human Hunter.",
		},
		new = {
			"Nível máximo 60 e a raça Skyborne.",
			"Mount Hyjal, Shen'dralas, Riverglades e Zephras Isle, com mais de mil missões novas.",
			"Nove dungeons novas, do nível 13 ao 60.",
			"Legacy, a progressão da conta, e acampamentos compartilhados.",
		},
	},
}

--- Build do jogo aberto, se for mais nova que o último resumo; nil se o resumo está em dia.
function M.Newer()
	local version, build = GetBuildInfo()
	return (tonumber(build) or 0) > M.BUILD and ("%s (%s)"):format(version, build) or nil
end

--- Texto de um patch, criado na primeira vez em que é aberto.
local function View(page, patch)
	local T = ns.T
	local view = CreateFrame("Frame", nil, page)
	view:SetPoint("TOPLEFT", 0, -62)
	view:SetPoint("BOTTOMRIGHT")
	kit.Text(view, "GameFontHighlight", 0, 0, ("%s, %s"):format(T(patch.name), T(patch.date)))
	ns.modules.about.Address(view, -22, patch.url)
	local Title, Lines, Fit = ns.modules.about.Stack(kit.Scroll(view, 0, -58, 506, 440))
	for _, group in ipairs({ { "PVP E CLASSES", patch.pvp }, { "CONTEÚDO", patch.new }, { "INTERFACE", patch.ui } }) do
		if group[2] then
			Title(T(group[1]))
			Lines(group[2], true)
		end
	end
	view.Fit = Fit
	return view
end

function options.BuildGamePatches(page)
	local T = ns.T
	local tabs, views, chosen = {}, {}, 1
	local width = math.floor(530 / #M.PATCHES)
	for i, patch in ipairs(M.PATCHES) do
		tabs[i] = kit.Button(page, patch.tab, width - 4, function()
			chosen = i
			page.Refresh()
		end)
		tabs[i]:SetPoint("TOPLEFT", (i - 1) * width, 0)
	end
	local note = kit.Text(page, "GameFontDisable", 0, -36, "")
	note:SetWidth(530)

	function page.Refresh()
		local newer = M.Newer()
		note:SetText(newer and T("O jogo já está no %s, mais novo que este resumo: atualize o addon."):format(newer)
			or T("Resumo das notas e hotfixes oficiais, com o link de cada um. Só o que mais pesa."))
		views[chosen] = views[chosen] or View(page, M.PATCHES[chosen])
		for i, tab in ipairs(tabs) do
			kit.Choose(tab, i == chosen)
			if views[i] then views[i]:SetShown(i == chosen) end
		end
		views[chosen].Fit()
	end
end
