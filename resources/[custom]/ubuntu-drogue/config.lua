Config = {}

-- Monnaie (liquide — l'argent sale ne passe pas par la banque).
Config.MoneyType = 'cash'

-- Métier « Police » pour l'alerte (cf. overrides/qb-core/shared/jobs.lua).
Config.PoliceJob = 'police'

-- Vente aux PNJ.
Config.SellRadius = 2.5      -- distance max à un PNJ acheteur (m)
Config.SellCooldown = 4      -- délai mini entre deux ventes (s) — throttle serveur + client
Config.RefuseChance = 0.15   -- probabilité que le PNJ refuse (0..1)

-- Chaleur (« heat ») : monte à chaque vente, déclenche une alerte Police au seuil.
Config.HeatPerSale = 8       -- gain par vente réussie
Config.HeatThreshold = 100   -- seuil → alerte Police + « lay low »
Config.HeatDecayPerMin = 20  -- décroissance par minute
Config.LayLowCooldown = 180  -- blocage des ventes après une alerte (s)

-- Interaction / rendu (grossiste).
Config.InteractKey = 38      -- E
Config.MarkerRadius = 2.0
Config.DrawDistance = 15.0
Config.MarkerColor = { r = 46, g = 139, b = 87 } -- vert discret
Config.AlertBlipDuration = 60000

-- ---------------------------------------------------------------------------
-- Produits vendables = items DÉJÀ présents dans qb-core/shared/items.lua
-- (aucun nouvel item à déclarer). price = fourchette FCFA (tirée côté serveur).
-- Si un nom d'item diffère sur votre build qb-core, éditez la clé ici.
-- ---------------------------------------------------------------------------
Config.Products = {
    ['joint']       = { label = 'Joint',              price = { min = 150, max = 300 } },
    ['xtcbaggy']    = { label = "Cachet d'ecstasy",   price = { min = 400, max = 700 } },
    ['crack_baggy'] = { label = 'Dose de crack',      price = { min = 500, max = 900 } },
    ['coke_baggy']  = { label = 'Sachet de coke',     price = { min = 800, max = 1400 } },
}

-- ---------------------------------------------------------------------------
-- Quartiers chauds : on ne peut vendre QUE dans une de ces zones (les acheteurs
-- traînent en ville). priceMult = bonus de prix ; heatMult = risque relatif.
-- ---------------------------------------------------------------------------
Config.Zones = {
    { id = 'ndokoti',  label = 'Ndokoti',                  center = vector3(110.0, -1950.0, 21.0),  radius = 90.0,  priceMult = 1.15, heatMult = 1.0 },
    { id = 'bepanda',  label = 'Bépanda',                  center = vector3(-45.0, -1450.0, 32.0),  radius = 90.0,  priceMult = 1.05, heatMult = 0.9 },
    { id = 'bonaberi', label = 'Bonabéri',                 center = vector3(720.0, -2600.0, 22.0),  radius = 110.0, priceMult = 1.25, heatMult = 1.2 },
    { id = 'mokolo',   label = 'Abords du Marché Mokolo',  center = vector3(766.0, -740.0, 26.0),   radius = 80.0,  priceMult = 1.10, heatMult = 1.1 },
}

-- ---------------------------------------------------------------------------
-- Grossiste (approvisionnement) : PNJ + blip discret + marqueur. Vend les baggies
-- moins cher que la revente de rue (la marge = le gameplay).
-- ---------------------------------------------------------------------------
Config.Supplier = {
    label = 'Grossiste — approvisionnement',
    ped = 'g_m_m_armboss_01',
    coords = vector4(-598.0, -1622.0, 33.0, 90.0),
    blip = { sprite = 51, color = 2, scale = 0.7 }, -- discret, vert
    stock = {
        { item = 'joint',       label = 'Joint',            price = 100 },
        { item = 'xtcbaggy',    label = "Cachet d'ecstasy", price = 250 },
        { item = 'crack_baggy', label = 'Dose de crack',    price = 350 },
        { item = 'coke_baggy',  label = 'Sachet de coke',   price = 600 },
    },
}
