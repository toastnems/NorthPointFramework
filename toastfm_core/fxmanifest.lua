fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'toastfm_core'
description 'Hybrid Framework combining ESX + QBCore patterns'
author 'YourName'
version '1.0.0'

shared_scripts {
    '@oxmysql/lib/MySQL.lua',
    'shared/constants.lua',
    'shared/functions.lua',
    'config.lua',
}

server_scripts {
    'server/db.lua',
    'server/player.lua',
    'server/economy.lua',
    'server/jobs.lua',
    'server/gangs.lua',
    'server/items.lua',
    'server/auth.lua',
    'server/commands.lua',
    'server/modules/anticheat.lua',
    'server/modules/oxlib.lua',
    'server/modules/metabolism.lua',
    'server/modules/inventory.lua',
    'server/modules/banking.lua',
    'server/modules/discord.lua',
    'server/modules/api.lua',
    'server/modules/housing.lua',
    'server/modules/vehicles.lua',
    'server/modules/phone.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
    'client/events.lua',
    'client/modules/inventory.lua',
    'client/modules/banking.lua',
    'client/modules/hud.lua',
}

dependencies {
    'oxmysql',
}

ui_page 'web/banking/index.html'

files {
    'web/banking/index.html',
    'web/banking/style.css',
    'web/banking/script.js',
    'web/inventory/index.html',
    'web/inventory/style.css',
    'web/inventory/script.js',
    'web/admin/index.html',
    'web/admin/style.css',
    'web/admin/script.js',
    'web/hud/index.html',
}

exports {
    'GetCoreObject',
    'GetPlayer',
    'GetPlayers',
}
