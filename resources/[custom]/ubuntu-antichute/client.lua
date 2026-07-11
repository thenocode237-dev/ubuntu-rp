-- Ubuntu RP — anti-chute au spawn
-- ---------------------------------------------------------------------------
-- Symptome corrige :
--   Au demarrage, le personnage tombe / reste au sol, parfois "blesse - appelez
--   les secours" puis reveil sur un lit d'hopital, ou chute libre jusque dans les
--   egouts.
--
-- Cause :
--   qb-spawn / qb-multicharacter placent le joueur avec SetEntityCoords PUIS le
--   degelent (FreezeEntityPosition false) AVANT que la collision de la map ne soit
--   streamee autour de lui. Le ped tombe donc a travers le monde (egouts / vide),
--   encaisse d'enormes degats de chute -> qb-ambulancejob le passe en blesse/mort
--   -> reveil a l'hopital. Les trois symptomes ont cette meme origine.
--
-- Correctif :
--   A chaque chargement du joueur (nouveau perso, reconnexion, reanimation SAMU),
--   on RE-gele le ped et on force le chargement de la collision autour de son point
--   de spawn ; on ne le relache que lorsque la collision est prete (garde-fou 15 s).
--   On re-affirme le gel a chaque tick pour gagner la course contre le
--   FreezeEntityPosition(false) de qb-spawn/qb-multicharacter (aucun fichier upstream
--   n'est modifie -> survit a un re-pin des ressources).
-- ---------------------------------------------------------------------------

local groundingInProgress = false

local function groundPlayerSafely()
    if groundingInProgress then return end
    groundingInProgress = true

    CreateThread(function()
        local ped = PlayerPedId()
        local timeout = GetGameTimer() + 15000 -- garde-fou : 15 s maximum

        while GetGameTimer() < timeout do
            ped = PlayerPedId()
            local coords = GetEntityCoords(ped)

            -- Maintient le ped en place et demande la collision autour du spawn.
            FreezeEntityPosition(ped, true)
            RequestCollisionAtCoord(coords.x, coords.y, coords.z)

            if HasCollisionLoadedAroundEntity(ped) then
                break
            end

            Wait(0)
        end

        -- Collision prete (ou garde-fou atteint) : on relache le joueur.
        FreezeEntityPosition(PlayerPedId(), false)
        groundingInProgress = false
    end)
end

-- Declenche a chaque fois que QBCore charge/relance le joueur.
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    groundPlayerSafely()
end)
