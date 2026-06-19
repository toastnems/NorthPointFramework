RegisterCommand('toastfm_addmoney', function(source, args)
    if #args < 2 then
        TriggerClientEvent('chat:addMessage', source, { args = { 'Usage: /addmoney [type] [amount]' } })
        return
    end
    local moneyType = args[1]
    local amount = tonumber(args[2])
    if not amount then return end

    local Player = toastfm.GetPlayer(source)
    if not Player then return end

    Player:AddMoney(moneyType, amount, 'admin-command')
    Player:Notify(('Added $%s %s'):format(amount, moneyType), 'success')
end, false)

RegisterCommand('toastfm_removemoney', function(source, args)
    if #args < 2 then
        TriggerClientEvent('chat:addMessage', source, { args = { 'Usage: /removemoney [type] [amount]' } })
        return
    end
    local moneyType = args[1]
    local amount = tonumber(args[2])
    if not amount then return end

    local Player = toastfm.GetPlayer(source)
    if not Player then return end

    if Player:RemoveMoney(moneyType, amount, 'admin-command') then
        Player:Notify(('Removed $%s %s'):format(amount, moneyType), 'success')
    else
        Player:Notify('Not enough money', 'error')
    end
end, false)

RegisterCommand('toastfm_setjob', function(source, args)
    if #args < 2 then
        TriggerClientEvent('chat:addMessage', source, { args = { 'Usage: /setjob [job] [grade]' } })
        return
    end
    local job = args[1]
    local grade = tonumber(args[2]) or 0

    local Player = toastfm.GetPlayer(source)
    if not Player then return end

    if Player:SetJob(job, grade) then
        Player:Notify(('Job set to %s (grade %s)'):format(job, grade), 'success')
    else
        Player:Notify('Invalid job or grade', 'error')
    end
end, false)

RegisterCommand('toastfm_setgang', function(source, args)
    if #args < 2 then
        TriggerClientEvent('chat:addMessage', source, { args = { 'Usage: /setgang [gang] [grade]' } })
        return
    end
    local gang = args[1]
    local grade = tonumber(args[2]) or 0

    local Player = toastfm.GetPlayer(source)
    if not Player then return end

    if Player:SetGang(gang, grade) then
        Player:Notify(('Gang set to %s (grade %s)'):format(gang, grade), 'success')
    else
        Player:Notify('Invalid gang or grade', 'error')
    end
end, false)

RegisterCommand('toastfm_car', function(source, args)
    local model = args[1]
    if not model then
        TriggerClientEvent('chat:addMessage', source, { args = { 'Usage: /car [model]' } })
        return
    end
    TriggerClientEvent('toastfm:spawnVehicle', source, model)
end, false)

RegisterCommand('toastfm_dv', function(source)
    TriggerClientEvent('toastfm:deleteVehicle', source)
end, false)
