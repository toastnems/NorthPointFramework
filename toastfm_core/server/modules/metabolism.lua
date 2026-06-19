local Metabolism = {}

local function UpdateMeta(source, key, delta)
    local Player = toastfm.GetPlayer(source)
    if not Player then return end
    local current = Player:GetMeta(key) or 100
    local new = math.max(0, math.min(100, current + delta))
    Player:SetMeta(key, new)
end

function Metabolism.StartDecay()
    CreateThread(function()
        while true do
            Wait(toastfm.Config.Player.HungerRate * 60000)
            for src, Player in pairs(toastfm.Players) do
                UpdateMeta(src, 'hunger', -5)
                UpdateMeta(src, 'thirst', -5)
            end
        end
    end)
end

function Metabolism.AddHunger(source, amount)
    UpdateMeta(source, 'hunger', amount)
end

function Metabolism.AddThirst(source, amount)
    UpdateMeta(source, 'thirst', amount)
end

function Metabolism.GetHunger(source)
    local Player = toastfm.GetPlayer(source)
    return Player and Player:GetMeta('hunger') or 100
end

function Metabolism.GetThirst(source)
    local Player = toastfm.GetPlayer(source)
    return Player and Player:GetMeta('thirst') or 100
end

-- Consumable item handlers
toastfm.UsableItems = toastfm.UsableItems or {}

toastfm.UsableItems['water'] = function(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return end
    Metabolism.AddThirst(source, 25)
    Player:Notify('Drank water (+25 thirst)', 'success')
end

toastfm.UsableItems['bread'] = function(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return end
    Metabolism.AddHunger(source, 25)
    Player:Notify('Ate bread (+25 hunger)', 'success')
end

toastfm.RegisterModule('metabolism', Metabolism, {
    version = '1.0.0',
    description = 'Hunger and thirst decay system with consumable items',
    order = 5,
})

Metabolism.StartDecay()

print('^2[toastfm_core] Metabolism module loaded')
