AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        print('^2[toastfm_core] Client loaded.')
    end
end)

RegisterNetEvent('toastfm:jobUpdated', function(job)
    toastfm.PlayerData.job = job
end)

RegisterNetEvent('toastfm:gangUpdated', function(gang)
    toastfm.PlayerData.gang = gang
end)

RegisterNetEvent('toastfm:moneyUpdated', function(moneyType, amount, operation)
    if toastfm.PlayerData.money then
        toastfm.PlayerData.money[moneyType] = amount
    end
end)
