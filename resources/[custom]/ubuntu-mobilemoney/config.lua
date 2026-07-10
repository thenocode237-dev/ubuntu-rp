Config = {}

-- Type de monnaie qb-core utilisé comme portefeuille mobile money.
-- Déclaré dans QBCore.Config.Money.MoneyTypes (overrides/qb-core/config.lua).
Config.MoneyType = 'momo'

-- Mobile money à la camerounaise (à la manière de MTN MoMo / Orange Money).
Config.ProviderName = 'MoMo'

-- Frais de transfert entre particuliers (réalistes Afrique centrale : ~1 %).
Config.TransferFeeRate = 0.01 -- 1 % du montant
Config.TransferFeeMin = 25    -- FCFA, frais minimum

-- Distance (en mètres) à un kiosque pour déposer/retirer du liquide.
Config.KioskRadius = 3.0

-- Points MoMo / call-box (dépôt/retrait cash <-> momo), placés devant des
-- commerces de quartier. Les transferts, eux, marchent partout (téléphone).
Config.Kiosks = {
    vector3(29.7, -1346.0, 29.5),     -- Supermarché DOVV (Davis)
    vector3(-52.0, -1752.0, 29.42),   -- Station Tradex (Grove Street)
    vector3(378.0, 327.5, 103.57),    -- Supermarché DOVV (Downtown)
    vector3(-3045.0, 585.5, 7.91),    -- Supermarché Mahima (Great Ocean Hwy)
    vector3(1965.0, 3741.5, 32.34),   -- Supermarché Santa Lucia (Sandy Shores)
    vector3(1734.0, 6415.0, 35.04),   -- Casino Supermarché (Paleto Bay)
    vector3(199.0, -928.0, 30.69),    -- Marché Mokolo (Legion Square)
}

-- Blip des points MoMo sur la carte.
Config.Blip = {
    sprite = 500, -- icône boutique
    color = 46,   -- jaune-orange (couleurs mobile money)
    scale = 0.65,
}
