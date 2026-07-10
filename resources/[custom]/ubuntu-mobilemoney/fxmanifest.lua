fx_version 'cerulean'
game 'gta5'

name 'ubuntu-mobilemoney'
description 'MoMo — portefeuille mobile money (à la MTN MoMo / Orange Money) : transferts entre joueurs, dépôt/retrait cash aux points MoMo'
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
    'qb-input',
}

lua54 'yes'
