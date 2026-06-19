local API = {
    Routes = {},
    ApiKey = GetConvar('toastfm_api_key', ''),
}

function API.Respond(resp, status, data)
    resp.status = status or 200
    resp.headers = {
        ['Content-Type'] = 'application/json',
        ['Access-Control-Allow-Origin'] = '*',
        ['Access-Control-Allow-Methods'] = 'GET, POST, OPTIONS',
        ['Access-Control-Allow-Headers'] = 'Content-Type, Authorization',
    }
    resp.body = json.encode(data)
end

function API.Error(resp, status, message)
    API.Respond(resp, status, { error = message })
end

function API.RequireAuth(req, resp)
    if API.ApiKey == '' then return true end
    local auth = req.headers and req.headers['authorization']
    if not auth or auth ~= ('Bearer %s'):format(API.ApiKey) then
        API.Error(resp, 401, 'Unauthorized')
        return false
    end
    return true
end

function API.RegisterRoute(method, path, handler)
    API.Routes[#API.Routes + 1] = { method = method:upper(), path = path, handler = handler }
end

function API.ParseQuery(path)
    local qs = {}
    local idx = path:find('?')
    if not idx then return path, qs end
    local queryStr = path:sub(idx + 1)
    path = path:sub(1, idx - 1)
    for part in queryStr:gmatch('([^&]+)') do
        local k, v = part:match('([^=]+)=(.+)')
        if k then qs[k] = v end
    end
    return path, qs
end

function API.MatchRoute(method, path)
    for _, route in ipairs(API.Routes) do
        if route.method == method then
            local pattern = '^' .. route.path:gsub(':%w+', '([^/]+)') .. '$'
            local matches = { path:match(pattern) }
            if #matches > 0 then
                return route, matches
            end
        end
    end
end

local function GetPlayerData(player)
    return {
        source = player.Source,
        citizenid = player:GetCitizenId(),
        name = player:GetName(),
        money = player.PlayerData.money,
        job = player.PlayerData.job,
        gang = player.PlayerData.gang,
        metadata = player.PlayerData.metadata,
        charinfo = player.PlayerData.charinfo,
        identifiers = player.Identifiers,
    }
end

-- Player endpoints
API.RegisterRoute('GET', '/api/players', function(req, resp, args)
    local players = {}
    for src, player in pairs(toastfm.Players) do
        players[#players + 1] = {
            source = src,
            name = player:GetName(),
            citizenid = player:GetCitizenId(),
            job = player.PlayerData.job.name,
            gang = player.PlayerData.gang.name,
            cash = player:GetMoney('cash'),
            bank = player:GetMoney('bank'),
        }
    end
    API.Respond(resp, 200, { total = #players, players = players })
end)

API.RegisterRoute('GET', '/api/player/:source', function(req, resp, args)
    local src = tonumber(args[1])
    local player = toastfm.GetPlayer(src)
    if not player then
        API.Error(resp, 404, 'Player not found')
        return
    end
    API.Respond(resp, 200, GetPlayerData(player))
end)

API.RegisterRoute('GET', '/api/player/:source/inventory', function(req, resp, args)
    local src = tonumber(args[1])
    local player = toastfm.GetPlayer(src)
    if not player then
        API.Error(resp, 404, 'Player not found')
        return
    end
    API.Respond(resp, 200, { items = player.PlayerData.items })
end)

-- Economy endpoints
API.RegisterRoute('GET', '/api/economy', function(req, resp, args)
    local totalCash = 0
    local totalBank = 0
    local totalCrypto = 0
    local playerCount = 0
    local topPlayers = {}

    for src, player in pairs(toastfm.Players) do
        local cash = player:GetMoney('cash')
        local bank = player:GetMoney('bank')
        local crypto = player:GetMoney('crypto')
        totalCash = totalCash + cash
        totalBank = totalBank + bank
        totalCrypto = totalCrypto + crypto
        playerCount = playerCount + 1
        topPlayers[#topPlayers + 1] = {
            name = player:GetName(),
            total = cash + bank + crypto,
        }
    end

    table.sort(topPlayers, function(a, b) return a.total > b.total end)
    for i = #topPlayers, 11 do topPlayers[i] = nil end

    API.Respond(resp, 200, {
        playerCount = playerCount,
        moneySupply = {
            cash = totalCash,
            bank = totalBank,
            crypto = totalCrypto,
            total = totalCash + totalBank + totalCrypto,
        },
        topPlayers = topPlayers,
    })
end)

API.RegisterRoute('GET', '/api/economy/transactions', function(req, resp, args)
    local limit = math.min(tonumber(req.query and req.query.limit) or 50, 200)
    local txs = toastfm.Database.Query(
        'SELECT * FROM toastfm_banking_transactions ORDER BY date DESC LIMIT ?',
        { limit }
    ) or {}
    API.Respond(resp, 200, { total = #txs, transactions = txs })
end)

API.RegisterRoute('GET', '/api/economy/history', function(req, resp, args)
    local days = math.min(tonumber(req.query and req.query.days) or 7, 30)
    local rows = toastfm.Database.Query([[
        SELECT DATE(date) as day, type, SUM(amount) as total, COUNT(*) as count
        FROM toastfm_banking_transactions
        WHERE date >= DATE_SUB(NOW(), INTERVAL ? DAY)
        GROUP BY DATE(date), type
        ORDER BY day ASC
    ]], { days }) or {}

    local history = {}
    for _, r in ipairs(rows) do
        history[#history + 1] = r
    end
    API.Respond(resp, 200, { days = days, history = history })
end)

-- Admin endpoints
API.RegisterRoute('POST', '/api/admin/command', function(req, resp, args)
    if not API.RequireAuth(req, resp) then return end
    local command = req.body and req.body.command
    if not command then
        API.Error(resp, 400, 'Missing command')
        return
    end
    ExecuteCommand(command)
    API.Respond(resp, 200, { status = 'ok', command = command })
end)

API.RegisterRoute('POST', '/api/admin/announcement', function(req, resp, args)
    if not API.RequireAuth(req, resp) then return end
    local message = req.body and req.body.message
    local title = (req.body and req.body.title) or 'Announcement'
    if not message then
        API.Error(resp, 400, 'Missing message')
        return
    end
    TriggerClientEvent('chat:addMessage', -1, {
        color = { 255, 200, 0 },
        multiline = true,
        args = { '[ANNOUNCEMENT]', message },
    })
    if toastfm.Modules.discord then
        toastfm.Modules.discord.SendAnnouncement(message, title)
    end
    API.Respond(resp, 200, { status = 'ok' })
end)

API.RegisterRoute('GET', '/api/admin/commands', function(req, resp, args)
    if not API.RequireAuth(req, resp) then return end
    API.Respond(resp, 200, {
        available = {
            { command = '/toastfm_addmoney', params = '<type> <amount>', description = 'Add money to self' },
            { command = '/toastfm_removemoney', params = '<type> <amount>', description = 'Remove money from self' },
            { command = '/toastfm_setjob', params = '<job> <grade>', description = 'Set own job' },
            { command = '/toastfm_setgang', params = '<gang> <grade>', description = 'Set own gang' },
            { command = '/toastfm_car', params = '<model>', description = 'Spawn a vehicle' },
        },
    })
end)

-- Health check
API.RegisterRoute('GET', '/api/health', function(req, resp, args)
    API.Respond(resp, 200, {
        status = 'ok',
        version = toastfm.Constants.Version,
        players = #toastfm.GetPlayers(),
        uptime = GetGameTimer(),
        modules = toastfm.ModuleLoadOrder,
    })
end)

-- Chat buffer for Discord bot polling
local ChatBuffer = {}
local ChatBufferMax = 100
local ChatIdCounter = 0

function API.AddChatMessage(source, author, text, messageType)
    ChatIdCounter = ChatIdCounter + 1
    local entry = {
        id = ChatIdCounter,
        source = source,
        author = author,
        text = text,
        type = messageType or 'chat',
        timestamp = os.date('%Y-%m-%dT%H:%M:%SZ'),
    }
    table.insert(ChatBuffer, entry)
    if #ChatBuffer > ChatBufferMax then
        table.remove(ChatBuffer, 1)
    end
end

API.RegisterRoute('GET', '/api/chat/history', function(req, resp, args)
    local since = tonumber(req.query and req.query.since) or 0
    local messages = {}
    for _, msg in ipairs(ChatBuffer) do
        if msg.id > since then
            messages[#messages + 1] = msg
        end
    end
    API.Respond(resp, 200, { lastId = ChatIdCounter, messages = messages })
end)

API.RegisterRoute('POST', '/api/chat/send', function(req, resp, args)
    if not API.RequireAuth(req, resp) then return end
    local text = req.body and req.body.text
    local author = (req.body and req.body.author) or 'Discord'
    if not text then
        API.Error(resp, 400, 'Missing text')
        return
    end
    TriggerClientEvent('chat:addMessage', -1, {
        color = { 88, 101, 242 },
        multiline = true,
        args = { ('[Discord] %s'):format(author), text },
    })
    API.AddChatMessage(-1, author, text, 'discord')
    API.Respond(resp, 200, { status = 'ok' })
end)

-- Events buffer for Discord bot multi-channel routing
local EventBuffer = {}
local EventBufferMax = 200
local EventIdCounter = 0

function API.AddEvent(eventType, source, data)
    EventIdCounter = EventIdCounter + 1
    local Player = toastfm.GetPlayer(source)
    local entry = {
        id = EventIdCounter,
        type = eventType,
        source = source,
        playerName = Player and Player:GetName() or 'Server',
        citizenid = Player and Player:GetCitizenId() or nil,
        data = data or {},
        timestamp = os.date('%Y-%m-%dT%H:%M:%SZ'),
    }
    table.insert(EventBuffer, entry)
    if #EventBuffer > EventBufferMax then
        table.remove(EventBuffer, 1)
    end
end

API.RegisterRoute('GET', '/api/events', function(req, resp, args)
    local since = tonumber(req.query and req.query.since) or 0
    local filter = req.query and req.query.type or nil
    local events = {}
    for _, ev in ipairs(EventBuffer) do
        if ev.id > since then
            if not filter or ev.type == filter then
                events[#events + 1] = ev
            end
        end
    end
    API.Respond(resp, 200, { lastId = EventIdCounter, events = events })
end)

-- Main request handler
SetHttpHandler(function(req, resp)
    if not toastfm.Config.API.Enabled then
        API.Error(resp, 503, 'API disabled')
        return
    end

    local method = req.method or 'GET'

    -- CORS preflight for any API path
    if method == 'OPTIONS' then
        resp.status = 204
        resp.headers = {
            ['Access-Control-Allow-Origin'] = '*',
            ['Access-Control-Allow-Methods'] = 'GET, POST, OPTIONS',
            ['Access-Control-Allow-Headers'] = 'Content-Type, Authorization',
        }
        return
    end

    -- Parse query string and body
    local cleanPath, query = API.ParseQuery(req.path or '/')
    req.query = query

    if req.body and req.body ~= '' then
        local ok, parsed = pcall(json.decode, req.body)
        if ok then req.body = parsed end
    end

    local route, args = API.MatchRoute(method, cleanPath)
    if route then
        local ok, err = pcall(route.handler, req, resp, args)
        if not ok then
            API.Error(resp, 500, 'Internal error: ' .. tostring(err))
        end
    else
        API.Error(resp, 404, 'Not found')
    end
end)

toastfm.RegisterModule('api', API, {
    version = '1.0.0',
    description = 'REST API for external tools, admin dashboard, and Discord bot',
    order = 40,
})

-- Admin API proxy for in-game NUI admin dashboard
RegisterNetEvent('toastfm:adminApiRequest', function(id, endpoint, method, data)
    local src = source
    local Player = toastfm.GetPlayer(src)
    if not Player then return end

    -- Check admin group
    local adminGroup = Player.Identifiers.adminGroup or 'user'
    if adminGroup == 'user' then
        TriggerClientEvent('toastfm:adminApiResponse', src, id, { error = 'Not authorized' })
        return
    end

    local resp = {}
    local function respond(status, body)
        TriggerClientEvent('toastfm:adminApiResponse', src, id, { status = status, body = body })
    end

    -- Route to the right handler
    if endpoint == 'health' then
        respond(200, {
            status = 'ok',
            version = toastfm.Constants.Version,
            players = #toastfm.GetPlayers(),
            modules = toastfm.ModuleLoadOrder,
        })
    elseif endpoint == 'players' then
        local players = {}
        for s, player in pairs(toastfm.Players) do
            players[#players + 1] = {
                source = s,
                name = player:GetName(),
                citizenid = player:GetCitizenId(),
                job = player.PlayerData.job.name,
                gang = player.PlayerData.gang.name,
                cash = player:GetMoney('cash'),
                bank = player:GetMoney('bank'),
                adminGroup = adminGroup,
            }
        end
        respond(200, { total = #players, players = players })
    elseif endpoint == 'economy' then
        local totalCash, totalBank, totalCrypto = 0, 0, 0
        local topPlayers = {}
        for s, player in pairs(toastfm.Players) do
            totalCash = totalCash + player:GetMoney('cash')
            totalBank = totalBank + player:GetMoney('bank')
            totalCrypto = totalCrypto + player:GetMoney('crypto')
            topPlayers[#topPlayers + 1] = {
                name = player:GetName(),
                total = player:GetMoney('cash') + player:GetMoney('bank') + player:GetMoney('crypto'),
            }
        end
        table.sort(topPlayers, function(a, b) return a.total > b.total end)
        respond(200, {
            playerCount = #toastfm.GetPlayers(),
            moneySupply = { cash = totalCash, bank = totalBank, crypto = totalCrypto, total = totalCash + totalBank + totalCrypto },
            topPlayers = { topPlayers[1], topPlayers[2], topPlayers[3] },
        })
    elseif endpoint == 'command' then
        local cmd = data.command
        if cmd then
            ExecuteCommand(cmd)
            respond(200, { status = 'ok', command = cmd })
        else
            respond(400, { error = 'Missing command' })
        end
    elseif endpoint == 'announce' then
        local message = data.message
        if message then
            TriggerClientEvent('chat:addMessage', -1, {
                color = { 255, 200, 0 },
                multiline = true,
                args = { '[ANNOUNCEMENT]', message },
            })
            if toastfm.Modules.discord then
                toastfm.Modules.discord.SendAnnouncement(message, data.title or 'Announcement')
            end
            respond(200, { status = 'ok' })
        else
            respond(400, { error = 'Missing message' })
        end
    elseif endpoint == 'commands' then
        respond(200, {
            available = {
                { command = '/toastfm_car', params = '<model>', description = 'Spawn a vehicle' },
                { command = '/toastfm_dv', params = '', description = 'Delete current vehicle' },
                { command = '/toastfm_addmoney', params = '<type> <amount>', description = 'Add money' },
            },
        })
    elseif endpoint == 'economy/history' then
        local days = math.min(tonumber(data.days) or 7, 30)
        local rows = toastfm.Database.Query([[
            SELECT DATE(date) as day, type, SUM(amount) as total, COUNT(*) as count
            FROM toastfm_banking_transactions
            WHERE date >= DATE_SUB(NOW(), INTERVAL ? DAY)
            GROUP BY DATE(date), type ORDER BY day ASC
        ]], { days }) or {}
        respond(200, { days = days, history = rows })
    else
        respond(404, { error = 'Unknown endpoint' })
    end
end)

print('^2[toastfm_core] API module loaded (key auth: %s)'):format(API.ApiKey ~= '' and 'enabled' or 'disabled'))
