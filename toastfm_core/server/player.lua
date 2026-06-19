local Player = {}
Player.__index = Player

function Player:New(source, data)
    local self = setmetatable({}, Player)
    self.Source = source
    self.PlayerData = {
        citizenid = data.citizenid,
        license = data.license,
        name = data.name,
        cid = data.cid or 1,
        money = {
            cash = data.cash or 0,
            bank = data.bank or 0,
            crypto = data.crypto or 0,
        },
        charinfo = {
            firstname = data.firstname or 'Unknown',
            lastname = data.lastname or 'Unknown',
            birthdate = data.birthdate or '2000-01-01',
            gender = data.gender or 0,
            nationality = data.nationality or 'American',
            phone = data.phone or '555-0000',
        },
        job = {
            name = data.job or 'unemployed',
            label = data.job_label or 'Unemployed',
            payment = data.job_payment or 0,
            onduty = data.job_onduty == nil and false or data.job_onduty,
            isboss = data.job_isboss == nil and false or data.job_isboss,
            grade = {
                name = data.job_grade_name or 'unemployed',
                level = data.job_grade_level or 0,
            },
        },
        gang = {
            name = data.gang or 'none',
            label = data.gang_label or 'No Gang',
            isboss = data.gang_isboss == nil and false or data.gang_isboss,
            grade = {
                name = data.gang_grade_name or 'none',
                level = data.gang_grade_level or 0,
            },
        },
        metadata = {
            hunger = 100,
            thirst = 100,
            stress = 0,
            armor = 0,
            health = 200,
            isdead = false,
            inlaststand = false,
            ishandcuffed = false,
            bloodtype = data.bloodtype or 'A+',
        },
        position = {
            x = data.x or toastfm.Config.DefaultSpawn[1],
            y = data.y or toastfm.Config.DefaultSpawn[2],
            z = data.z or toastfm.Config.DefaultSpawn[3],
            heading = data.heading or toastfm.Config.DefaultSpawn[4],
        },
        items = {},
    }
    self.Identifiers = {}
    self.Identifiers.license = data.license
    self.Identifiers.steam = data.steam
    self.Identifiers.discord = data.discord
    self.Identifiers.fivem = data.fivem
    self.Identifiers.live = data.live
    self.Identifiers.xbl = data.xbl
    return self
end

function Player:GetSource()
    return self.Source
end

function Player:GetName()
    return self.PlayerData.name
end

function Player:GetCitizenId()
    return self.PlayerData.citizenid
end

function Player:GetCharInfo()
    return self.PlayerData.charinfo
end

function Player:GetJob()
    return self.PlayerData.job
end

function Player:GetGang()
    return self.PlayerData.gang
end

function Player:GetPosition()
    return self.PlayerData.position
end

function Player:GetIdentifier(idType)
    idType = idType or 'license'
    return self.Identifiers[idType]
end

function Player:GetMoney(moneyType)
    return self.PlayerData.money[moneyType] or 0
end

function Player:SetMoney(moneyType, amount, reason)
    for _, mt in ipairs(toastfm.Config.Money.DontAllowMinus) do
        if mt == moneyType and amount < 0 then
            return false
        end
    end
    local old = self.PlayerData.money[moneyType]
    self.PlayerData.money[moneyType] = amount
    self:TriggerEvent(toastfm.Events.MoneyUpdated, moneyType, amount, 'set')
    self:TriggerEvent(toastfm.Events.SetPlayerData, self.PlayerData)
    return true
end

function Player:AddMoney(moneyType, amount, reason)
    if amount <= 0 then return false end
    local current = self:GetMoney(moneyType)
    self:SetMoney(moneyType, current + amount, reason)
    return true
end

function Player:RemoveMoney(moneyType, amount, reason)
    if amount <= 0 then return false end
    local current = self:GetMoney(moneyType)
    if current < amount then return false end
    self:SetMoney(moneyType, current - amount, reason)
    return true
end

function Player:SetJob(job, grade)
    local jobData = toastfm.Jobs and toastfm.Jobs[job]
    if not jobData then return false end

    local gradeData = jobData.grades[grade]
    if not gradeData then return false end

    self.PlayerData.job = {
        name = job,
        label = jobData.label,
        payment = gradeData.payment or 0,
        onduty = false,
        isboss = gradeData.isboss or false,
        grade = {
            name = gradeData.name,
            level = grade,
        },
    }

    self:TriggerEvent(toastfm.Events.JobUpdated, self.PlayerData.job)
    self:TriggerEvent(toastfm.Events.SetPlayerData, self.PlayerData)
    return true
end

function Player:SetJobDuty(onDuty)
    self.PlayerData.job.onduty = onDuty
    self:TriggerEvent(toastfm.Events.JobUpdated, self.PlayerData.job)
    self:TriggerEvent(toastfm.Events.SetPlayerData, self.PlayerData)
end

function Player:SetGang(gang, grade)
    local gangData = toastfm.Gangs and toastfm.Gangs[gang]
    if not gangData then return false end

    local gradeData = gangData.grades[grade]
    if not gradeData then return false end

    self.PlayerData.gang = {
        name = gang,
        label = gangData.label,
        isboss = gradeData.isboss or false,
        grade = {
            name = gradeData.name,
            level = grade,
        },
    }

    self:TriggerEvent(toastfm.Events.GangUpdated, self.PlayerData.gang)
    self:TriggerEvent(toastfm.Events.SetPlayerData, self.PlayerData)
    return true
end

function Player:SetMeta(key, value)
    self.PlayerData.metadata[key] = value
    self:TriggerEvent(toastfm.Events.SetPlayerData, self.PlayerData)
end

function Player:GetMeta(key)
    return self.PlayerData.metadata[key]
end

function Player:SetPosition(x, y, z, heading)
    self.PlayerData.position = { x = x, y = y, z = z, heading = heading or 0.0 }
end

function Player:Save(cb)
    local data = self.PlayerData
    local query = [[
        UPDATE toastfm_characters SET
            cash = ?, bank = ?, crypto = ?,
            job = ?, job_grade_level = ?, job_onduty = ?,
            gang = ?, gang_grade_level = ?,
            x = ?, y = ?, z = ?, heading = ?,
            firstname = ?, lastname = ?, phone = ?
        WHERE citizenid = ?
    ]]
    toastfm.Database.Query(query, {
        data.money.cash, data.money.bank, data.money.crypto,
        data.job.name, data.job.grade.level, data.job.onduty,
        data.gang.name, data.gang.grade.level,
        data.position.x, data.position.y, data.position.z, data.position.heading,
        data.charinfo.firstname, data.charinfo.lastname, data.charinfo.phone,
        data.citizenid,
    }, cb)
end

function Player:Kick(reason)
    DropPlayer(self.Source, reason)
end

function Player:Notify(msg, type, length)
    type = type or 'primary'
    length = length or 5000
    self:TriggerEvent(toastfm.Events.Notify, msg, type, length)
end

function Player:TriggerEvent(eventName, ...)
    TriggerClientEvent(eventName, self.Source, ...)
end

function Player:GetIdentifier()
    return self.PlayerData.citizenid
end

toastfm.Player = Player
