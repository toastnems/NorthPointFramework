toastfm = toastfm or {}

toastfm.Constants = {
    EventPrefix = 'toastfm',
    ResourceName = 'toastfm_core',
    Version = '1.0.0',
}

toastfm.Events = {
    PlayerLoaded = 'toastfm:playerLoaded',
    PlayerUnloaded = 'toastfm:playerUnloaded',
    JobUpdated = 'toastfm:jobUpdated',
    GangUpdated = 'toastfm:gangUpdated',
    MoneyUpdated = 'toastfm:moneyUpdated',
    Notify = 'toastfm:notify',
    SetPlayerData = 'toastfm:setPlayerData',
}
