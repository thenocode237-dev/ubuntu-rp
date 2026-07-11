fx_version 'cerulean'
game 'gta5'

name 'ubuntu-braquages'
description 'Braquages de supérettes, distributeurs et banques (enseignes thématisées Douala) — butin en FCFA, alerte Police, cooldowns. Logique 100% serveur-authoritative.'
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
    'qb-policejob',
}

lua54 'yes'
