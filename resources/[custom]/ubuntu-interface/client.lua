local QBCore = exports['qb-core']:GetCoreObject()

local isStaff = false
local blips = {}

-- =============================================================================
-- 1) Habillage du menu pause (Échap) : remplace le libellé de l'onglet en ligne
--    par l'identité du serveur. À réappliquer après chaque (re)chargement.
-- =============================================================================
local function brandPauseMenu()
    if not Config.PauseMenu.enabled then return end
    AddTextEntry('FE_THDR_GTAO', Config.PauseMenu.title)
end

-- =============================================================================
-- 2) Carte : place les points d'intérêt du serveur (blips permanents).
-- =============================================================================
local function createBlips()
    if not Config.ShowBlips then return end
    for _, b in ipairs(Config.Blips) do
        local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
        SetBlipSprite(blip, b.sprite)
        SetBlipColour(blip, b.color)
        SetBlipScale(blip, b.scale or 0.8)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(b.label)
        EndTextCommandSetBlipName(blip)
        blips[#blips + 1] = blip
    end
end

-- =============================================================================
-- 3) Menu principal (F1) — construit avec qb-menu, data-driven depuis config.
-- =============================================================================

-- Sous-menu « Se repérer » : chaque lieu pose un waypoint sur la carte.
local function openLocationsMenu()
    local menu = {
        { header = Lang:t('menu.locations'), txt = Lang:t('menu.locations_hint'), isMenuHeader = true },
    }
    for _, b in ipairs(Config.Blips) do
        if b.menu then
            menu[#menu + 1] = {
                header = b.label,
                icon = 'fa-solid fa-location-dot',
                params = { event = 'ubuntu-interface:client:setWaypoint', args = { coords = b.coords, label = b.label } },
            }
        end
    end
    menu[#menu + 1] = { header = Lang:t('menu.back'), icon = 'fa-solid fa-arrow-left', params = { event = 'ubuntu-interface:client:openMain' } }
    exports['qb-menu']:openMenu(menu)
end

local function openMainMenu()
    local menu = {
        { header = Config.MainMenu.title, txt = Config.MainMenu.subtitle, icon = 'fa-solid fa-house', isMenuHeader = true },
    }
    for _, item in ipairs(Config.MainMenu.items) do
        if not (item.staffOnly and not isStaff) then
            local params
            if item.type == 'locations' then
                params = { event = 'ubuntu-interface:client:openLocations' }
            elseif item.type == 'help' then
                params = { event = 'ubuntu-interface:client:showHelp' }
            elseif item.command then
                params = { isCommand = item.command }
            end
            menu[#menu + 1] = {
                header = item.label,
                txt = item.description,
                icon = item.icon,
                params = params,
            }
        end
    end
    exports['qb-menu']:openMenu(menu)
end

RegisterNetEvent('ubuntu-interface:client:openMain', openMainMenu)
RegisterNetEvent('ubuntu-interface:client:openLocations', openLocationsMenu)

RegisterNetEvent('ubuntu-interface:client:setWaypoint', function(data)
    if not data or not data.coords then return end
    SetNewWaypoint(data.coords.x, data.coords.y)
    QBCore.Functions.Notify(Lang:t('menu.waypoint_set', { label = data.label }), 'primary')
end)

RegisterNetEvent('ubuntu-interface:client:showHelp', function()
    for _, line in ipairs(Config.HelpLines) do
        TriggerEvent('chat:addMessage', { color = { 22, 160, 133 }, multiline = false, args = { 'AIDE', line } })
    end
    QBCore.Functions.Notify(Lang:t('menu.help_sent'), 'primary')
end)

RegisterCommand(Config.MainMenu.command, function() openMainMenu() end, false)
RegisterKeyMapping(Config.MainMenu.command, 'Ouvrir le menu principal', 'keyboard', Config.MainMenu.key)

-- =============================================================================
-- Initialisation (au chargement du joueur + au (re)démarrage de la ressource).
-- =============================================================================
local function init()
    brandPauseMenu()
    -- Statut staff (pour afficher l'entrée « Panel Admin ») — validé côté serveur.
    QBCore.Functions.TriggerCallback('ubuntu-interface:server:isStaff', function(staff)
        isStaff = staff == true
    end)
end

AddEventHandler('QBCore:Client:OnPlayerLoaded', init)

CreateThread(function()
    Wait(1500)
    brandPauseMenu()
    createBlips()
    if LocalPlayer.state.isLoggedIn then init() end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, blip in ipairs(blips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
end)
