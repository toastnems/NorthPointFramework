local Discord = {}
local WebhookURL = toastfm.Config.Discord.WebhookURL
local enabled = true

local colors = {
    primary = 3447003,
    success = 3066993,
    warning = 15105570,
    error = 15158332,
    info = 1752220,
}

function Discord.SendMessage(message, title, color, fields, footer)
    if not enabled or WebhookURL == '' then return end

    local embed = {
        title = title or 'toastfm',
        description = message,
        color = color or colors.info,
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        footer = footer and { text = footer } or { text = 'toastfm framework' },
    }
    if fields then embed.fields = fields end

    local data = {
        embeds = { embed },
        username = 'toastfm Core',
        avatar_url = 'https://i.imgur.com/3sQqPcK.png',
    }

    PerformHttpRequest(WebhookURL, function(err, text, headers) end, 'POST', json.encode(data), { ['Content-Type'] = 'application/json' })
end

function Discord.SendSimpleMessage(message)
    if not enabled or WebhookURL == '' then return end

    local data = {
        content = message,
        username = 'toastfm Core',
    }

    PerformHttpRequest(WebhookURL, function(err, text, headers) end, 'POST', json.encode(data), { ['Content-Type'] = 'application/json' })
end

function Discord.SendEmbed(embeds)
    if not enabled or WebhookURL == '' then return end

    local data = {
        embeds = embeds,
        username = 'toastfm Core',
    }

    PerformHttpRequest(WebhookURL, function(err, text, headers) end, 'POST', json.encode(data), { ['Content-Type'] = 'application/json' })
end

function Discord.LogEvent(eventType, source, data)
    local Player = toastfm.GetPlayer(source)
    local name = Player and Player:GetName() or 'Unknown'
    local cid = Player and Player:GetCitizenId() or 'N/A'
    local discordId = Player and Player:GetIdentifier('discord') or 'N/A'

    local title
    local color
    local fields = {
        { name = 'Player', value = name, inline = true },
        { name = 'Citizen ID', value = cid, inline = true },
        { name = 'Discord', value = ('<@%s>'):format(discordId), inline = true },
    }

    if eventType == 'join' then
        title = 'Player Joined'
        color = colors.success
    elseif eventType == 'leave' then
        title = 'Player Left'
        color = colors.error
        local reason = data or 'Disconnected'
        fields[#fields + 1] = { name = 'Reason', value = reason, inline = false }
    elseif eventType == 'chat' then
        title = 'Chat Message'
        color = colors.primary
        fields[#fields + 1] = { name = 'Message', value = data.message or '', inline = false }
    elseif eventType == 'admin' then
        title = 'Admin Action'
        color = colors.warning
        if data then
            for k, v in pairs(data) do
                fields[#fields + 1] = { name = k, value = tostring(v), inline = true }
            end
        end
    elseif eventType == 'banking' then
        title = 'Banking Transaction'
        color = colors.info
        if data then
            for k, v in pairs(data) do
                fields[#fields + 1] = { name = k, value = tostring(v), inline = true }
            end
        end
    elseif eventType == 'item' then
        title = 'Item Action'
        color = colors.warning
        if data then
            for k, v in pairs(data) do
                fields[#fields + 1] = { name = k, value = tostring(v), inline = true }
            end
        end
    else
        title = eventType
        color = colors.primary
        if data then
            for k, v in pairs(data) do
                fields[#fields + 1] = { name = k, value = tostring(v), inline = true }
            end
        end
    end

    Discord.SendMessage('', title, color, fields)

    -- Mirror to API events buffer for bot multi-channel relay
    if toastfm.Modules.api and toastfm.Modules.api.AddEvent then
        toastfm.Modules.api.AddEvent(eventType, source, data)
    end
end

function Discord.SendAnnouncement(message, title)
    Discord.SendMessage(message, title or 'Announcement', colors.warning, nil, 'toastfm Announcements')
end

function Discord.Enable()
    enabled = true
end

function Discord.Disable()
    enabled = false
end

toastfm.RegisterModule('discord', Discord, {
    version = '1.0.0',
    description = 'Discord webhook logging, chat relay, and announcements',
    order = 30,
})

-- Chat relay
if toastfm.Config.Discord.ChatRelay then
    AddEventHandler('chatMessage', function(source, author, text)
        if source == 0 then return end
        local Player = toastfm.GetPlayer(source)
        local name = Player and Player:GetName() or author
        Discord.LogEvent('chat', source, { message = text })
        if toastfm.Modules.api and toastfm.Modules.api.AddChatMessage then
            toastfm.Modules.api.AddChatMessage(source, name, text, 'chat')
        end
    end)
end

-- Player join logging
if toastfm.Config.Discord.LogJoins then
    local origCreate = toastfm.CreatePlayer
    function toastfm.CreatePlayer(source, data, cb)
        local result = origCreate(source, data, cb)
        local Player = toastfm.GetPlayer(source)
        local name = Player and Player:GetName() or 'Unknown'
        Discord.LogEvent('join', source)
        Discord.SendSimpleMessage(('**%s** has joined the server.'):format(name))
        return result
    end
end

-- Player leave logging
if toastfm.Config.Discord.LogLeaves then
    local origRemove = toastfm.RemovePlayer
    function toastfm.RemovePlayer(source)
        local Player = toastfm.GetPlayer(source)
        local name = Player and Player:GetName() or 'Unknown'
        Discord.LogEvent('leave', source, 'Disconnected')
        Discord.SendSimpleMessage(('**%s** has left the server.'):format(name))
        origRemove(source)
    end
end

print('^2[toastfm_core] Discord module loaded')
