toastfm.Jobs = {}

function toastfm.RegisterJob(name, data)
    toastfm.Jobs[name] = data
    if toastfm.Jobs.Meta then
        toastfm.Jobs.Meta[name] = data
    end
end

function toastfm.GetJob(name)
    return toastfm.Jobs[name]
end

function toastfm.GetJobs()
    return toastfm.Jobs
end

CreateThread(function()
    local jobs = toastfm.Database.Query('SELECT * FROM toastfm_jobs')
    if jobs then
        for _, job in ipairs(jobs) do
            local grades = toastfm.Database.Query('SELECT * FROM toastfm_job_grades WHERE job_name = ? ORDER BY `level` ASC', { job.name })
            local gradeMap = {}
            if grades then
                for _, grade in ipairs(grades) do
                    gradeMap[grade.level] = {
                        name = grade.name,
                        payment = grade.payment,
                        isboss = grade.isboss == 1,
                    }
                end
            end
            toastfm.RegisterJob(job.name, {
                label = job.label,
                grades = gradeMap,
            })
        end
    end
end)
