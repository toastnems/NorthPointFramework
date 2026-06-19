local Banking = {}

local ATMs = toastfm.Config.Banking.ATMs
local atmBlips = {}
local atmTargets = {}

function Banking.OpenBank(isATM)
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'openBank', isATM = isATM })
end

CreateThread(function()
    if not toastfm.Config.Banking.Enable then return end

    for _, atm in ipairs(ATMs) do
        local blip = AddBlipForCoord(atm.coords.x, atm.coords.y, atm.coords.z)
        SetBlipSprite(blip, 277)
        SetBlipScale(blip, 0.6)
        SetBlipColour(blip, 69)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('ATM')
        EndTextCommandSetBlipName(blip)
        table.insert(atmBlips, blip)
    end
end)

CreateThread(function()
    if not toastfm.Config.Banking.Enable then return end

    while not toastfm.PlayerLoaded do
        Wait(100)
    end

    while true do
        Wait(0)
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local nearATM = false

        for _, atm in ipairs(ATMs) do
            local dist = #(coords - vector3(atm.coords.x, atm.coords.y, atm.coords.z))
            if dist < 2.0 then
                nearATM = true
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to use ATM  |  Balance: ~g~$%s'):format(toastfm.PlayerData.money and toastfm.PlayerData.money.bank or 0))
                EndTextCommandDisplayHelp(0, false, true, -1)

                if IsControlJustPressed(0, 38) then
                    Banking.OpenBank(true)
                end
                break
            end
        end

        if not nearATM then
            Wait(500)
        end
    end
end)

RegisterNUICallback('closeBank', function(_, cb)
    SetNuiFocus(false, false)
    cb({})
end)

toastfm.RegisterModule('banking', Banking)

RegisterNetEvent('toastfm:openBankUI', function(playerData, transactions, balanceHistory, isATM)
    SendNUIMessage({
        type = 'openBank',
        playerData = playerData,
        transactions = transactions,
        balanceHistory = balanceHistory,
        isATM = isATM,
        bankName = toastfm.Config.Banking.BankName or 'ToastFM Bank',
    })
end)

RegisterNetEvent('toastfm:pinSetupSuccess', function(pin)
    SendNUIMessage({ type = 'pinSetupSuccess', pin = pin })
end)

RegisterCommand('bank', function()
    Banking.OpenBank(false)
end, false)
