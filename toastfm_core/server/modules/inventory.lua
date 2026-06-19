local Inventory = {
    Items = {},
}

function Inventory.AddItem(source, itemName, amount, slot, info)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end

    local itemDef = toastfm.GetItem(itemName)
    if not itemDef then return false end

    local items = Player.PlayerData.items
    amount = amount or 1
    info = info or {}

    if itemDef.stack then
        for i, v in ipairs(items) do
            if v.name == itemName then
                v.amount = v.amount + amount
                goto added
            end
        end
        local newSlot = slot or (#items + 1)
        items[newSlot] = {
            slot = newSlot, name = itemName, label = itemDef.label,
            amount = amount, weight = itemDef.weight, info = info,
        }
        ::added::
    else
        for i = 1, amount do
            local newSlot = slot or (#items + 1)
            items[newSlot] = {
                slot = newSlot, name = itemName, label = itemDef.label,
                amount = 1, weight = itemDef.weight, info = info,
            }
        end
    end

    Player.PlayerData.items = items
    TriggerClientEvent('toastfm:inventoryUpdated', source, items)
    return true
end

function Inventory.RemoveItem(source, itemName, amount, slot)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end

    local items = Player.PlayerData.items
    amount = amount or 1

    if slot then
        if not items[slot] or items[slot].name ~= itemName then
            return false
        end
        if items[slot].amount < amount then return false end
        items[slot].amount = items[slot].amount - amount
        if items[slot].amount <= 0 then
            items[slot] = nil
        end
    else
        local remaining = amount
        for i = #items, 1, -1 do
            if items[i] and items[i].name == itemName then
                if items[i].amount >= remaining then
                    items[i].amount = items[i].amount - remaining
                    if items[i].amount <= 0 then items[i] = nil end
                    remaining = 0
                    break
                else
                    remaining = remaining - items[i].amount
                    items[i] = nil
                end
            end
        end
        if remaining > 0 then return false end
    end

    Player.PlayerData.items = items
    TriggerClientEvent('toastfm:inventoryUpdated', source, items)
    return true
end

function Inventory.GetItems(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return {} end
    return Player.PlayerData.items
end

function Inventory.GetItem(source, itemName)
    local Player = toastfm.GetPlayer(source)
    if not Player then return nil end
    for _, v in ipairs(Player.PlayerData.items) do
        if v.name == itemName then return v end
    end
end

function Inventory.GetTotalWeight(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return 0 end
    local weight = 0
    for _, v in ipairs(Player.PlayerData.items) do
        weight = weight + (v.weight or 1) * (v.amount or 1)
    end
    return weight
end

function Inventory.HasSpace(source, itemName, amount)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end

    local currentWeight = Inventory.GetTotalWeight(source)
    local itemWeight = (toastfm.GetItem(itemName) or {}).weight or 1
    local maxWeight = toastfm.Config.Inventory.MaxWeight

    if (currentWeight + itemWeight * (amount or 1)) > maxWeight then
        return false
    end

    local items = Player.PlayerData.items
    local itemDef = toastfm.GetItem(itemName)
    if itemDef and itemDef.stack then
        for _, v in ipairs(items) do
            if v.name == itemName then return true end
        end
    end

    local emptySlots = toastfm.Config.Inventory.MaxSlots - #items
    if emptySlots <= 0 then return false end

    return true
end

function Inventory.UseItem(source, slot)
    local Player = toastfm.GetPlayer(source)
    if not Player then return end

    local items = Player.PlayerData.items
    local item = items[slot]
    if not item then return end

    local cb = toastfm.UsableItems[item.name]
    if cb then
        cb(source, item.name)
    end
end

function Inventory.DropItem(source, slot, amount)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end

    local items = Player.PlayerData.items
    local item = items[slot]
    if not item then return false end

    amount = amount or item.amount
    if item.amount < amount then return false end

    item.amount = item.amount - amount
    if item.amount <= 0 then
        items[slot] = nil
    end

    Player.PlayerData.items = items
    TriggerClientEvent('toastfm:inventoryUpdated', source, items)
    return true
end

function Inventory.GiveItem(source, targetSource, slot, amount)
    local Player = toastfm.GetPlayer(source)
    local Target = toastfm.GetPlayer(targetSource)
    if not Player or not Target then return false end

    local items = Player.PlayerData.items
    local item = items[slot]
    if not item then return false end

    amount = amount or item.amount
    if item.amount < amount then return false end

    item.amount = item.amount - amount
    if item.amount <= 0 then items[slot] = nil end

    Player.PlayerData.items = items
    Inventory.AddItem(targetSource, item.name, amount, nil, item.info)

    TriggerClientEvent('toastfm:inventoryUpdated', source, items)
    TriggerClientEvent('toastfm:inventoryUpdated', targetSource, Target.PlayerData.items)
    return true
end

toastfm.RegisterModule('inventory', Inventory, {
    version = '1.0.0',
    description = 'Slot-based inventory with weight tracking',
    dependencies = { 'anticheat' },
    order = 10,
})

toastfm.AntiCheat.WrapEvent('toastfm:useItem', function(src, slot)
    Inventory.UseItem(src, tonumber(slot))
end)

toastfm.AntiCheat.WrapEvent('toastfm:dropItem', function(src, slot, amount)
    Inventory.DropItem(src, tonumber(slot), tonumber(amount) or 1)
end)

toastfm.AntiCheat.WrapEvent('toastfm:giveItem', function(src, targetId, slot, amount)
    Inventory.GiveItem(src, tonumber(targetId), tonumber(slot), tonumber(amount) or 1)
end)
