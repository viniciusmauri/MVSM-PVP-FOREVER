-- Abas do perfil, das barras (cores e recurso) e do anel no cursor. Usam as peças da Options.lua.
local _, ns = ...

local options = ns.modules.options
local kit = options.kit

--- Perfil dos personagens: guardar, copiar e escolher para quem valem as mudanças.
function options.BuildBarSets(page)
	local T, sets, settings = ns.T, ns.modules.barsets, ns.modules.settings
	kit.Module(page, "barsets", T("Copiar perfil"), T("A interface inteira, de um personagem para outro"), T("Salvar perfil agora"), function()
		if sets.Save() then page.Refresh() end
	end)
	kit.Button(page, T("Editar UI"), 90, function()
		MVSMPVPPanel:Hide()
		ns.modules.unlock.Open()
	end):SetPoint("TOPRIGHT", -156, -4)

	kit.Section(page, 0, -46, T("As mudanças que eu fizer aqui valem para"))
	local scope = {}
	for i, entry in ipairs({ { "own", T("Só este personagem") }, { "account", T("A conta inteira") } }) do
		scope[i] = kit.Button(page, entry[2], 170, function()
			sets.Scope(entry[1])
			page.Refresh()
		end)
		scope[i]:SetPoint("TOPLEFT", (i - 1) * 178, -64)
	end
	local back = kit.Button(page, T("Voltar à da conta"), 150, function()
		sets.Scope("back")
		page.Refresh()
	end)
	back:SetPoint("TOPLEFT", 356, -64)

	kit.Section(page, 0, -106, T("O que copiar"))
	kit.Toggle(page, "barSetUi", 0, -122, T("Interface do addon"), T("Todas as opções, cores e posições"))
	kit.Toggle(page, "barSetGame", 270, -122, T("Modo de Edição e jogo"), T("Layout, barras ligadas e ajustes"))
	kit.Toggle(page, "barSetBars", 0, -160, T("Barras de ação"), T("Entre classes, por função"))
	kit.Toggle(page, "barSetKeys", 270, -160, T("Teclas"), T("Passam a valer só neste personagem"))
	kit.Toggle(page, "barSetMacros", 0, -198, T("Macros das barras"), T("Só na mesma classe"))
	kit.Toggle(page, "barSetAuto", 270, -198, T("Salvar sozinho"), T("Alguns segundos depois de cada mudança"))

	kit.Section(page, 0, -248, T("Perfis dos personagens"))
	local empty = kit.Text(page, "GameFontDisable", 0, -276, T("Nenhum perfil ainda. Ele se cria sozinho alguns segundos depois de entrar no personagem."))
	local undo = kit.Button(page, T("Desfazer o último"), 150, function()
		sets.Undo()
		page.Refresh()
	end)
	undo:SetPoint("TOPRIGHT", 0, -242)
	local content, rows = kit.Scroll(page, 0, -274, 506, 200), {}

	local function Row(i)
		local row = CreateFrame("Frame", nil, content)
		row:SetSize(500, 26)
		row:SetPoint("TOPLEFT", 0, -(i - 1) * 30)
		row.text = kit.Text(row, "GameFontHighlight", 0, -6, "")
		row.text:SetWidth(312)
		row.text:SetWordWrap(false)
		row.copy = kit.Button(row, T("Copiar aqui"), 90, function()
			sets.Apply(row.key)
			page.Refresh()
		end)
		row.copy:SetPoint("TOPLEFT", 318, 0)
		kit.Button(row, T("Apagar"), 86, function()
			sets.Delete(row.key)
			page.Refresh()
		end):SetPoint("TOPLEFT", 412, 0)
		rows[i] = row
		return row
	end

	function page.Refresh()
		local list, mine, own = sets.List(), sets.Mine(), settings.IsOwn()
		kit.Choose(scope[1], own)
		kit.Choose(scope[2], not own)
		back:SetShown(own)
		empty:SetShown(#list == 0)
		undo:SetShown(sets.CanUndo())
		for i, entry in ipairs(list) do
			local row, set = rows[i] or Row(i), entry[2]
			local color = C_ClassColor.GetClassColor(set.class)
			row.key = entry[1]
			row.text:SetText(("%s, %s, %s"):format(color and color:WrapTextInColorCode(set.name) or set.name, set.tree or "?", date("%d/%m/%Y", set.time)))
			row.copy:SetShown(entry[1] ~= mine) -- em si mesmo não há o que copiar
			row:Show()
		end
		for i = #list + 1, #rows do rows[i]:Hide() end
		content:SetHeight(math.max(1, #list * 30))
	end
	page.Refresh()
	kit.Note(page, 0, -486, T("No começo todos usam a interface da conta. Copiar a de quem tem uma própria separa este personagem; para levar as mudanças a todos, escolha A conta inteira."))
	kit.Note(page, 0, -522, T("Quem já tem interface própria continua com ela. O Desfazer volta ao que havia antes da última cópia."))
end

--- Cor do botão fora de alcance e sem recurso.
function options.BuildBarColors(page)
	local T, colors = ns.T, ns.modules.barcolor
	kit.Module(page, "barcolor", T("Cor dos botões"), T("Fora de alcance ou sem recurso"))
	kit.Section(page, 0, -50, T("Cores"))
	kit.ColorButton(page, 0, -70, T("Fora de alcance"), "barColorRange", colors.Refresh)
	kit.ColorButton(page, 214, -70, T("Sem recurso"), "barColorPower", colors.Refresh)
	kit.Note(page, 0, -110, T("Vale para as barras 1 a 8. O ícone inteiro muda de cor quando o alvo sai do alcance ou falta mana, energia ou outro recurso."))
	kit.Note(page, 0, -150, T("Fora de alcance vale mais que sem recurso. Sem alvo, ou em magia sem alcance, o ícone fica normal."))
end

--- Barra de recurso do próprio jogo.
function options.BuildResource(page)
	local T, resource = ns.T, ns.modules.resource
	kit.Module(page, "resource", T("Barra de recurso"), T("A do jogo, com o visual do addon"), T("Mudar de lugar"), function()
		MVSMPVPPanel:Hide()
		ns.modules.unlock.Open()
	end)
	if resource.Missing() then
		kit.Text(page, "GameFontDisable", 270, -58, T("O jogo desligou esta barra no seu servidor.")):SetWidth(260)
	else
		kit.Button(page, T("Centralizar embaixo do personagem"), 270, resource.Center):SetPoint("TOPLEFT", 262, -52)
	end
	kit.Switcher(page, T("Mostrar a barra"), 250, resource.IsShown, function() resource.Show(not resource.IsShown()) end):SetPoint("TOPLEFT", 0, -52)
	kit.Section(page, 0, -96, T("Tamanho"))
	kit.Stepper(page, 0, -114, T("Escala (%)"), "resSize", 10, 70, 150)
	kit.Stepper(page, 270, -114, T("Largura (%)"), "resWidth", 10, 50, 150)
	kit.Stepper(page, 0, -146, T("Altura"), "resHeight", 1, 10, 30)
	kit.Section(page, 0, -192, T("O que mostrar"))
	kit.Toggle(page, "resHealth", 0, -210, T("Vida em cima"))
	kit.Toggle(page, "resText", 270, -210, T("Números nas barras"))
	kit.Toggle(page, "resCombat", 0, -250, T("Só em combate"))
	kit.Toggle(page, "resPlayer", 270, -250, T("Manter também no seu retrato"), T("Combo points de Rogue e Druid"))
	kit.Toggle(page, "resClass", 0, -290, T("Vida na cor da classe"), T("A do personagem em que você está"), resource.Refresh)
	kit.Button(page, T("Gravar tamanho e escolhas"), 250, resource.Apply):SetPoint("TOPLEFT", 0, -340)
	kit.Note(page, 0, -378, T("Gravar usa o layout MVSM UI do Modo de Edição, criado a partir do seu, e pede para recarregar. O seu layout fica intacto."))
	kit.Note(page, 0, -418, T("Mana, raiva, energia e os combo points de Rogue e Druid vêm do próprio jogo. A textura é a de Interface > Visual, e as letras são as de Frames > Letras."))
end

--- Anel no cursor.
function options.BuildRing(page)
	local T, ring = ns.T, ns.modules.ring
	kit.Module(page, "ring", T("Anel no cursor"), T("Global cooldown e a sua conjuração"), nil, ring.Test)
	kit.Section(page, 0, -50, T("Ajustes"))
	kit.Text(page, "GameFontHighlight", 0, -74, T("Quando aparece"))
	kit.Choice(page, 142, -68, 220, { { "combat", T("Em combate") }, { "pvp", T("Em combate e em BG") }, { "always", T("Sempre") } }, "ringWhere", ring.Refresh)
	kit.Stepper(page, 0, -106, T("Tamanho"), "ringSize", 8, 32, 128, ring.Refresh)
	kit.Toggle(page, "ringBase", 0, -146, T("Círculo fixo"), T("Para achar o cursor na luta"), ring.Refresh)
	kit.Toggle(page, "ringGcd", 270, -146, T("Global cooldown"), T("Volta de dentro, branca"), ring.Refresh)
	kit.Toggle(page, "ringCast", 0, -186, T("Conjuração"), T("Volta de fora, na cor de destaque"), ring.Refresh)
	kit.Note(page, 0, -236, T("Some enquanto você gira a câmera com o mouse, porque o cursor também some."))
end
