-- Ouro alvo: ao abrir o banco, o que passa do valor escolhido vai para o Banco da Brigada e o que falta sai dele.
-- Uma vez por abertura, para não desfazer o que você mover à mão. Sem valor escolhido, não faz nada.
local _, ns = ...

local M = {}
ns.modules.goldbank = M

local GOLD = 10000 -- cobre por moeda de ouro
M.MAX = 9999999
M.MODES = { { "both", "Guardar e sacar" }, { "deposit", "Só guardar" }, { "withdraw", "Só sacar" } }

--- Valor em ouro do personagem logado: o dele ou o de todos; nil = não mexer.
function M.Target()
	return ns.db.goldTargets[ns.Me()] or ns.db.goldTargetAll or nil
end

--- Lê um valor digitado ("50.000"); vazio devolve false, texto inválido devolve nil.
function M.Read(text)
	text = strtrim(text or "")
	if text == "" then return false end
	local digits = text:gsub("[%s%.,]", "")
	local value = digits:match("^%d+$") and tonumber(digits)
	return value and value <= M.MAX and value or nil
end

--- Grava o valor do personagem logado.
function M.SetMine(value) ns.db.goldTargets[ns.Me()] = value or nil end

--- Move o ouro até o valor escolhido. Devolve quanto moveu, em cobre (negativo = sacou).
function M.Balance()
	local target, mode = M.Target(), ns.db.goldbankMode
	local account = Enum.BankType.Account
	if not target or not C_Bank.CanUseBank(account) or C_Bank.FetchBankLockedReason(account) ~= nil then return 0 end
	local extra = GetMoney() - target * GOLD
	if extra >= GOLD and mode ~= "withdraw" and C_Bank.CanDepositMoney(account) then
		C_Bank.DepositMoney(account, extra)
		ns.Print(ns.T("%s guardados no Banco da Brigada."):format(GetMoneyString(extra, true)))
		return extra
	elseif extra <= -GOLD and mode ~= "deposit" and C_Bank.CanWithdrawMoney(account) then
		local amount = math.min(-extra, C_Bank.FetchDepositedMoney(account))
		if amount <= 0 then
			ns.Print(ns.T("o Banco da Brigada está sem ouro para completar o seu valor."))
			return 0
		end
		C_Bank.WithdrawMoney(account, amount)
		ns.Print(ns.T("%s sacados do Banco da Brigada."):format(GetMoneyString(amount, true)))
		return -amount
	end
	return 0
end

function M.Init()
	if not ns.Enabled("goldbank") then return end
	local open = false
	local events = CreateFrame("Frame")
	events:RegisterEvent("BANKFRAME_OPENED")
	events:RegisterEvent("BANKFRAME_CLOSED")
	events:SetScript("OnEvent", function(_, event)
		local was = open
		open = event == "BANKFRAME_OPENED"
		if not open or was or IsShiftKeyDown() then return end
		-- o acesso ao Banco da Brigada pode ser informado um instante depois da janela
		C_Timer.After(0.3, function() if open then M.Balance() end end)
	end)
end
