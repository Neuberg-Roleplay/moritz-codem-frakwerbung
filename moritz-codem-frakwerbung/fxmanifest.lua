fx_version 'cerulean'
game 'gta5'

author 'Moritz'
description 'moritz-codem-frakwerbung - Fraktionswerbung App (codem-phone)'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

files {
    'ui/**/*'
}

dependency 'codem-phone'
dependency 'oxmysql'
