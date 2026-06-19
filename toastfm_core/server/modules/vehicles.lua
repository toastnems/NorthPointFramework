local Vehicles = {}

function Vehicles.AddVehicle(source, model, plate, garage)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local cid = Player:GetCitizenId()
    plate = plate or tostring(math.random(100000, 999999))
    garage = garage or 'A'

    toastfm.Database.Insert(
        'INSERT INTO toastfm_vehicles (citizenid, plate, model, garage, stored, props) VALUES (?, ?, ?, ?, 1, ?)',
        { cid, plate:upper(), model, garage, '{}' }
    )
    Player:Notify(('Vehicle %s (%s) added'):format(model, plate), 'success')
    return plate
end

function Vehicles.GetVehicles(source)
    local Player = toastfm.GetPlayer(source)
    if not Player then return {} end
    return toastfm.Database.Query('SELECT * FROM toastfm_vehicles WHERE citizenid = ?', { Player:GetCitizenId() }) or {}
end

function Vehicles.GetStoredVehicles(source, garage)
    local Player = toastfm.GetPlayer(source)
    if not Player then return {} end
    local cid = Player:GetCitizenId()
    if garage then
        return toastfm.Database.Query('SELECT * FROM toastfm_vehicles WHERE citizenid = ? AND garage = ? AND stored = 1', { cid, garage }) or {}
    end
    return toastfm.Database.Query('SELECT * FROM toastfm_vehicles WHERE citizenid = ? AND stored = 1', { cid }) or {}
end

function Vehicles.SetVehicleStored(plate, stored, garage)
    if garage then
        toastfm.Database.Update('UPDATE toastfm_vehicles SET stored = ?, garage = ? WHERE plate = ?', { stored and 1 or 0, garage, plate })
    else
        toastfm.Database.Update('UPDATE toastfm_vehicles SET stored = ? WHERE plate = ?', { stored and 1 or 0, plate })
    end
end

function Vehicles.IsVehicleOwner(source, plate)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    local row = toastfm.Database.Scalar('SELECT id FROM toastfm_vehicles WHERE citizenid = ? AND plate = ?', { Player:GetCitizenId(), plate:upper() })
    return row ~= nil
end

function Vehicles.SellVehicle(source, targetSource, plate, price)
    local Player = toastfm.GetPlayer(source)
    local Target = toastfm.GetPlayer(targetSource)
    if not Player or not Target then return false end

    if not Vehicles.IsVehicleOwner(source, plate) then return false, 'Not your vehicle' end

    if price and price > 0 then
        if Target:GetMoney('bank') < price then return false, 'Buyer insufficient funds' end
        Target:RemoveMoney('bank', price, 'vehicle')
        Player:AddMoney('bank', price, 'vehicle')
    end

    toastfm.Database.Update('UPDATE toastfm_vehicles SET citizenid = ? WHERE plate = ?', { Target:GetCitizenId(), plate:upper() })
    Player:Notify(('Sold %s to %s'):format(plate, Target:GetName()), 'success')
    Target:Notify(('Bought %s from %s'):format(plate, Player:GetName()), 'success')
    return true
end

-- Key system
function Vehicles.AddKey(source, plate, targetCid)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    if not Vehicles.IsVehicleOwner(source, plate) then return false, 'Not your vehicle' end
    toastfm.Database.Insert('INSERT INTO toastfm_vehicle_keys (plate, citizenid) VALUES (?, ?)', { plate:upper(), targetCid })
    Player:Notify(('Key for %s given'):format(plate), 'success')
    return true
end

function Vehicles.RemoveKey(source, plate, targetCid)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    if not Vehicles.IsVehicleOwner(source, plate) then return false, 'Not your vehicle' end
    toastfm.Database.Query('DELETE FROM toastfm_vehicle_keys WHERE plate = ? AND citizenid = ?', { plate:upper(), targetCid })
    Player:Notify(('Key for %s revoked'):format(plate), 'success')
    return true
end

function Vehicles.HasKey(source, plate)
    local Player = toastfm.GetPlayer(source)
    if not Player then return false end
    if Vehicles.IsVehicleOwner(source, plate) then return true end
    local cid = Player:GetCitizenId()
    local row = toastfm.Database.Scalar('SELECT id FROM toastfm_vehicle_keys WHERE plate = ? AND citizenid = ?', { plate:upper(), cid })
    return row ~= nil
end

toastfm.RegisterModule('vehicles', Vehicles, {
    version = '1.0.0',
    description = 'Vehicle ownership, keys, garages, and selling',
    order = 60,
})

print('^2[toastfm_core] Vehicles module loaded')
