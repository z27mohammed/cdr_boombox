fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'cdr_boombox'
author 'Cedar Scripts'
description 'Boombox that everybody nearby hears: eight endless tapes of original music made in the page, web radio, links you allow. Qbox / QBCore / ESX / standalone. EN / IT / AR / DE / FR / ES / PT-BR / TR / PL / NL. Support: discord.gg/N7MJxzhPAS'
version '1.0.0'
license 'MIT'

shared_scripts {
    'config.lua',
    'shared/tapes.lua',
    'shared/address.lua',
    'shared/check.lua',
}

client_scripts {
    'client/clock.lua',
    'client/page.lua',
    'client/hearing.lua',
    'client/placement.lua',
    'client/world.lua',
    'client/main.lua',
}

server_scripts {
    'bridge/server.lua',
    'server/boxes.lua',
    'server/main.lua',
}

ui_page 'web/index.html'

files {
    'locales/*.json',
    'web/index.html',
    'web/style.css',
    'web/js/*.js',
    'web/fonts/*.woff2',
}
