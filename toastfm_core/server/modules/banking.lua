local Banking = {}

local function GetPlayer(id)
    return toastfm.GetPlayer(id)
end

local function GetIdentifier(player)
    return player:GetCitizenId()
end

local function GetName(player)
    return player:GetName()
end

local function GetCash(player)
    return player:GetMoney('cash')
end

local function GetBank(player)
    return player:GetMoney('bank')
end

local function AddCash(player, amount)
    player:AddMoney('cash', amount, 'banking')
end

local function RemoveCash(player, amount)
    player:RemoveMoney('cash', amount, 'banking')
end

local function AddBank(player, amount)
    player:AddMoney('bank', amount, 'banking')
end

local function RemoveBank(player, amount)
    player:RemoveMoney('bank', amount, 'banking')
end

local function LogTransaction(citizenid, type, amount, description)
    if not toastfm.Config.Banking.EnableHistory then return end
    toastfm.Database.Insert(
        'INSERT INTO toastfm_banking_transactions (citizenid, type, amount, description) VALUES (?, ?, ?, ?)',
        { citizenid, type, amount, description }
    )
end

local function SendNote(source, msg, type)
    local Player = GetPlayer(source)
    if Player then
        Player:Notify(msg, type or 'primary')
    end
end

function Banking.Deposit(source, amount)
    local player = GetPlayer(source)
    if not player then return false, 'Player not found' end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false, 'Invalid amount' end
    if amount > toastfm.Config.Banking.MaxTransaction then
        return false, ('Limit is $%s'):format(toastfm.Config.Banking.MaxTransaction)
    end
    if GetCash(player) < amount then return false, 'Not enough cash' end

    RemoveCash(player, amount)
    AddBank(player, amount)
    LogTransaction(GetIdentifier(player), 'deposit', amount, 'Cash deposit')
    SendNote(source, ('Deposited $%s'):format(amount), 'success')
    if toastfm.Config.Discord.LogBanking and toastfm.Modules.discord then
        toastfm.Modules.discord.LogEvent('banking', source, {
            Type = 'Deposit',
            Amount = ('$%s'):format(amount),
            Balance = ('$%s'):format(GetBank(player)),
        })
    end
    return true
end

function Banking.Withdraw(source, amount)
    local player = GetPlayer(source)
    if not player then return false, 'Player not found' end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false, 'Invalid amount' end
    if amount > toastfm.Config.Banking.MaxTransaction then
        return false, ('Limit is $%s'):format(toastfm.Config.Banking.MaxTransaction)
    end
    if GetBank(player) < amount then return false, 'Insufficient funds' end

    RemoveBank(player, amount)
    AddCash(player, amount)
    LogTransaction(GetIdentifier(player), 'withdrawal', amount, 'Cash withdrawal')
    SendNote(source, ('Withdrew $%s'):format(amount), 'success')
    if toastfm.Config.Discord.LogBanking and toastfm.Modules.discord then
        toastfm.Modules.discord.LogEvent('banking', source, {
            Type = 'Withdrawal',
            Amount = ('$%s'):format(amount),
            Balance = ('$%s'):format(GetBank(player)),
        })
    end
    return true
end

function Banking.Transfer(source, targetSource, amount)
    local player = GetPlayer(source)
    local target = GetPlayer(targetSource)
    if not player then return false, 'Player not found' end
    if not target then return false, 'Target not found' end
    if source == targetSource then return false, 'Cannot transfer to yourself' end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false, 'Invalid amount' end
    if amount > toastfm.Config.Banking.MaxTransaction then
        return false, ('Limit is $%s'):format(toastfm.Config.Banking.MaxTransaction)
    end

    local fee = math.floor(amount * (toastfm.Config.Banking.TransferFee / 100))
    local total = amount + fee
    if GetBank(player) < total then return false, 'Insufficient funds (including fee)' end

    RemoveBank(player, total)
    AddBank(target, amount)
    LogTransaction(GetIdentifier(player), 'transfer_out', amount, ('Transfer to %s'):format(GetName(target)))
    LogTransaction(GetIdentifier(target), 'transfer_in', amount, ('Transfer from %s'):format(GetName(player)))
    if fee > 0 then
        LogTransaction(GetIdentifier(player), 'fee', fee, ('Transfer fee (%s%%)'):format(toastfm.Config.Banking.TransferFee))
    end

    SendNote(source, ('Transferred $%s to %s'):format(amount, GetName(target)), 'success')
    SendNote(targetSource, ('Received $%s from %s'):format(amount, GetName(player)), 'success')
    if toastfm.Config.Discord.LogBanking and toastfm.Modules.discord then
        toastfm.Modules.discord.LogEvent('banking', source, {
            Type = 'Transfer Out',
            Amount = ('$%s'):format(amount),
            Fee = ('$%s'):format(fee),
            Target = GetName(target),
        })
    end
    return true
