local Housing = {}

function Housing.PurchaseHouse(source, houseId, price)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false, 'Player not found' end
    local cid = Player:GetCitizenId()

    local existing = toastfm.Database.Scalar('SELECT id FROM toastfm_housing WHERE citizenid = ? AND id = ?', { cid, houseId })
    if existing then return false, 'Already owned' end

    if Player:GetMoney('bank') < price then return false, 'Insufficient funds' end
    Player:RemoveMoney('bank', price, 'housing')

    toastfm.Database.Insert('UPDATE toastfm_housing SET citizenid = ?, owned = 1 WHERE id = ?', { cid, houseId })
    Player:Notify(('Purchased house #%s for $%s'):format(houseId, price), 'success')
    return true
end

function Housing.SellHouse(source, houseId)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false, 'Player not found' end
    local cid = Player:GetCitizenId()

    local row = toastfm.Database.Query('SELECT price FROM toastfm_housing WHERE citizenid = ? AND id = ?', { cid, houseId })
    if not row or #row == 0 then return false, 'Not your house' end

    local price = math.floor(row[1].price * 0.7)
    Player:AddMoney('bank', price, 'housing')
    toastfm.Database.Update('UPDATE toastfm_housing SET citizenid = NULL, owned = 0 WHERE id = ?', { houseId })
    Player:Notify(('Sold house #%s for $%s'):format(houseId, price), 'success')
    return true
end

function Housing.AddKey(source, houseId, targetCid)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local cid = Player:GetCitizenId()
    local row = toastfm.Database.Scalar('SELECT id FROM toastfm_housing WHERE citizenid = ? AND id = ?', { cid, houseId })
    if not row then return false, 'Not your house' end
    toastfm.Database.Insert('INSERT INTO toastfm_housing_keys (house_id, citizenid) VALUES (?, ?)', { houseId, targetCid })
    Player:Notify(('Key given to %s'):format(targetCid), 'success')
    return true
end

function Housing.RemoveKey(source, houseId, targetCid)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local cid = Player:GetCitizenId()
    local row = toastfm.Database.Scalar('SELECT id FROM toastfm_housing WHERE citizenid = ? AND id = ?', { cid, houseId })
    if not row then return false, 'Not your house' end
    toastfm.Database.Query('DELETE FROM toastfm_housing_keys WHERE house_id = ? AND citizenid = ?', { houseId, targetCid })
    Player:Notify(('Key removed from %s'):format(targetCid), 'success')
    return true
end

function Housing.GetOwnedHouses(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return {} end
    local cid = Player:GetCitizenId()
    return toastfm.Database.Query('SELECT * FROM toastfm_housing WHERE citizenid = ?', { cid }) or {}
end

function Housing.GetAvailableHouses()
    return toastfm.Database.Query('SELECT * FROM toastfm_housing WHERE owned = 0') or {}
end

function Housing.CanAccess(source, houseId)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local cid = Player:GetCitizenId()
    local owned = toastfm.Database.Scalar('SELECT id FROM toastfm_housing WHERE id = ? AND citizenid = ?', { houseId, cid })
    if owned then return true end
    local key = toastfm.Database.Scalar('SELECT id FROM toastfm_housing_keys WHERE house_id = ? AND citizenid = ?', { houseId, cid })
    return key ~= nil
end

toastfm.RegisterModule('housing', Housing, {
    version = '1.0.0',
    description = 'Housing system: purchase, sell, and key management',
    order = 50,
})

print('^2[toastfm_core] Housing module loaded')
