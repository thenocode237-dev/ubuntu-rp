fx_version 'cerulean'
game 'gta5'

name 'ubuntu-admin'
description 'Panel de gestion des joueurs (staff) — NUI thémée, gated par permissions ace : modération, économie, jobs, téléportation, annonces'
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
    '@oxmysql/lib/MySQL.lua',
    'server.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies {
    'qb-core',
    'oxmysql',
}

lua54 'yes'
