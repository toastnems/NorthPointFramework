local OxLib = {
    Available = false,
    Target = false,
    Inventory = false,
    Fuel = false,
}

function OxLib.Detect()
    -- Check if ox_lib is available
    OxLib.Available = pcall(function() return lib end)
    if not OxLib.Available then return end

    OxLib.Target = GetResourceState('ox_target') == 'started'
    OxLib.Inventory = GetResourceState('ox_inventory') == 'started'
    OxLib.Fuel = GetResourceState('ox_fuel') == 'started'

    if OxLib.Target then
        print('^2[toastfm_core] ox_target detected - use /target to configure')
    end
    if OxLib.Inventory then
        print('^2[toastfm_core] ox_inventory detected - toastfm inventory disabled')
        if toastfm.Config.Inventory.Enable then
            toastfm.Config.Inventory.Enable = false
            print('^3[toastfm_core] Built-in inventory disabled in favor of ox_inventory^7')
        end
    end
    if OxLib.Fuel then
        print('^2[toastfm_core] ox_fuel detected')
    end
end

function OxLib.ShowNotify(source, message, type)
    if not OxLib.Available then return end
    TriggerClientEvent('ox_lib:notify', source, { description = message, type = type or 'info' })
end

function OxLib.ShowProgress(source, label, duration)
    if not OxLib.Available then return end
    TriggerClientEvent('ox_lib:progressBar', source, { label = label, duration = duration })
end

function OxLib.ShowTextUI(source, text)
    if not OxLib.Available then return end
    TriggerClientEvent('ox_lib:showTextUI', source, text)
end

function OxLib.HideTextUI(source)
    if not OxLib.Available then return end
    TriggerClientEvent('ox_lib:hideTextUI', source)
end

-- Override toastfm notification to use ox_lib if available
local origNotify = toastfm.Player.Notify
function toastfm.Player:Notify(msg, type, length)
    if OxLib.Available then
        OxLib.ShowNotify(self.Source, msg, type)
    else
        origNotify(self, msg, type, length)
    end
end

OxLib.Detect()

toastfm.RegisterModule('oxlib', OxLib, {
    version = '1.0.0',
    description = 'ox_lib, ox_target, ox_inventory, ox_fuel native support',
    order = 2,
})

print('^2[toastfm_core] ox_lib module loaded (available: %s)'):format(tostring(OxLib.Available))