end

function Banking.OpenSavings(source)
    local player = GetPlayer(source)
    if not player then return end

    local id = GetIdentifier(player)
    local existing = toastfm.Database.Scalar('SELECT status FROM toastfm_banking_savings WHERE citizenid = ?', { id })
    if existing == 'active' then
        SendNote(source, 'Savings account already active', 'error')
        return
    end
    if existing == 'inactive' then
        toastfm.Database.Update('UPDATE toastfm_banking_savings SET status = "active" WHERE citizenid = ?', { id })
        SendNote(source, 'Savings account reactivated!', 'success')
    else
        toastfm.Database.Insert('INSERT INTO toastfm_banking_savings (citizenid, balance, status) VALUES (?, 0, "active")', { id })
        SendNote(source, 'Savings account opened!', 'success')
    end
    LogTransaction(id, 'savings_opened', 0, 'Savings account opened')
end

function Banking.TransferSavings(source, fromAccount, toAccount, amount)
    local player = GetPlayer(source)
    if not player then return end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then
        SendNote(source, 'Invalid amount', 'error')
        return
    end

    local id = GetIdentifier(player)
    local savingsRow = toastfm.Database.Query('SELECT balance FROM toastfm_banking_savings WHERE citizenid = ? AND status = "active"', { id })
    local savingsBal = (savingsRow and savingsRow[1]) and savingsRow[1].balance or 0

    if fromAccount == 'checking' then
        if GetBank(player) < amount then
            SendNote(source, 'Insufficient funds in checking', 'error')
            return
        end
        if not savingsRow or #savingsRow == 0 then
            SendNote(source, 'No savings account', 'error')
            return
        end
        RemoveBank(player, amount)
        toastfm.Database.Update('UPDATE toastfm_banking_savings SET balance = balance + ? WHERE citizenid = ?', { amount, id })
        LogTransaction(id, 'account_transfer', amount, 'Checking to savings')
        SendNote(source, ('Transferred $%s to savings'):format(amount), 'success')
    elseif fromAccount == 'savings' then
        if savingsBal < amount then
            SendNote(source, 'Insufficient funds in savings', 'error')
            return
        end
        toastfm.Database.Update('UPDATE toastfm_banking_savings SET balance = balance - ? WHERE citizenid = ?', { amount, id })
        AddBank(player, amount)
        LogTransaction(id, 'account_transfer', amount, 'Savings to checking')
        SendNote(source, ('Transferred $%s to checking'):format(amount), 'success')
    end
end

function Banking.CloseSavings(source)
    local player = GetPlayer(source)
    if not player then return end

    local id = GetIdentifier(player)
    local row = toastfm.Database.Query('SELECT balance, status FROM toastfm_banking_savings WHERE citizenid = ?', { id })
    if not row or #row == 0 or row[1].status ~= 'active' then
        SendNote(source, 'No active savings account', 'error')
        return
    end

    local bal = row[1].balance
    if bal > 0 then
        AddBank(player, bal)
        LogTransaction(id, 'account_transfer', bal, 'Savings closure transfer')
    end
    toastfm.Database.Update('UPDATE toastfm_banking_savings SET status = "inactive", balance = 0 WHERE citizenid = ?', { id })
    LogTransaction(id, 'savings_closed', 0, 'Savings account closed')
    SendNote(source, ('Savings closed. $%s transferred to checking'):format(bal), 'success')
