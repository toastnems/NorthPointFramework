toastfm = toastfm or {}

toastfm.Config = {
    -- Server
    MaxPlayers = GetConvarInt('sv_maxclients', 48),
    DefaultSpawn = vector4(-1035.71, -2731.87, 12.86, 0.0),

    -- Economy
    Money = {
        Types = { 'cash', 'bank', 'crypto' },
        DontAllowMinus = { 'cash', 'crypto' },
        PayCheckInterval = 10,
        PayCheckSociety = false,
    },

    -- Player
    Player = {
        EnableMultiCharacter = false,
        SaveInterval = 300,
        HungerRate = 4.2,
        ThirstRate = 3.8,
        MaxWeight = 24,
        Bloodtypes = { 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-' },
    },

    -- Jobs
    Jobs = {
        EnablePayCheck = true,
        OffDutyPay = false,
    },

    -- Gangs
    Gangs = {
        Enable = true,
    },

    -- Admin
    Admin = {
        Groups = { 'user', 'mod', 'admin', 'superadmin' },
        DefaultGroup = 'user',
    },

    -- Banking
    Banking = {
        Enable = true,
        StartingBalance = 5000,
        TransactionLimit = 100000,
        ATMs = {
            { coords = vector3(150.0, -1040.0, 29.0), heading = 160.0 },
            { coords = vector3(-1212.0, -330.0, 37.0), heading = 30.0 },
            { coords = vector3(-2962.0, 482.0, 15.0), heading = 90.0 },
            { coords = vector3(-112.0, 6469.0, 31.0), heading = 130.0 },
            { coords = vector3(314.0, -278.0, 54.0), heading = 160.0 },
            { coords = vector3(-350.0, -49.0, 49.0), heading = 70.0 },
            { coords = vector3(1175.0, 2706.0, 38.0), heading = 0.0 },
            { coords = vector3(2557.0, 382.0, 108.0), heading = 0.0 },
            { coords = vector3(-821.0, -1081.0, 11.0), heading = 30.0 },
            { coords = vector3(89.0, 2.0, 68.0), heading = 160.0 },
        },
        InterestRate = 0.0,
    },

    -- Inventory
    Inventory = {
        Enable = true,
        MaxSlots = 40,
        MaxWeight = 24,
        HotbarSlots = 5,
    },

    -- API
    API = {
        Enabled = true,
        Port = 30120,
        ApiKey = '', -- set in server.cfg: set toastfm_api_key "your-secret-key"
        AllowCORS = true,
    },

    -- Discord
    Discord = {
        WebhookURL = 'https://discord.com/api/webhooks/1517046805093941389/9-FaWeFRyYql0uPGdynCKfC7ysXb4_-_VB8gy30yHu5m7s1ZlwIJM8ciOjjvyn5gHwfA',
        ChatRelay = true,
        LogJoins = true,
        LogLeaves = true,
        LogBanking = true,
        LogAdmin = true,
        LogItems = true,
        BotToken = '', -- for two-way bridge (future)
        GuildId = '',
        ChatChannelId = '', -- for two-way bridge
        AnnouncementChannelId = '',
        StaffRoleId = '',
    },
}
