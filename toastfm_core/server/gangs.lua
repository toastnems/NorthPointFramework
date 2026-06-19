toastfm.Gangs = {}

function toastfm.RegisterGang(name, data)
    toastfm.Gangs[name] = data
end

function toastfm.GetGang(name)
    return toastfm.Gangs[name]
end

function toastfm.GetGangs()
    return toastfm.Gangs
end

if toastfm.Config.Gangs.Enable then
    CreateThread(function()
        local gangs = toastfm.Database.Query('SELECT * FROM toastfm_gangs')
        if gangs then
            for _, gang in ipairs(gangs) do
                local grades = toastfm.Database.Query('SELECT * FROM toastfm_gang_grades WHERE gang_name = ? ORDER BY `level` ASC', { gang.name })
                local gradeMap = {}
                if grades then
                    for _, grade in ipairs(grades) do
                        gradeMap[grade.level] = {
                            name = grade.name,
                            isboss = grade.isboss == 1,
                        }
                    end
                end
                toastfm.RegisterGang(gang.name, {
                    label = gang.label,
                    grades = gradeMap,
                })
            end
        end
    end)
end
