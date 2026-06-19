toastfm.Items = {}
toastfm.UsableItems = {}

function toastfm.RegisterItem(name, data)
    toastfm.Items[name] = {
        name = name,
        label = data.label or name,
        weight = data.weight or 1,
        stack = data.stack == nil and true or data.stack,
        close = data.close == nil and true or data.close,
        description = data.description or '',
        client = data.client,
        server = data.server,
    }
end

function toastfm.GetItem(name)
    return toastfm.Items[name]
end

function toastfm.GetItems()
    return toastfm.Items
end

function toastfm.RegisterUsableItem(item, cb)
    toastfm.UsableItems[item] = cb
end

function toastfm.UseItem(source, item)
    local Player = toastfm.GetPlayer(source)
    if not Player then return end

    local cb = toastfm.UsableItems[item]
    if cb then
        cb(source, item)
    end
end

CreateThread(function()
    local items = toastfm.Database.Query('SELECT * FROM toastfm_items')
    if items then
        for _, item in ipairs(items) do
            toastfm.RegisterItem(item.name, {
                label = item.label,
                weight = item.weight,
                stack = item.stack == 1,
                description = item.description,
            })
        end
    end
end)

RegisterNetEvent('toastfm:useItem', function(item)
    local src = source
    toastfm.UseItem(src, item)
end)
