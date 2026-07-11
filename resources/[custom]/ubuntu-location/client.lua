local QBCore = exports['qb-core']:GetCoreObject()

local peds = {}
local rentedPlates = {} -- { [plate] = true } : locations en cours pour ce joueur

local function formatMoney(amount)
    local s = tostring(math.floor(amount or 0))
    return (s:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^%s+', '')) .. ' FCFA'
end

local function normalizePlate(plate)
    return (plate or ''):gsub('%s+', ''):upper()
end

-- --- Menu de location -------------------------------------------------------

local function hasActiveRental()
    return next(rentedPlates) ~= nil
end

local function openMenu(point)
    local menu = {
        { header = point.label, icon = 'fas fa-key', isMenuHeader = true },
    }
    for _, v in ipairs(point.vehicles) do
        menu[#menu + 1] = {
            header = v.label,
            txt = Lang:t('menu.price', { fee = formatMoney(v.fee), deposit = formatMoney(v.deposit) }),
            icon = 'fas fa-motorcycle',
            params = {
                event = 'ubuntu-location:client:confirmRent',
                args = { pointId = point.id, model = v.model },
            },
        }
    end
    if hasActiveRental() then
        menu[#menu + 1] = {
            header = Lang:t('menu.return'),
            txt = Lang:t('menu.return_desc'),
            icon = 'fas fa-undo',
            params = { event = 'ubuntu-location:client:returnVehicle' },
        }
    end
    menu[#menu + 1] = { header = Lang:t('menu.close'), icon = 'fas fa-times', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

RegisterNetEvent('ubuntu-location:client:confirmRent', function(data)
    if data and data.pointId and data.model then
        TriggerServerEvent('ubuntu-location:server:rent', data.pointId, data.model)
    end
end)

-- --- Apparition du véhicule loué (piloté par le serveur après débit) --------

RegisterNetEvent('ubuntu-location:client:spawnRental', function(data)
    if not data or not data.model then return end
    local model = GetHashKey(data.model)
    RequestModel(model)
    local timeout = 0
    while not HasModelLoaded(model) and timeout < 100 do Wait(50); timeout = timeout + 1 end
    if not HasModelLoaded(model) then
        return QBCore.Functions.Notify(Lang:t('error.spawn_failed'), 'error')
    end

    local s = data.spawn
    local veh = CreateVehicle(model, s.x, s.y, s.z, s.w, true, false)
    while not DoesEntityExist(veh) do Wait(10) end
    SetVehicleNumberPlateText(veh, data.plate)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleHasBeenOwnedByPlayer(veh, true)
    SetVehicleFuelLevel(veh, 100.0)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleEngineOn(veh, true, true, false)
    SetPedIntoVehicle(PlayerPedId(), veh, -1)
    SetModelAsNoLongerNeeded(model)

    -- Clés (qb-vehiclekeys) : le loueur peut conduire/verrouiller.
    TriggerEvent('vehiclekeys:client:SetOwner', normalizePlate(data.plate))
    rentedPlates[normalizePlate(data.plate)] = true
end)

-- --- Restitution : trouve un véhicule loué proche, le supprime, rembourse ---

RegisterNetEvent('ubuntu-location:client:returnVehicle', function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        if DoesEntityExist(veh) then
            local plate = normalizePlate(GetVehicleNumberPlateText(veh))
            if rentedPlates[plate] and #(coords - GetEntityCoords(veh)) < 30.0 then
                rentedPlates[plate] = nil
                if IsPedInVehicle(ped, veh, false) then
                    TaskLeaveVehicle(ped, veh, 0)
                    Wait(800)
                end
                SetEntityAsMissionEntity(veh, true, true)
                DeleteVehicle(veh)
                TriggerServerEvent('ubuntu-location:server:return', plate)
                return
            end
        end
    end
    QBCore.Functions.Notify(Lang:t('error.no_vehicle_nearby'), 'error')
end)

-- --- Blips, PNJ et interaction de proximité --------------------------------

CreateThread(function()
    for _, point in ipairs(Config.Points) do
        local blip = AddBlipForCoord(point.coords.x, point.coords.y, point.coords.z)
        SetBlipSprite(blip, point.blip.sprite)
        SetBlipColour(blip, point.blip.color)
        SetBlipScale(blip, point.blip.scale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(point.label)
        EndTextCommandSetBlipName(blip)

        local model = GetHashKey(point.ped)
        RequestModel(model)
        local t = 0
        while not HasModelLoaded(model) and t < 100 do Wait(50); t = t + 1 end
        if HasModelLoaded(model) then
            local ped = CreatePed(4, model, point.coords.x, point.coords.y, point.coords.z - 1.0, point.coords.w, false, true)
            FreezeEntityPosition(ped, true)
            SetEntityInvincible(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)
            SetModelAsNoLongerNeeded(model)
            peds[#peds + 1] = ped
        end
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        local coords = GetEntityCoords(PlayerPedId())
        for _, point in ipairs(Config.Points) do
            local pv = vector3(point.coords.x, point.coords.y, point.coords.z)
            local dist = #(coords - pv)
            if dist < Config.DrawDistance then
                sleep = 0
                local c = Config.MarkerColor
                DrawMarker(1, pv.x, pv.y, pv.z - 0.98, 0, 0, 0, 0, 0, 0, 1.2, 1.2, 0.5, c.r, c.g, c.b, 120, false, false, 2, false)
                if dist < Config.MarkerRadius then
                    QBCore.Functions.DrawText3D(pv.x, pv.y, pv.z, Lang:t('misc.open_prompt'))
                    if IsControlJustReleased(0, Config.InteractKey) then
                        openMenu(point)
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, ped in ipairs(peds) do
        if DoesEntityExist(ped) then DeleteEntity(ped) end
    end
end)