end

function Banking.SetupPin(source, pin)
    local player = GetPlayer(source)
    if not player then return end
    pin = tostring(pin)
    if #pin ~= 4 or not pin:match('^%d%d%d%d$') then
        SendNote(source, 'PIN must be 4 digits', 'error')
        return
    end
    local id = GetIdentifier(player)
    local existing = toastfm.Database.Scalar('SELECT pin FROM toastfm_banking_pins WHERE citizenid = ?', { id })
    if existing then
        toastfm.Database.Update('UPDATE toastfm_banking_pins SET pin = ? WHERE citizenid = ?', { pin, id })
    else
        toastfm.Database.Insert('INSERT INTO toastfm_banking_pins (citizenid, pin) VALUES (?, ?)', { id, pin })
    end
    SendNote(source, 'PIN saved successfully', 'success')
    TriggerClientEvent('toastfm:pinSetupSuccess', source, pin)
end

function Banking.VerifyPin(source, pin)
    local player = GetPlayer(source)
    if not player then return false end
    pin = tostring(pin)
    local id = GetIdentifier(player)
    local stored = toastfm.Database.Scalar('SELECT pin FROM toastfm_banking_pins WHERE citizenid = ?', { id })
    return stored == pin
end

function Banking.GetPlayerData(source)
    local player = GetPlayer(source)
    if not player then return nil end
    local id = GetIdentifier(player)
    local savingsRow = toastfm.Database.Query('SELECT balance, status FROM toastfm_banking_savings WHERE citizenid = ?', { id })
    local savingsBal = (savingsRow and savingsRow[1]) and savingsRow[1].balance or 0
    local savingsStatus = (savingsRow and savingsRow[1]) and savingsRow[1].status or nil
    local pin = toastfm.Database.Scalar('SELECT pin FROM toastfm_banking_pins WHERE citizenid = ?', { id })
    local lastFour = id:len() >= 4 and id:sub(-4) or '0000'

    return {
        name = player:GetName(),
        cash = player:GetMoney('cash'),
        balance = player:GetMoney('bank'),
        accountNumber = '****-****-' .. lastFour,
        savingsBalance = savingsBal,
        hasSavings = savingsStatus == 'active',
        hasPin = pin ~= nil,
    }
end

function Banking.GetTransactions(source, limit)
    local player = GetPlayer(source)
    if not player then return {} end
    limit = limit or 50
    return toastfm.Database.Query(
        'SELECT * FROM toastfm_banking_transactions WHERE citizenid = ? ORDER BY date DESC LIMIT ?',
        { GetIdentifier(player), limit }
    ) or {}
end

