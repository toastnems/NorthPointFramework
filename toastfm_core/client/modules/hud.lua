local HUD = {
    UpdateInterval = 1000,
    Enabled = true,
}

function HUD.Start()
    -- Load the HUD NUI
    SendNUIMessage({ type = 'openHud', data = {} })

    CreateThread(function()
        while HUD.Enabled do
            Wait(HUD.UpdateInterval)
            if toastfm.PlayerLoaded then
                local ped = PlayerPedId()
                local health = GetEntityHealth(ped)
                local armor = GetPedArmour(ped)
                local cash = toastfm.PlayerData.money and toastfm.PlayerData.money.cash or 0
                local bank = toastfm.PlayerData.money and toastfm.PlayerData.money.bank or 0
                local meta = toastfm.PlayerData.metadata or {}
                local job = toastfm.PlayerData.job or {}

                SendNUIMessage({
                    type = 'updateHud',
                    cash = cash,
                    bank = bank,
                    health = health,
                    armor = armor,
                    hunger = meta.hunger or 100,
                    thirst = meta.thirst or 100,
                    job = job.label,
                    onduty = job.onduty,
                })
            end
        end
    end)
end

function HUD.Stop()
    HUD.Enabled = false
end

RegisterCommand('hud', function()
    HUD.Enabled = not HUD.Enabled
    if HUD.Enabled then
        HUD.Start()
    else
        SendNUIMessage({ type = 'closeHud' })
    end
end, false)

HUD.Start()

print('[toastfm_core] HUD module loaded')
