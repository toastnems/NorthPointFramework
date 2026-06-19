toastfm.Database = {}

function toastfm.Database.Query(query, params, cb)
    if cb then
        MySQL.query(query, params, cb)
        return
    end
    return MySQL.query.await(query, params)
end

function toastfm.Database.Scalar(query, params, cb)
    if cb then
        MySQL.scalar(query, params, cb)
        return
    end
    return MySQL.scalar.await(query, params)
end

function toastfm.Database.Insert(query, params, cb)
    if cb then
        MySQL.insert(query, params, cb)
        return
    end
    return MySQL.insert.await(query, params)
end

function toastfm.Database.Update(query, params, cb)
    if cb then
        MySQL.update(query, params, cb)
        return
    end
    return MySQL.update.await(query, params)
end

function toastfm.Database.Prepare(query, params, cb)
    if cb then
        MySQL.prepare(query, params, cb)
        return
    end
    return MySQL.prepare.await(query, params)
end
