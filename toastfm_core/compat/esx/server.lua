local toastfm = exports.toastfm_core.GetCoreObject()
local ESX = {
    Items = toastfm.GetItems(),
    Jobs = toastfm.GetJobs(),
    UsableItems = {},
    ServerCallbacks = {},
}

local xPlayerMetas = {}

local function CreatexPlayer(realPlayer)
    if xPlayerMetas[realPlayer] then
        return xPlayerMetas[realPlayer]
    end

    local proxy = {}
    proxy.identifier = realPlayer:GetIdentifier()
    proxy.source = realPlayer:GetSource()
    proxy.name = realPlayer:GetName()
    proxy.job = realPlayer:GetJob()
    proxy.group = 'user'
    proxy.coords = realPlayer:GetPosition()

    proxy.getMoney = function()
        return realPlayer:GetMoney('cash')
    end

    proxy.addMoney = function(amount, reason)
        return realPlayer:AddMoney('cash', amount, reason or 'esx-compat')
    end

    proxy.removeMoney = function(amount, reason)
        return realPlayer:RemoveMoney('cash', amount, reason or 'esx-compat')
    end

    proxy.setMoney = function(amount)
        return realPlayer:SetMoney('cash', amount, 'esx-compat')
    end

    proxy.getAccounts = function(minimal)
        local accounts = {
            money = { money = realPlayer:GetMoney('cash') },
            bank = { money = realPlayer:GetMoney('bank') },
            black_money = { money = realPlayer:GetMoney('crypto') },
        }
        if minimal then
            return {
                money = accounts.money.money,
                bank = accounts.bank.money,
                black_money = accounts.black_money.money,
            }
        end
        return accounts
    end

    proxy.getAccount = function(name)
        local map = { money = 'cash', bank = 'bank', black_money = 'crypto' }
        local realType = map[name] or name
        return { money = realPlayer:GetMoney(realType) }
    end

    proxy.addAccountMoney = function(name, amount, reason)
        local map = { money = 'cash', bank = 'bank', black_money = 'crypto' }
        local realType = map[name] or name
        return realPlayer:AddMoney(realType, amount, reason or 'esx-compat')
    end

    proxy.removeAccountMoney = function(name, amount, reason)
        local map = { money = 'cash', bank = 'bank', black_money = 'crypto' }
        local realType = map[name] or name
        return realPlayer:RemoveMoney(realType, amount, reason or 'esx-compat')
    end

    proxy.setAccountMoney = function(name, amount, reason)
        local map = { money = 'cash', bank = 'bank', black_money = 'crypto' }
        local realType = map[name] or name
        return realPlayer:SetMoney(realType, amount, reason or 'esx-compat')
    end

    proxy.getJob = function()
        return realPlayer:GetJob()
    end

    proxy.setJob = function(name, grade, onDuty)
        local result = realPlayer:SetJob(name, grade)
        if onDuty ~= nil then
            realPlayer:SetJobDuty(onDuty)
        end
        return result
    end

    proxy.getName = function()
        return realPlayer:GetName()
    end

    proxy.getIdentifier = function()
        return realPlayer:GetCitizenId()
    end

    proxy.getCoords = function(asVector)
        local pos = realPlayer:GetPosition()
        if asVector then
            return vector3(pos.x, pos.y, pos.z)
        end
        return { x = pos.x, y = pos.y, z = pos.z, heading = pos.heading }
    end

    proxy.setCoords = function(coords)
        local x, y, z = coords.x, coords.y, coords.z
        local h = coords.heading or 0
        realPlayer:SetPosition(x, y, z, h)
        TriggerClientEvent('toastfm:teleport', realPlayer:GetSource(), x, y, z, h)
    end

    proxy.kick = function(reason)
        realPlayer:Kick(reason)
    end

    proxy.showNotification = function(msg, type)
        realPlayer:Notify(msg, type or 'primary')
    end

    proxy.showHelpNotification = function(msg)
        realPlayer:TriggerEvent('toastfm:helpNotify', msg)
    end

    proxy.triggerEvent = function(event, ...)
        realPlayer:TriggerEvent(event, ...)
    end

    proxy.getInventory = function(minimal)
        if minimal then
            local out = {}
            for name, data in pairs(realPlayer.PlayerData.items) do
                out[name] = data.amount
            end
            return out
        end
        return realPlayer.PlayerData.items
    end

    proxy.getInventoryItem = function(item)
        return realPlayer.PlayerData.items[item]
    end

    proxy.addInventoryItem = function(item, count)
        local inv = toastfm.GetModule('inventory')
        if inv then
            return inv.AddItem(realPlayer.Source, item, count)
        end
        return false
    end

    proxy.removeInventoryItem = function(item, count)
        local inv = toastfm.GetModule('inventory')
        if inv then
            return inv.RemoveItem(realPlayer.Source, item, count)
        end
        return false
    end

    proxy.setInventoryItem = function(item, count)
        if realPlayer.PlayerData.items[item] then
            realPlayer.PlayerData.items[item].amount = count
        end
    end

    proxy.canCarryItem = function(item, count)
        local weight = 0
        for _, data in pairs(realPlayer.PlayerData.items) do
            weight = weight + (data.weight or 1) * (data.amount or 1)
        end
        local itemWeight = (toastfm.GetItem(item) or {}).weight or 1
        return (weight + itemWeight * count) <= (toastfm.Config.Player.MaxWeight or 24)
    end

    proxy.getWeight = function()
        local weight = 0
        for _, data in pairs(realPlayer.PlayerData.items) do
            weight = weight + (data.weight or 1) * (data.amount or 1)
        end
        return weight
    end

    proxy.getMaxWeight = function()
        return toastfm.Config.Player.MaxWeight or 24
    end

    proxy.setMaxWeight = function(weight)
        -- Not persisted, just a runtime override
    end

    proxy.hasItem = function(item)
        return realPlayer.PlayerData.items[item] ~= nil
    end

    proxy.getLoadout = function()
        return {}
    end

    proxy.getWeapon = function(weapon)
        return nil
    end

    proxy.hasWeapon = function(weapon)
        return false
    end

    proxy.addWeapon = function(weapon, ammo)
        local inv = toastfm.GetModule('inventory')
        if inv then
            return inv.AddWeapon(realPlayer.Source, weapon, ammo)
        end
        return false
    end

    proxy.removeWeapon = function(weapon)
        local inv = toastfm.GetModule('inventory')
        if inv then
            return inv.RemoveWeapon(realPlayer.Source, weapon)
        end
        return false
    end

    proxy.addWeaponAmmo = function(weapon, ammo)
        local inv = toastfm.GetModule('inventory')
        if inv then return inv.AddAmmo(realPlayer.Source, weapon, ammo) end
    end

    proxy.removeWeaponAmmo = function(weapon, ammo)
        local inv = toastfm.GetModule('inventory')
        if inv then return inv.RemoveAmmo(realPlayer.Source, weapon, ammo) end
    end

    proxy.setMeta = function(key, value)
        realPlayer:SetMeta(key, value)
    end

    proxy.getMeta = function(key)
        return realPlayer:GetMeta(key)
    end

    proxy.getGroup = function()
        return 'user'
    end

    proxy.setGroup = function(group)
        -- Permission groups - extend as needed
    end

    proxy.getPlayTime = function()
        return 0
    end

    proxy.executeCommand = function(cmd)
        ExecuteCommand(cmd)
    end

    xPlayerMetas[realPlayer] = proxy
    return proxy
end

ESX.GetPlayerFromId = function(source)
    local real = toastfm.GetPlayer(source)
    if not real then return nil end
    return CreatexPlayer(real)
end

ESX.GetPlayerFromIdentifier = function(idType, value)
    local real = toastfm.GetPlayerByIdentifier(idType, value)
    if not real then return nil end
    return CreatexPlayer(real)
end

ESX.GetPlayers = function()
    return toastfm.GetPlayers()
end

ESX.RegisterServerCallback = function(name, cb)
    ESX.ServerCallbacks[name] = cb
end

ESX.RegisterUsableItem = function(item, cb)
    ESX.UsableItems[item] = cb
    toastfm.RegisterUsableItem(item, function(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            cb(source, xPlayer)
        end
    end)
end

AddEventHandler('esx:playerLoaded', function(playerId, xPlayer) end)
AddEventHandler('esx:playerDropped', function(playerId, reason) end)

exports('getSharedObject', function()
    return ESX
end)
