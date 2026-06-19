toastfm = toastfm or {}

function toastfm.GetCoreObject()
    return toastfm
end

function toastfm.GetModule(name)
    return toastfm.Modules and toastfm.Modules[name]
end

if GetResourceState('ox_lib') == 'started' then
    lib = lib or exports.ox_lib
end
