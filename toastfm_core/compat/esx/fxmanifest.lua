fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'toastfm_esx'
description 'ESX compatibility layer for toastfm_core'
version '1.0.0'

dependencies {
    'toastfm_core',
}

server_scripts {
    'server.lua',
}

client_scripts {
    'client.lua',
}

exports {
    'getSharedObject',
}