function Banking.GetBalanceHistory(source)
    local player = GetPlayer(source)
    if not player then return {} end
    local id = GetIdentifier(player)
    local rows = toastfm.Database.Query(
        "SELECT date, amount, type FROM toastfm_banking_transactions WHERE citizenid = ? AND date >= DATE_SUB(NOW(), INTERVAL 7 DAY) ORDER BY date ASC",
        { id }
    ) or {}

    local current = GetBank(player)
    local running = current
    for i = #rows, 1, -1 do
        local r = rows[i]
        if r.type == 'deposit' or r.type == 'transfer_in' or r.type == 'savings_withdrawal' then
            running = running - r.amount
        elseif r.type == 'withdrawal' or r.type == 'transfer_out' or r.type == 'fee' or r.type == 'savings_deposit' then
            running = running + r.amount
        end
    end

    local history = {}
    for i = 6, 0, -1 do
        local date = os.date('%Y-%m-%d', os.time() - i * 86400)
        table.insert(history, { date = date, balance = running })
    end

    for _, r in ipairs(rows) do
        local d = r.date:sub(1, 10)
        if r.type == 'deposit' or r.type == 'transfer_in' or r.type == 'savings_withdrawal' then
            running = running + r.amount
        else
            running = running - r.amount
        end
        for _, h in ipairs(history) do
            if h.date == d then h.balance = running end
        end
    end
    if #history > 0 then
        history[#history].balance = current
    end
    return history
end

function Banking.ClearHistory(source)
    local player = GetPlayer(source)
    if not player then return end
    toastfm.Database.Query('DELETE FROM toastfm_banking_transactions WHERE citizenid = ?', { GetIdentifier(player) })
    SendNote(source, 'Transaction history cleared', 'success')
end

toastfm.RegisterModule('banking', Banking, {
    version = '1.0.0',
    description = 'Full banking: deposits, withdrawals, transfers, savings accounts, ATM PIN',
    dependencies = { 'anticheat' },
    order = 20,
})

-- NUI callbacks
RegisterNUICallback('getPlayerData', function(_, cb)
    local data = Banking.GetPlayerData(source)
    cb(data)
end)

RegisterNUICallback('getTransactions', function(_, cb)
    cb(Banking.GetTransactions(source))
end)

RegisterNUICallback('getBalanceHistory', function(_, cb)
    cb(Banking.GetBalanceHistory(source))
end)

RegisterNUICallback('deposit', function(body, cb)
    local ok, err = Banking.Deposit(source, body.amount)
    cb({ success = ok, error = err })
end)

RegisterNUICallback('withdraw', function(body, cb)
    local ok, err = Banking.Withdraw(source, body.amount)
    cb({ success = ok, error = err })
end)

RegisterNUICallback('transfer', function(body, cb)
    local ok, err = Banking.Transfer(source, tonumber(body.targetId), body.amount)
    cb({ success = ok, error = err })
end)

RegisterNUICallback('transferBetweenAccounts', function(body, cb)
    Banking.TransferSavings(source, body.fromAccount, body.toAccount, body.amount)
    cb({ success = true })
end)

RegisterNUICallback('openSavingsAccount', function(_, cb)
    Banking.OpenSavings(source)
    cb(Banking.GetPlayerData(source))
end)

RegisterNUICallback('closeSavingsAccount', function(_, cb)
    Banking.CloseSavings(source)
    cb(Banking.GetPlayerData(source))
end)

RegisterNUICallback('setupPin', function(body, cb)
    Banking.SetupPin(source, body.pin)
    cb({ success = true })
end)

RegisterNUICallback('verifyPin', function(body, cb)
    local ok = Banking.VerifyPin(source, body.pin)
    cb({ success = ok })
end)

RegisterNUICallback('clearAllTransactions', function(_, cb)
    Banking.ClearHistory(source)
    cb({ success = true })
end)

RegisterNUICallback('closeBank', function(_, cb)
    SetNuiFocus(false, false)
    cb({})
end)

-- Events
toastfm.AntiCheat.WrapEvent('toastfm:openBank', function(src, isATM)
    local data = Banking.GetPlayerData(src)
    local txs = Banking.GetTransactions(src, 50)
    local history = Banking.GetBalanceHistory(src)
    TriggerClientEvent('toastfm:openBankUI', src, data, txs, history, isATM == true)
end)

-- Exports for other resources
exports('AddBankMoney', function(source, amount, reason)
    local p = GetPlayer(source)
    if not p then return false end
    AddBank(p, amount)
    LogTransaction(GetIdentifier(p), 'deposit', amount, reason or 'External deposit')
    return true
end)

exports('RemoveBankMoney', function(source, amount, reason)
    local p = GetPlayer(source)
    if not p then return false end
    if GetBank(p) < amount then return false end
    RemoveBank(p, amount)
    LogTransaction(GetIdentifier(p), 'withdrawal', amount, reason or 'External withdrawal')
    return true
end)

exports('GetBankBalance', function(source)
    local p = GetPlayer(source)
    if not p then return 0 end
    return GetBank(p)
end)

-- Expose bank callbacks for compat modules
function toastfm.RegisterBankCallback(name, cb)
    if not toastfm.BankCallbacks then toastfm.BankCallbacks = {} end
    toastfm.BankCallbacks[name] = cb
end
