local Phone = {}

function Phone.GetContacts(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return {} end
    return toastfm.Database.Query('SELECT * FROM toastfm_phone_contacts WHERE citizenid = ?', { Player:GetCitizenId() }) or {}
end

function Phone.AddContact(source, name, number)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local cid = Player:GetCitizenId()
    toastfm.Database.Insert('INSERT INTO toastfm_phone_contacts (citizenid, name, number) VALUES (?, ?, ?)', { cid, name, number })
    return true
end

function Phone.RemoveContact(source, contactId)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local cid = Player:GetCitizenId()
    toastfm.Database.Query('DELETE FROM toastfm_phone_contacts WHERE id = ? AND citizenid = ?', { contactId, cid })
    return true
end

function Phone.SendMessage(source, targetNumber, message)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false, 'Player not found' end
    local cid = Player:GetCitizenId()

    toastfm.Database.Insert(
        'INSERT INTO toastfm_phone_messages (sender, receiver, message) VALUES (?, ?, ?)',
        { cid, targetNumber, message }
    )

    -- Notify target if online
    for src, p in pairs(toastfm.Players) do
        if p:GetCharInfo().phone == targetNumber then
            p:Notify(('New message from %s'):format(Player:GetCharInfo().phone), 'info')
            TriggerClientEvent('toastfm:phoneNewMessage', src, {
                sender = Player:GetCharInfo().phone,
                message = message,
                date = os.date('%Y-%m-%d %H:%M:%S'),
            })
            break
        end
    end
    return true
end

function Phone.GetMessages(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return {} end
    local cid = Player:GetCitizenId()
    local phone = Player:GetCharInfo().phone

    return toastfm.Database.Query([[
        SELECT * FROM toastfm_phone_messages
        WHERE sender = ? OR receiver = ?
        ORDER BY date DESC LIMIT 50
    ]], { phone, phone }) or {}
end

function Phone.MarkRead(source, messageId)
    toastfm.Database.Update('UPDATE toastfm_phone_messages SET `read` = 1 WHERE id = ?', { messageId })
end

function Phone.GetUnreadCount(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return 0 end
    local phone = Player:GetCharInfo().phone
    local count = toastfm.Database.Scalar('SELECT COUNT(*) FROM toastfm_phone_messages WHERE receiver = ? AND `read` = 0', { phone })
    return count or 0
end

toastfm.RegisterModule('phone', Phone, {
    version = '1.0.0',
    description = 'Basic phone system: contacts, messaging',
    order = 70,
})

-- NUI callbacks
RegisterNUICallback('phoneGetContacts', function(_, cb)
    cb(Phone.GetContacts(source))
end)

RegisterNUICallback('phoneAddContact', function(body, cb)
    cb({ success = Phone.AddContact(source, body.name, body.number) })
end)

RegisterNUICallback('phoneRemoveContact', function(body, cb)
    cb({ success = Phone.RemoveContact(source, body.id) })
end)

RegisterNUICallback('phoneGetMessages', function(_, cb)
    cb(Phone.GetMessages(source))
end)

RegisterNUICallback('phoneSendMessage', function(body, cb)
    local ok, err = Phone.SendMessage(source, body.number, body.message)
    cb({ success = ok, error = err })
end)

RegisterNUICallback('phoneMarkRead', function(body, cb)
    Phone.MarkRead(source, body.id)
    cb({ success = true })
end)

RegisterNUICallback('phoneGetUnread', function(_, cb)
    cb({ count = Phone.GetUnreadCount(source) })
end)

print('^2[toastfm_core] Phone module loaded')
