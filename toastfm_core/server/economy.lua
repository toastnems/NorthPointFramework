toastfm.Economy = {}

function toastfm.Economy.AddMoney(source, moneyType, amount, reason)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    return Player:AddMoney(moneyType, amount, reason)
end

function toastfm.Economy.RemoveMoney(source, moneyType, amount, reason)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    return Player:RemoveMoney(moneyType, amount, reason)
end

function toastfm.Economy.GetMoney(source, moneyType)
    local Player = toastfm.GetPlayer(source)
    if not Player then return 0 end
    return Player:GetMoney(moneyType)
end

function toastfm.Economy.SetMoney(source, moneyType, amount, reason)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    return Player:SetMoney(moneyType, amount, reason)
end

function toastfm.Economy.PayCheck()
    if not toastfm.Config.Jobs.EnablePayCheck then return end

    for _, Player in pairs(toastfm.Players) do
        if Player.PlayerData.job.onduty or toastfm.Config.Jobs.OffDutyPay then
            local payment = Player.PlayerData.job.payment
            if payment and payment > 0 then
                Player:AddMoney('bank', payment, 'paycheck')
                Player:Notify(('Paycheck received: $%s'):format(payment), 'success')
            end
        end
    end
end
