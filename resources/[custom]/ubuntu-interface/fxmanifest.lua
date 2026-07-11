fx_version 'cerulean'
game 'gta5'

name 'ubuntu-interface'
description 'Interface joueur — menu principal (F1), habillage du menu pause et carte des points d''intérêt (blips)'
author 'Ubuntu RP'
version '1.0.0'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'locales/en.lua',
    'locales/fr.lua',
    'config.lua',
}

client_scripts {
    'client.lua',
}

server_scripts {
    'server.lua',
}

dependencies {
    'qb-core',
    'qb-menu',
}

lua54 'yes'
