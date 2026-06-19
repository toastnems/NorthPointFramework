local toastfm = exports.toastfm_core.GetCoreObject()
local QBCore = {
    Config = toastfm.Config,
    Shared = {},
    ServerCallbacks = {},
    UsableItems = {},
}

local PlayerMetas = {}

local function CreatePlayerProxy(realPlayer)
    if PlayerMetas[realPlayer] then
        return PlayerMetas[realPlayer]
    end

    local proxy = {
        PlayerData = realPlayer.PlayerData,
        Functions = {},
    }

    function proxy.Functions.AddMoney(moneyType, amount, reason)
        return realPlayer:AddMoney(moneyType, amount, reason or 'qb-compat')
    end

    function proxy.Functions.RemoveMoney(moneyType, amount, reason)
        return realPlayer:RemoveMoney(moneyType, amount, reason or 'qb-compat')
    end

    function proxy.Functions.GetMoney(moneyType)
        return realPlayer:GetMoney(moneyType)
    end

    function proxy.Functions.SetMoney(moneyType, amount, reason)
        return realPlayer:SetMoney(moneyType, amount, reason or 'qb-compat')
    end

    function proxy.Functions.SetJob(job, grade)
        return realPlayer:SetJob(job, grade)
    end

    function proxy.Functions.SetJobDuty(onDuty)
        realPlayer:SetJobDuty(onDuty)
    end

    function proxy.Functions.SetGang(gang, grade)
        return realPlayer:SetGang(gang, grade)
    end

    function proxy.Functions.SetMetaData(key, value)
        realPlayer:SetMeta(key, value)
    end

    function proxy.Functions.GetMetaData(key)
        return realPlayer:GetMeta(key)
    end

    function proxy.Functions.Save()
        realPlayer:Save()
    end

    function proxy.Functions.Logout()
        toastfm.RemovePlayer(realPlayer.Source)
    end

    function proxy.Functions.AddItem(item, amount, slot, info)
        -- Delegate to inventory resource if registered
        local inv = toastfm.GetModule('inventory')
        if inv then
            return inv.AddItem(realPlayer.Source, item, amount, slot, info)
        end
        return false
    end

    function proxy.Functions.RemoveItem(item, amount, slot)
        local inv = toastfm.GetModule('inventory')
        if inv then
            return inv.RemoveItem(realPlayer.Source, item, amount, slot)
        end
        return false
    end

    function proxy.Functions.GetItemByName(item)
        return realPlayer.PlayerData.items[item]
    end

    function proxy.Functions.GetItemBySlot(slot)
        for name, data in pairs(realPlayer.PlayerData.items) do
            if data.slot == slot then
                return data
            end
        end
    end

    function proxy.Functions.ClearInventory()
        realPlayer.PlayerData.items = {}
    end

    PlayerMetas[realPlayer] = proxy
    return proxy
end

QBCore.Functions = {
    GetPlayer = function(source)
        local real = toastfm.GetPlayer(source)
        if not real then return nil end
        return CreatePlayerProxy(real)
    end,

    GetPlayerByCitizenId = function(citizenid)
        local real = toastfm.GetPlayerByCitizenId(citizenid)
        if not real then return nil end
        return CreatePlayerProxy(real)
    end,

    GetPlayers = function()
        return toastfm.GetPlayers()
    end,

    CreateCallback = function(name, cb)
        QBCore.ServerCallbacks[name] = cb
    end,

    GetCallback = function(name, ...)
        local cb = QBCore.ServerCallbacks[name]
        if cb then
            cb(...)
        end
    end,

    GetCoords = function(entity)
        if entity == 0 or not entity then return vector4(0, 0, 0, 0) end
        local x, y, z = table.unpack(GetEntityCoords(entity))
        local h = GetEntityHeading(entity)
        return vector4(x, y, z, h)
    end,

    GetIdentifier = function(source, idType)
        local Player = toastfm.GetPlayer(source)
        if not Player then return nil end
        return Player:GetIdentifier(idType or 'license')
    end,
}

QBCore.Commands = {
    Add = function(name, help, arguments, argsrequired, cb, permission)
        RegisterCommand(name, cb, permission == 0 or not permission)
    end,
}

RegisterServerEvent('QBCore:Server:OnPlayerLoaded')
AddEventHandler('toastfm:playerLoaded', function(playerData)
    local src = source
    TriggerEvent('QBCore:Server:OnPlayerLoaded', src)
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function() end)

exports('GetCoreObject', function()
    return QBCore
end)
