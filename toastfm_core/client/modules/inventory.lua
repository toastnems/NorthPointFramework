local Inventory = {}

local isOpen = false

function Inventory.Open()
    if isOpen then return end
    isOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'openInventory', items = toastfm.PlayerData.items or {} })
end

function Inventory.Close()
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ type = 'closeInventory' })
end

CreateThread(function()
    while true do
        Wait(0)
        if IsControlJustPressed(0, 289) then -- F2
            if isOpen then
                Inventory.Close()
            else
                Inventory.Open()
            end
        end
        if isOpen and IsControlJustPressed(0, 177) then -- ESC
            Inventory.Close()
        end
    end
end)

RegisterNUICallback('closeInventory', function(_, cb)
    Inventory.Close()
    cb({})
end)

RegisterNUICallback('useItem', function(body, cb)
    TriggerServerEvent('toastfm:useItem', body.slot)
    cb({})
end)

RegisterNUICallback('dropItem', function(body, cb)
    TriggerServerEvent('toastfm:dropItem', body.slot, body.amount or 1)
    cb({})
end)

RegisterNUICallback('giveItem', function(body, cb)
    TriggerServerEvent('toastfm:giveItem', body.targetId, body.slot, body.amount or 1)
    cb({})
end)

RegisterNUICallback('getPlayerList', function(_, cb)
    local players = {}
    for _, id in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(id)
        local coords = GetEntityCoords(PlayerPedId())
        local targetCoords = GetEntityCoords(ped)
        local dist = #(coords - targetCoords)
        if dist < 5.0 then
            table.insert(players, { id = id, name = GetPlayerName(id) })
        end
    end
    cb(players)
end)

RegisterNetEvent('toastfm:inventoryUpdated', function(items)
    toastfm.PlayerData.items = items
    if isOpen then
        SendNUIMessage({ type = 'updateInventory', items = items })
    end
end)

toastfm.RegisterModule('inventory', Inventory)
