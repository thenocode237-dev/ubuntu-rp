local QBCore = exports['qb-core']:GetCoreObject()

local busy = false -- un seul braquage à la fois côté client

-- Le joueur tient-il une arme (braquage à main armée) ?
local function weaponDrawn()
    return GetSelectedPedWeapon(PlayerPedId()) ~= GetHashKey('WEAPON_UNARMED')
end

local function findTarget(id)
    for _, t in ipairs(Config.Targets) do
        if t.id == id then return t end
    end
    return nil
end

-- --- Intention de démarrage (validée côté serveur) --------------------------
local function attemptStart(target)
    if busy then return end
    if target.needWeapon and not weaponDrawn() then
        return QBCore.Functions.Notify(Lang:t('error.need_weapon'), 'error')
    end
    TriggerServerEvent('ubuntu-braquages:server:start', target.id)
end

-- --- Barre de progression du braquage (pilotée par le serveur) --------------
RegisterNetEvent('ubuntu-braquages:client:begin', function(data)
    if busy or not data or not data.targetId then return end
    local target = findTarget(data.targetId)
    if not target then return end
    busy = true

    QBCore.Functions.Notify(Lang:t('info.started', { label = target.label }), 'primary')

    QBCore.Functions.Progressbar('ubuntu_braquage_' .. target.id, Lang:t('progress.' .. target.type), data.duration, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = 'mp_common',
        anim = 'givetake1_a',
        flags = 49,
    }, {}, {}, function() -- terminé
        ClearPedTasks(PlayerPedId())
        busy = false
        TriggerServerEvent('ubuntu-braquages:server:finish', target.id)
    end, function() -- annulé
        ClearPedTasks(PlayerPedId())
        busy = false
        TriggerServerEvent('ubuntu-braquages:server:cancel', target.id)
        QBCore.Functions.Notify(Lang:t('error.cancelled'), 'error')
    end)
end)

-- --- Alerte Police : blip clignotant temporaire -----------------------------
RegisterNetEvent('ubuntu-braquages:client:alert', function(data)
    if not data or not data.coords then return end
    local blip = AddBlipForCoord(data.coords.x, data.coords.y, data.coords.z)
    SetBlipSprite(blip, 161)          -- braquage
    SetBlipColour(blip, 1)            -- rouge
    SetBlipScale(blip, 1.2)
    SetBlipAsShortRange(blip, false)
    SetBlipFlashes(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(Lang:t('alert.blip'))
    EndTextCommandSetBlipName(blip)
    SetTimeout(Config.AlertBlipDuration, function()
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end)
end)

-- --- Interaction de proximité (marqueur + prompt E) -------------------------
CreateThread(function()
    while true do
        local sleep = 1000
        local coords = GetEntityCoords(PlayerPedId())
        for _, target in ipairs(Config.Targets) do
            local tc = vector3(target.coords.x, target.coords.y, target.coords.z)
            local dist = #(coords - tc)
            if dist < Config.DrawDistance then
                sleep = 0
                local c = Config.MarkerColor
                DrawMarker(1, tc.x, tc.y, tc.z - 0.98, 0, 0, 0, 0, 0, 0, 1.0, 1.0, 0.5, c.r, c.g, c.b, 120, false, false, 2, false)
                if dist < Config.MarkerRadius and not busy then
                    QBCore.Functions.DrawText3D(tc.x, tc.y, tc.z, Lang:t('misc.prompt', { label = target.label }))
                    if IsControlJustReleased(0, Config.InteractKey) then
                        attemptStart(target)
                    end
                end
            end
        end
        Wait(sleep)
    end
end)
