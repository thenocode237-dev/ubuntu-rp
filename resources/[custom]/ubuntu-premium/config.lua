Config = {}

-- Type de monnaie qb-core servant de points premium « Kubi ».
-- Déclaré dans QBCore.Config.Money.MoneyTypes (overrides/qb-core/config.lua).
-- NON pay-to-win : la boutique ne vend que du cosmétique / confort.
Config.MoneyType = 'kubi'
Config.CurrencyName = 'Kubi'

-- Groupes ace autorisés à créditer des Kubi (/addkubi) — simule un don Tebex.
Config.AdminGroups = { 'god', 'admin' }

-- Emplacement de la boutique VIP (PNJ + blip + marqueur). Centre-ville (Legion Square).
Config.Shop = {
    coords = vector4(-46.68, -1758.2, 29.42, 320.0), -- devant un commerce de quartier
    ped = 's_m_m_autoshop_01',
    blip = { sprite = 617, color = 2, scale = 0.8 }, -- cadeau, vert
    markerColor = { r = 183, g = 21, b = 64 },       -- accent #b71540
}

-- Modèles d'apparence freemode (les tenues cosmétiques sont insérées dans la
-- garde-robe du joueur — player_outfits — pour le modèle qu'il utilise déjà).
-- Chaque « outfit » décrit les composants vêtements (item = drawable, texture).
-- Composants standards qb-clothing : t-shirt, arms, pants, shoes, torso2, vest,
-- bag, mask, hair, decals, accessory.
local function outfit(components)
    local base = {
        ['mask']      = { item = 0, texture = 0 },
        ['hair']      = { item = 0, texture = 0 },
        ['arms']      = { item = 0, texture = 0 },
        ['t-shirt']   = { item = 0, texture = 0 },
        ['torso2']    = { item = 0, texture = 0 },
        ['vest']      = { item = 0, texture = 0 },
        ['decals']    = { item = 0, texture = 0 },
        ['bag']       = { item = 0, texture = 0 },
        ['pants']     = { item = 0, texture = 0 },
        ['shoes']     = { item = 0, texture = 0 },
        ['accessory'] = { item = 0, texture = 0 },
    }
    for k, v in pairs(components) do base[k] = v end
    return base
end

