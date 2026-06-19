local ESX = {
    PlayerData = {},
    PlayerLoaded = false,
    Player = nil,
}

function ESX.IsPlayerLoaded()
    return ESX.PlayerLoaded
end

function ESX.GetPlayerData()
    return ESX.PlayerData
end

RegisterNetEvent('toastfm:playerLoaded', function(playerData)
    ESX.PlayerData = playerData
    ESX.PlayerLoaded = true
    TriggerEvent('esx:playerLoaded', playerData)
end)

RegisterNetEvent('toastfm:playerUnloaded', function()
    ESX.PlayerData = {}
    ESX.PlayerLoaded = false
end)

RegisterNetEvent('toastfm:setPlayerData', function(playerData)
    ESX.PlayerData = playerData
    TriggerEvent('esx:updatePlayerData', nil, playerData)
end)

RegisterNetEvent('toastfm:jobUpdated', function(job)
    ESX.PlayerData.job = job
    TriggerEvent('esx:setJob', job)
end)

RegisterNetEvent('toastfm:moneyUpdated', function(moneyType, amount, operation)
    if ESX.PlayerData.money then
        ESX.PlayerData.money[moneyType] = amount
    end
end)

RegisterNetEvent('esx:onPlayerDeath', function() end)
RegisterNetEvent('esx:onPlayerSpawn', function() end)

AddEventHandler('esx:playerLoaded', function() end)
AddEventHandler('esx:setJob', function() end)
AddEventHandler('esx:updatePlayerData', function() end)

exports('getSharedObject', function()
    return ESX
end)
