toastfm = toastfm or {}
toastfm.Players = {}
toastfm.Modules = {}
toastfm.Plugins = {}
toastfm.ModuleLoadOrder = {}

CreateThread(function()
    print('^2[toastfm_core] Loading framework...')

    while not MySQL do
        Wait(100)
    end

    -- Initialize all registered modules in order
    for _, name in ipairs(toastfm.ModuleLoadOrder) do
        local mod = toastfm.Modules[name]
        if mod.init then
            local ok, err = pcall(mod.init, mod)
            if not ok then
                print(('^1[toastfm_core] Module %s init failed: %s^7'):format(name, err))
            end
        end
    end

    print(('^2[toastfm_core] All %d modules initialized'):format(#toastfm.ModuleLoadOrder))

    if toastfm.Config.Jobs.EnablePayCheck then
        CreateThread(function()
            while true do
                Wait(toastfm.Config.Money.PayCheckInterval * 60000)
                if toastfm.Economy.PayCheck then
                    toastfm.Economy.PayCheck()
                end
            end
        end)
    end

    if toastfm.Config.Player.SaveInterval > 0 then
        CreateThread(function()
            while true do
                Wait(toastfm.Config.Player.SaveInterval * 1000)
                for _, Player in pairs(toastfm.Players) do
                    Player:Save()
                end
            end
        end)
    end

    print(('^2[toastfm_core] Framework v%s loaded successfully.'):format(toastfm.Constants.Version))
end)

exports('GetCoreObject', function()
    return toastfm
end)

exports('GetPlayer', function(source)
    return toastfm.GetPlayer(source)
end)

exports('GetPlayers', function()
    return toastfm.GetPlayers()
end)

function toastfm.RegisterModule(name, module, metadata)
    metadata = metadata or {}
    module.Name = name
    module.Version = metadata.version or '1.0.0'
    module.Description = metadata.description or ''
    module.Dependencies = metadata.dependencies or {}
    module.Order = metadata.order or 100

    -- Check dependencies
    for _, dep in ipairs(module.Dependencies) do
        if not toastfm.Modules[dep] then
            print(('^3[toastfm_core] Module %s depends on %s which is not loaded^7'):format(name, dep))
        end
    end

    toastfm.Modules[name] = module
    table.insert(toastfm.ModuleLoadOrder, name)
    table.sort(toastfm.ModuleLoadOrder, function(a, b)
        return (toastfm.Modules[a].Order or 100) < (toastfm.Modules[b].Order or 100)
    end)

    print(('^2[toastfm_core] Module registered: %s v%s^7'):format(name, module.Version))
end

function toastfm.GetModule(name)
    return toastfm.Modules[name]
end

function toastfm.RegisterPlugin(name, api)
    toastfm.Plugins[name] = api
    print(('^2[toastfm_core] Plugin registered: %s^7'):format(name))
end

function toastfm.GetPlugin(name)
    return toastfm.Plugins[name]
end

function toastfm.ModuleExists(name)
    return toastfm.Modules[name] ~= nil
end
