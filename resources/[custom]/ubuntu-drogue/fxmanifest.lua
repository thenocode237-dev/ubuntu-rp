fx_version 'cerulean'
game 'gta5'

name 'ubuntu-drogue'
description 'Économie illégale : vente de drogue de rue aux PNJ dans les quartiers chauds de Douala — prix dynamiques, chaleur → alerte Police, grossiste pour l''approvisionnement. Logique 100% serveur-authoritative.'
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
    'qb-inventory',
    'qb-policejob',
}

lua54 'yes'
