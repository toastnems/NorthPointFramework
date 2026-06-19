local function GenerateCitizenId()
    local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    local id
    repeat
        id = ''
        for _ = 1, 8 do
            local idx = math.random(1, #chars)
            id = id .. chars:sub(idx, idx)
        end
    until not toastfm.Database.Scalar('SELECT citizenid FROM toastfm_characters WHERE citizenid = ?', { id })
    return id
end

local function GeneratePhone()
    local area = math.random(200, 999)
    local prefix = math.random(100, 999)
    local suffix = math.random(1000, 9999)
    return ('%d-%d-%d'):format(area, prefix, suffix)
end

local function GetIdentifiers(source)
    local ids = {}
    for _, id in ipairs(GetPlayerIdentifiers(source)) do
        local prefix, value = id:match('^(%w+):(.+)$')
        if prefix then
            ids[prefix] = value
        end
    end
    return ids
end

function toastfm.CreatePlayer(source, data, cb)
    local Player = toastfm.Player:New(source, data)
    toastfm.Players[source] = Player
    SetPlayerRoutingBucket(source, source)
    Player:TriggerEvent(toastfm.Events.PlayerLoaded, Player.PlayerData)
    Player:Notify('Character loaded', 'success')
    if cb then cb(Player) end
    return Player
end

function toastfm.RemovePlayer(source)
    local Player = toastfm.Players[source]
    if Player then
        Player:Save()
        Player:TriggerEvent(toastfm.Events.PlayerUnloaded)
    end
    toastfm.Players[source] = nil
end

AddEventHandler('playerConnecting', function(name, _, deferrals)
    local source = source
    deferrals.defer()

    deferrals.update('Loading identifiers...')
    local ids = GetIdentifiers(source)
    local license = ids.license

    if not license then
        deferrals.done('No license identifier found.')
        return
    end

    deferrals.update('Loading character data...')
    local char = toastfm.Database.Query('SELECT * FROM toastfm_characters WHERE license = ?', { license })

    if not char or #char == 0 then
        deferrals.update('Creating new character...')
        local citizenid = GenerateCitizenId()

        if toastfm.Config.Player.EnableMultiCharacter then
            local cid = toastfm.Database.Insert('INSERT INTO toastfm_characters (citizenid, license, name) VALUES (?, ?, ?)', {
                citizenid, license, name,
            })
        else
            toastfm.Database.Insert('INSERT INTO toastfm_characters (citizenid, license, name, firstname, lastname, phone, cash) VALUES (?, ?, ?, ?, ?, ?, ?)', {
                citizenid, license, name, 'Unknown', 'Unknown', GeneratePhone(), 0,
            })
        end

        char = toastfm.Database.Query('SELECT * FROM toastfm_characters WHERE citizenid = ?', { citizenid })
    end

    if not char or #char == 0 then
        deferrals.done('Failed to create/load character.')
        return
    end

    local data = char[1]
    data.license = license
    data.steam = ids.steam
    data.discord = ids.discord
    data.fivem = ids.fivem
    data.live = ids.live
    data.xbl = ids.xbl

    deferrals.done()
    toastfm.CreatePlayer(source, data)
end)

AddEventHandler('playerDropped', function(reason)
    local source = source
    toastfm.RemovePlayer(source)
end)

toastfm.GetPlayer = function(source)
    return toastfm.Players[source]
end

toastfm.GetPlayerByCitizenId = function(citizenid)
    for _, Player in pairs(toastfm.Players) do
        if Player.PlayerData.citizenid == citizenid then
            return Player
        end
    end
end

toastfm.GetPlayerByIdentifier = function(idType, value)
    for _, Player in pairs(toastfm.Players) do
        if Player.Identifiers[idType] == value then
            return Player
        end
    end
end

toastfm.GetPlayers = function()
    local out = {}
    for source, _ in pairs(toastfm.Players) do
        out[#out + 1] = source
    end
    return out
end
