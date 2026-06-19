toastfm = toastfm or {}
toastfm.PlayerData = {}
toastfm.PlayerLoaded = false

function toastfm.GetCoreObject()
    return toastfm
end

RegisterNetEvent('toastfm:playerLoaded', function(playerData)
    toastfm.PlayerData = playerData
    toastfm.PlayerLoaded = true
end)

RegisterNetEvent('toastfm:playerUnloaded', function()
    toastfm.PlayerData = {}
    toastfm.PlayerLoaded = false
end)

RegisterNetEvent('toastfm:setPlayerData', function(playerData)
    toastfm.PlayerData = playerData
end)

RegisterNetEvent('toastfm:notify', function(msg, type, length)
    type = type or 'primary'
    length = length or 5000
    if lib and lib.showTextUI then
        lib.notify({ description = msg, type = type })
    else
        SetNotificationTextEntry('STRING')
        AddTextComponentSubstringPlayerName(msg)
        DrawNotification(true, false)
    end
end)

RegisterNetEvent('toastfm:spawnVehicle', function(model)
    RequestModel(model)
    local attempts = 0
    while not HasModelLoaded(model) and attempts < 100 do
        Wait(10)
        attempts = attempts + 1
    end
    if HasModelLoaded(model) then
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local heading = GetEntityHeading(ped)
        local vehicle = CreateVehicle(model, coords.x + 3.0, coords.y + 3.0, coords.z, heading, true, false)
        SetPedIntoVehicle(ped, vehicle, -1)
        SetModelAsNoLongerNeeded(model)
    end
end)

RegisterNetEvent('toastfm:deleteVehicle', function()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle and vehicle ~= 0 then
        DeleteVehicle(vehicle)
    elseif IsPedInAnyVehicle(ped, false) then
        vehicle = GetVehiclePedIsIn(ped, true)
        TaskLeaveVehicle(ped, vehicle, 16)
        DeleteVehicle(vehicle)
    end
end)

RegisterNetEvent('toastfm:teleport', function(x, y, z, h)
    SetEntityCoords(PlayerPedId(), x, y, z, false, false, false, false)
    if h then
        SetEntityHeading(PlayerPedId(), h)
    end
end)

RegisterNetEvent('toastfm:helpNotify', function(msg)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, false, true, -1)
end)

RegisterNetEvent('toastfm:inventoryUpdated', function(items)
    toastfm.PlayerData.items = items
end)

-- Admin dashboard
RegisterCommand('admin', function()
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'openAdmin', data = {} })
end, false)

RegisterNUICallback('closeAdmin', function(_, cb)
    SetNuiFocus(false, false)
    cb({})
end)

-- Admin API proxy: NUI -> client -> server
local adminCallbacks = {}
local adminCallbackId = 0

RegisterNUICallback('adminApi', function(body, cb)
    local endpoint = body.endpoint
    local method = body.method or 'GET'
    local data = body.data or {}
    local id = (adminCallbackId = adminCallbackId + 1)
    adminCallbacks[id] = cb
    TriggerServerEvent('toastfm:adminApiRequest', id, endpoint, method, data)
end)

RegisterNetEvent('toastfm:adminApiResponse', function(id, response)
    if adminCallbacks[id] then
        adminCallbacks[id](response)
        adminCallbacks[id] = nil
    end
end)