-- ---------------------------------------------------------------------------
-- Catalogue premium (SOURCE DE VÉRITÉ SERVEUR). Le client ne connaît jamais
-- les coûts ni les effets : seul l'`id` voyage. Coûts exprimés en Kubi.
-- category ∈ starter | cosmetic | vehicle | rank | perk
-- type     ∈ bundle | cosmetic | vehicle | rank | perk
-- oneTime = true  -> achat unique (possession vérifiée côté serveur)
-- ---------------------------------------------------------------------------
Config.Catalog = {
    -- === Starter packs (seed) : un moyen de transport + une tenue distincte ===
    {
        id = 'starter_urban', category = 'starter', type = 'bundle', oneTime = true,
        label = 'Starter Pack — Urban', cost = 1500,
        description = 'Scooter de ville + tenue streetwear (hoodie, jean, baskets).',
        payload = {
            vehicle = { model = 'faggio', garage = 'motelgarage' },
            outfit = { name = 'Urban', skin = outfit({
                ['t-shirt'] = { item = 15, texture = 0 },
                ['torso2']  = { item = 245, texture = 2 }, -- hoodie
                ['arms']    = { item = 30, texture = 0 },
                ['pants']   = { item = 24, texture = 0 },  -- jean
                ['shoes']   = { item = 21, texture = 0 },  -- baskets
            }) },
        },
    },
    {
        id = 'starter_corporate', category = 'starter', type = 'bundle', oneTime = true,
        label = 'Starter Pack — Corporate', cost = 2500,
        description = 'Berline sobre + tenue business (costume, chemise, chaussures de ville).',
        payload = {
            vehicle = { model = 'asea', garage = 'motelgarage' },
            outfit = { name = 'Corporate', skin = outfit({
                ['t-shirt'] = { item = 31, texture = 0 },
                ['torso2']  = { item = 26, texture = 0 },  -- veste costume
                ['arms']    = { item = 0, texture = 0 },
                ['pants']   = { item = 10, texture = 0 },  -- pantalon costume
                ['shoes']   = { item = 10, texture = 0 },  -- chaussures de ville
            }) },
        },
    },
    {
        id = 'starter_young', category = 'starter', type = 'bundle', oneTime = true,
        label = 'Starter Pack — Young', cost = 1500,
        description = 'Quad coloré + tenue jeune décontractée (t-shirt, sneakers, casquette).',
        payload = {
            vehicle = { model = 'blazer', garage = 'motelgarage' },
            outfit = { name = 'Young', skin = outfit({
                ['t-shirt'] = { item = 15, texture = 0 },
                ['torso2']  = { item = 4, texture = 3 },   -- t-shirt coloré
                ['arms']    = { item = 41, texture = 0 },
                ['pants']   = { item = 4, texture = 5 },
                ['shoes']   = { item = 25, texture = 0 },  -- sneakers
                ['hair']    = { item = 10, texture = 0 },
            }) },
        },
    },

    -- === Cosmétiques (tenues exclusives) ===
    {
        id = 'cosmetic_savane', category = 'cosmetic', type = 'cosmetic', oneTime = true,
        label = 'Tenue Savane (exclusive)', cost = 1200,
        description = 'Tenue traditionnelle exclusive aux donateurs.',
        payload = { outfit = { name = 'Savane', skin = outfit({
            ['torso2'] = { item = 6, texture = 1 },
            ['pants']  = { item = 6, texture = 1 },
            ['shoes']  = { item = 20, texture = 0 },
        }) } },
    },

    -- === Véhicules cosmétiques (déco, sans avantage de performance) ===
    {
        id = 'vehicle_classic', category = 'vehicle', type = 'vehicle', oneTime = true,
        label = 'Véhicule cosmétique — Classic', cost = 5000,
        description = 'Ancienne cosmétique de collection (aucun bonus de performance).',
        payload = { vehicle = { model = 'btype', garage = 'motelgarage' } },
    },

    -- === Grade donateur VIP (statut, pas de pouvoir gameplay) ===
    {
        id = 'rank_vip', category = 'rank', type = 'rank', oneTime = true,
        label = 'Grade Donateur VIP', cost = 3000,
        description = 'Badge VIP, accès salon Discord donateurs, file prioritaire.',
        payload = { rankId = 'vip', aceGroup = 'vip' },
    },
    {
        id = 'rank_vip_plus', category = 'rank', type = 'rank', oneTime = true,
        label = 'Grade Donateur VIP+', cost = 6000,
        description = 'Tous les avantages VIP + cosmétiques exclusifs VIP+.',
        payload = { rankId = 'vip_plus', aceGroup = 'vip_plus' },
    },

    -- === Confort (slots supplémentaires — pratique, pas du pouvoir) ===
    {
        id = 'perk_char_slot', category = 'perk', type = 'perk', oneTime = true,
        label = 'Slot de personnage supplémentaire', cost = 2000,
        description = 'Un emplacement de personnage en plus (confort).',
        payload = { key = 'extra_char_slots', value = 1 },
    },
    {
        id = 'perk_garage_slot', category = 'perk', type = 'perk', oneTime = true,
        label = 'Slot de garage supplémentaire', cost = 2000,
        description = 'Un emplacement de garage en plus (confort).',
        payload = { key = 'extra_garage_slots', value = 1 },
    },
}

-- Libellés des onglets de la boutique (ordre d'affichage).
Config.Categories = {
    { id = 'starter',  label = 'Starter packs' },
    { id = 'cosmetic', label = 'Cosmétiques' },
    { id = 'vehicle',  label = 'Véhicules' },
    { id = 'rank',     label = 'Grade VIP' },
    { id = 'perk',     label = 'Confort' },
}
