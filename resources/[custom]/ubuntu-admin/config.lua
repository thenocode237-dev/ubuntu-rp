Config = {}

-- Groupes ace autorisés à ouvrir le panel et exécuter les actions.
-- Cohérent avec QBCore.Config.Server.Permissions = { 'god', 'admin', 'mod' }.
Config.AllowedGroups = { 'god', 'admin', 'mod' }

-- Commande + keybind d'ouverture (le joueur peut réassigner la touche).
Config.OpenCommand = 'admin'
Config.DefaultKey = 'F6'

-- Montants d'annonce / durée de ban par défaut.
Config.DefaultBanDays = 1

-- Types d'argent modifiables depuis le panel (doivent exister dans qb-core).
Config.MoneyTypes = { 'cash', 'bank', 'momo', 'kubi' }

-- Envoi des logs d'action staff vers Discord (convar `discord_webhook`,
-- déjà présente dans config/server.cfg.template). Vide = désactivé.
Config.DiscordWebhookConvar = 'discord_webhook'
Config.DiscordBotName = 'Ubuntu RP — Admin'
