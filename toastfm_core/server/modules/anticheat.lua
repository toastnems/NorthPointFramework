local AntiCheat = {
    RateLimits = {},
    BannedEvents = {},
    LoggedWarnings = {},
}

local RATE_LIMIT_WINDOW = 5000
local RATE_LIMIT_MAX = 30
local EVENT_COOLDOWN = {
    ['toastfm:useItem'] = 500,
    ['toastfm:dropItem'] = 500,
    ['toastfm:giveItem'] = 1000,
    ['toastfm:openBank'] = 1000,
}

function AntiCheat.CheckRateLimit(source, eventName)
    local now = GetGameTimer()
    if not AntiCheat.RateLimits[source] then
        AntiCheat.RateLimits[source] = {}
    end

    local limits = AntiCheat.RateLimits[source]

    -- Per-event cooldown
    local cooldown = EVENT_COOLDOWN[eventName]
    if cooldown and limits[eventName] then
        if now - limits[eventName] < cooldown then
            AntiCheat.Warn(source, ('Rate limit: %s (%.0fms)'):format(eventName, now - limits[eventName]))
            return false
        end
    end
    limits[eventName] = now

    -- Total event bucket
    if not limits._window then
        limits._window = now
        limits._count = 0
    end
    if now - limits._window > RATE_LIMIT_WINDOW then
        limits._window = now
        limits._count = 0
    end
    limits._count = limits._count + 1
    if limits._count > RATE_LIMIT_MAX then
        AntiCheat.Warn(source, ('Event spam: %d events in %dms'):format(limits._count, now - limits._window))
        return false
    end

    return true
end

function AntiCheat.ValidatePlayer(source)
    if not source or source == 0 then return false end
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    return true
end

function AntiCheat.ValidateItem(source, slot, itemName)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local items = Player.PlayerData.items
    local item = items[slot]
    if not item then return false end
    if itemName and item.name ~= itemName then return false end
    if item.amount <= 0 then return false end
    return true
end

function AntiCheat.Warn(source, reason)
    local Player = toastfm.GetPlayer(source)
    local name = Player and Player:GetName() or ('Player[%s]'):format(source)
    local key = ('%s:%s'):format(source, reason)

    if AntiCheat.LoggedWarnings[key] then
        if GetGameTimer() - AntiCheat.LoggedWarnings[key] < 60000 then
            return
        end
    end
    AntiCheat.LoggedWarnings[key] = GetGameTimer()

    print(('^3[ANTICHEAT] %s: %s^7'):format(name, reason))
    if toastfm.Modules.discord then
        toastfm.Modules.discord.LogEvent('admin', source, {
            Action = 'AntiCheat Warning',
            Reason = reason,
        })
    end
end

function AntiCheat.Screen(source, reason)
    AntiCheat.Warn(source, reason)
    local Player = toastfm.GetPlayer(source)
    if Player then
        Player:Kick(('Suspicious activity detected: %s'):format(reason))
    else
        DropPlayer(source, ('Suspicious activity detected: %s'):format(reason))
    end
end

function AntiCheat.WrapEvent(eventName, handler)
    RegisterNetEvent(eventName, function(...)
        local src = source
        if not AntiCheat.CheckRateLimit(src, eventName) then return end
        if not AntiCheat.ValidatePlayer(src) then return end
        handler(src, ...)
    end)
end

toastfm.RegisterModule('anticheat', AntiCheat, {
    version = '1.0.0',
    description = 'Server-side validation, rate limiting, and exploit protection',
    order = 1,
})

print('^2[toastfm_core] AntiCheat module loaded')
