Config = {}

-- =============================================================================
-- ubuntu-interface — interface joueur : menu principal (F1), habillage du
-- menu pause et carte des points d'intérêt (blips).
-- Tout est data-driven : ajouter une entrée de menu ou un point de carte se
-- fait ici, sans toucher au client.lua.
-- =============================================================================

-- --- Menu principal (touche F1) ---------------------------------------------
-- Ouvert par la commande `menuprincipal`, mappée par défaut sur F1 (le joueur
-- peut la réassigner dans Paramètres > Touches). Chaque entrée déclenche soit
-- une commande existante (`command`), soit un point de repère (`type=locations`),
-- soit l'aide (`type=help`). `staffOnly` masque l'entrée aux joueurs non-staff.
Config.MainMenu = {
    command = 'menuprincipal',
    key = 'F1',
    title = 'UBUNTU RP',
    subtitle = 'Menu principal',
    items = {
        { label = 'Boutique premium',  description = 'Points Kubi : cosmétiques, véhicules, VIP', icon = 'fa-solid fa-gift',        command = 'boutique' },
        { label = 'Mobile Money (MoMo)', description = 'Solde, transfert, dépôt/retrait',          icon = 'fa-solid fa-mobile-screen', command = 'momo' },
        { label = 'Téléphone',          description = 'Ouvrir le téléphone',                       icon = 'fa-solid fa-phone',        command = 'phone' },
        { label = 'Se repérer en ville', description = 'Placer un repère vers un lieu clé',        icon = 'fa-solid fa-map-location-dot', type = 'locations' },
        { label = 'Aide & commandes',   description = 'Liste des commandes utiles',                icon = 'fa-solid fa-circle-question', type = 'help' },
        { label = 'Panel Admin',        description = 'Gestion des joueurs (staff)',               icon = 'fa-solid fa-shield-halved', command = 'admin', staffOnly = true },
    },
}

-- Lignes d'aide affichées par l'entrée « Aide & commandes ».
Config.HelpLines = {
    '/boutique — boutique premium (Kubi)',
    '/momo — mobile money (solde, transfert, dépôt/retrait)',
    'F1 — ce menu principal · F6 — panel staff',
    'F10 — carte/HUD (réglages) · Échap — menu pause',
    'E — interagir avec un commerce/PNJ de proximité',
}

-- --- Habillage du menu pause (Échap) ----------------------------------------
-- Remplace le libellé de l'onglet du menu pause par l'identité du serveur.
Config.PauseMenu = {
    enabled = true,
    title = 'UBUNTU RP',
}

-- --- Carte : points d'intérêt (blips) ---------------------------------------
-- Ces blips constituent la carte « officielle » du serveur (institutions,
-- commerces, jobs, quartiers de Douala). Ils s'ajoutent à ceux que créent
-- déjà certaines ressources (magasins, banques, boutique premium, MoMo…).
-- `menu = true` fait apparaître le lieu dans le sous-menu « Se repérer » (F1).
-- Réf. sprites/couleurs : https://docs.fivem.net/docs/game-references/blips/
Config.ShowBlips = true
Config.Blips = {
    -- === Services publics ===
    { label = 'Police Nationale',      sprite = 60,  color = 29, scale = 0.9, coords = vector3(428.3, -984.2, 30.7),   menu = true },
    { label = 'Hôpital / SAMU',        sprite = 61,  color = 1,  scale = 0.9, coords = vector3(298.6, -584.4, 43.3),   menu = true },
    { label = 'Mairie de Douala',      sprite = 419, color = 0,  scale = 0.8, coords = vector3(-545.0, -204.0, 38.2),  menu = true },
    { label = 'HYSACAM (propreté)',    sprite = 318, color = 25, scale = 0.8, coords = vector3(-322.4, -1546.0, 26.5), menu = true },

    -- === Banques ===
    { label = 'Banque',                sprite = 108, color = 2,  scale = 0.8, coords = vector3(149.9, -1040.0, 29.4),  menu = true },
    { label = 'Banque (centre)',       sprite = 108, color = 2,  scale = 0.8, coords = vector3(235.0, 216.0, 106.3) },

    -- === Automobile ===
    { label = 'CFAO Motors (concession)', sprite = 326, color = 3,  scale = 0.8, coords = vector3(-56.7, -1096.6, 26.4), menu = true },
    { label = 'Garage / Mécano',       sprite = 446, color = 47, scale = 0.8, coords = vector3(-337.0, -136.0, 39.0),  menu = true },
    { label = 'Bendskin (moto-taxi)',  sprite = 198, color = 5,  scale = 0.8, coords = vector3(895.0, -179.0, 74.7),   menu = true },

    -- === Commerces & marchés ===
    { label = 'Supermarché DOVV',      sprite = 52,  color = 46, scale = 0.7, coords = vector3(373.5, 325.6, 103.6) },
    { label = 'Supermarché Mahima',    sprite = 52,  color = 46, scale = 0.7, coords = vector3(-3045.0, 585.5, 7.9) },
    { label = 'Supermarché Santa Lucia', sprite = 52, color = 46, scale = 0.7, coords = vector3(1965.0, 3741.5, 32.3) },
    { label = 'Marché Mokolo',         sprite = 52,  color = 5,  scale = 0.8, coords = vector3(199.0, -928.0, 30.7),   menu = true },
    { label = 'Station Tradex',        sprite = 361, color = 46, scale = 0.7, coords = vector3(265.0, -1261.3, 29.3) },
    { label = 'Station Tradex (Nord)', sprite = 361, color = 46, scale = 0.7, coords = vector3(49.4, 2778.8, 58.0) },
}
