fx_version 'cerulean'
game 'gta5'

name 'ubuntu-location'
description 'Location de véhicules (bateau/pirogue, scooter, vélo) — points de location thématisés Douala, tarifs FCFA, caution remboursée à la restitution. Logique 100% serveur-authoritative.'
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
