local QBCore = exports['qb-core']:GetCoreObject()

-- Groupes ace considérés comme staff (affiche l'entrée « Panel Admin » du menu).
-- L'ouverture réelle du panel reste re-validée par ubuntu-admin côté serveur.
local StaffGroups = { 'god', 'admin', 'mod' }

-- Indique au client si le joueur est staff — jamais de confiance au client :
-- la permission est vérifiée ici via qb-core.
QBCore.Functions.CreateCallback('ubuntu-interface:server:isStaff', function(source, cb)
    for _, group in ipairs(StaffGroups) do
        if QBCore.Functions.HasPermission(source, group) then
            return cb(true)
        end
    end
    cb(false)
end)
