-- UBUNTU-RP override de qb-core/config.lua (voir overrides/ à la racine du
-- projet) : thème Cameroun / Afrique centrale. Économie en franc CFA (montants
-- entiers), type de monnaie supplémentaire « momo » (mobile money à la MTN
-- MoMo / Orange Money, ressource ubuntu-mobilemoney).
-- Basé sur l'amont épinglé dans scripts/install-resources.sh.
QBCore = {}
QBCore.Config = {}

QBCore.Config.MaxPlayers = GetConvarInt('sv_maxclients', 48) -- Gets max players from config file, default 48
QBCore.Config.DefaultSpawn = vector4(-1035.71, -2731.87, 12.86, 0.0)
QBCore.Config.UpdateInterval = 5                             -- how often to update player data in minutes
QBCore.Config.StatusInterval = 5000                          -- how often to check hunger/thirst status in milliseconds

QBCore.Config.Money = {}
-- Argent de départ (FCFA, entiers) : liquide, compte bancaire, mobile money.
-- « momo » = portefeuille mobile money (type Orange Money / Wave), géré par la
-- ressource ubuntu-mobilemoney.
-- « kubi » = points premium « Kubi » (monnaie spéciale de dons, hors économie RP),
-- gérée par la ressource ubuntu-premium (boutique VIP). Créditée par un admin
-- (/addkubi), dépensée dans la boutique. NON pay-to-win : cosmétiques uniquement.
-- Une fois un type d'argent ajouté, ne JAMAIS le retirer de la base !
QBCore.Config.Money.MoneyTypes = { cash = 25000, bank = 75000, momo = 10000, kubi = 0, crypto = 0 }
QBCore.Config.Money.DontAllowMinus = { 'cash', 'momo', 'kubi', 'crypto' } -- Money that is not allowed going in minus
QBCore.Config.Money.MinusLimit = -75000                           -- The maximum amount you can be negative
QBCore.Config.Money.PayCheckTimeOut = 10                          -- The time in minutes that it will give the paycheck
QBCore.Config.Money.PayCheckSociety = false                       -- If true paycheck will come from the society account that the player is employed at, requires qb-management

QBCore.Config.Player = {}
QBCore.Config.Player.HungerRate = 4.2 -- Rate at which hunger goes down.
QBCore.Config.Player.ThirstRate = 3.8 -- Rate at which thirst goes down.
QBCore.Config.Player.Bloodtypes = {
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
}

QBCore.Config.Player.PlayerDefaults = {
    citizenid = function() return QBCore.Player.CreateCitizenId() end,
    cid = 1,
    money = function()
        local moneyDefaults = {}
        for moneytype, startamount in pairs(QBCore.Config.Money.MoneyTypes) do
            moneyDefaults[moneytype] = startamount
        end
        return moneyDefaults
    end,
    optin = true,
    charinfo = {
        firstname = 'Prénom',
        lastname = 'Nom',
        birthdate = '00-00-0000',
        gender = 0,
        nationality = 'Camerounaise',
        phone = function() return QBCore.Functions.CreatePhoneNumber() end,
        account = function() return QBCore.Functions.CreateAccountNumber() end
    },
    job = {
        name = 'unemployed',
        label = 'Sans emploi',
        payment = 400,
        type = 'none',
        onduty = false,
        isboss = false,
        grade = {
            name = 'Débrouillard',
            level = 0
        }
    },
    gang = {
        name = 'none',
        label = 'Aucune affiliation',
        isboss = false,
        grade = {
            name = 'none',
            level = 0
        }
    },
    metadata = {
        hunger = 100,
        thirst = 100,
        stress = 0,
        isdead = false,
        inlaststand = false,
        armor = 0,
        ishandcuffed = false,
        tracker = false,
        injail = 0,
        jailitems = {},
        status = {},
        phone = {},
        rep = {},
        currentapartment = nil,
        callsign = 'NO CALLSIGN',
        bloodtype = function() return QBCore.Config.Player.Bloodtypes[math.random(1, #QBCore.Config.Player.Bloodtypes)] end,
        fingerprint = function() return QBCore.Player.CreateFingerId() end,
        walletid = function() return QBCore.Player.CreateWalletId() end,
        criminalrecord = {
            hasRecord = false,
            date = nil
        },
        licences = {
            driver = true,
            business = false,
            weapon = false
        },
        inside = {
            house = nil,
            apartment = {
                apartmentType = nil,
                apartmentId = nil,
            }
        },
        phonedata = {
            SerialNumber = function() return QBCore.Player.CreateSerialNumber() end,
            InstalledApps = {}
        }
    },
    position = QBCore.Config.DefaultSpawn,
    items = {},
}

QBCore.Config.Server = {}                                    -- General server config
QBCore.Config.Server.Closed = false                          -- Set server closed (no one can join except people with ace permission 'qbadmin.join')
QBCore.Config.Server.ClosedReason = 'Serveur fermé'          -- Reason message to display when people can't join the server
QBCore.Config.Server.Uptime = 0                              -- Time the server has been up.
QBCore.Config.Server.Whitelist = false                       -- Enable or disable whitelist on the server
QBCore.Config.Server.WhitelistPermission = 'admin'           -- Permission that's able to enter the server when the whitelist is on
QBCore.Config.Server.PVP = true                              -- Enable or disable pvp on the server (Ability to shoot other players)
QBCore.Config.Server.Discord = ''                            -- Discord invite link
QBCore.Config.Server.CheckDuplicateLicense = true            -- Check for duplicate rockstar license on join
QBCore.Config.Server.Permissions = { 'god', 'admin', 'mod' } -- Add as many groups as you want here after creating them in your server.cfg

QBCore.Config.Commands = {}                                  -- Command Configuration
QBCore.Config.Commands.OOCColor = { 255, 151, 133 }          -- RGB color code for the OOC command

QBCore.Config.Notify = {}

QBCore.Config.Notify.NotificationStyling = {
    group = false,      -- Allow notifications to stack with a badge instead of repeating
    position = 'right', -- top-left | top-right | bottom-left | bottom-right | top | bottom | left | right | center
    progress = true     -- Display Progress Bar
}

-- These are how you define different notification variants
-- The "color" key is background of the notification
-- The "icon" key is the css-icon code, this project uses `Material Icons` & `Font Awesome`
QBCore.Config.Notify.VariantDefinitions = {
    success = {
        classes = 'success',
        icon = 'check_circle'
    },
    primary = {
        classes = 'primary',
        icon = 'notifications'
    },
    warning = {
        classes = 'warning',
        icon = 'warning'
    },
    error = {
        classes = 'error',
        icon = 'error'
    },
    police = {
        classes = 'police',
        icon = 'local_police'
    },
    ambulance = {
        classes = 'ambulance',
        icon = 'fas fa-ambulance'
    }
}
