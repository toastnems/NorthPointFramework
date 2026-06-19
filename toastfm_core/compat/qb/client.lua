local QBCore = {
    PlayerData = {},
    PlayerLoaded = false,
}

QBCore.Functions = {
    GetPlayerData = function()
        return QBCore.PlayerData
    end,
}

RegisterNetEvent('toastfm:playerLoaded', function(playerData)
    QBCore.PlayerData = playerData
    QBCore.PlayerLoaded = true
    TriggerEvent('QBCore:Client:OnPlayerLoaded')
end)

RegisterNetEvent('toastfm:playerUnloaded', function()
    QBCore.PlayerData = {}
    QBCore.PlayerLoaded = false
    TriggerEvent('QBCore:Client:OnPlayerUnload')
end)

RegisterNetEvent('toastfm:jobUpdated', function(job)
    QBCore.PlayerData.job = job
    TriggerEvent('QBCore:Client:OnJobUpdate', job)
end)

RegisterNetEvent('toastfm:gangUpdated', function(gang)
    QBCore.PlayerData.gang = gang
    TriggerEvent('QBCore:Client:OnGangUpdate', gang)
end)

RegisterNetEvent('toastfm:setPlayerData', function(playerData)
    QBCore.PlayerData = playerData
    TriggerEvent('QBCore:Player:SetPlayerData', playerData)
end)

RegisterNetEvent('toastfm:moneyUpdated', function(moneyType, amount, operation)
    if QBCore.PlayerData.money then
        QBCore.PlayerData.money[moneyType] = amount
    end
    TriggerEvent('QBCore:Client:OnMoneyChange', moneyType, amount, operation)
end)

exports('GetCoreObject', function()
    return QBCore
end)
