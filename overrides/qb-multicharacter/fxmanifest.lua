fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'Kakarot'
description 'Allows players to create multiple characters'
version '1.5.0'

-- ⚠️ OVERRIDE Ubuntu RP : l'UI d'origine charge Vuetify/axios depuis des CDN
-- externes → ÉCRAN NOIR à la création de perso si le client ne peut pas les
-- atteindre. On rapatrie ces libs en local (html/vendor/) et on les déclare ici.
-- Garder ce manifest aligné sur le pin qb-multicharacter (772d5eb) si mise à jour.

shared_scripts {
    '@qb-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    '@qb-apartments/config.lua',
    'server.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/reset.css',
    'html/vue.js',
    'html/swal2.js',
    'html/profanity.js',
    'html/translations.js',
    'html/validation.js',
    'html/app.js',
    -- Libs rapatriées en local (Ubuntu RP) : plus de dépendance CDN.
    'html/vendor/vuetify.js',
    'html/vendor/vuetify.min.css',
    'html/vendor/axios.min.js'
}

dependencies {
    'qb-core',
    'qb-spawn'
}
