local QBCore = exports['qb-core']:GetCoreObject()

-- Location de véhicules — logique serveur-authoritative. Le client n'envoie que
-- l'intention (louer un modèle à un point / restituer une plaque) ; les frais,
-- la caution et sa remise sont validés et appliqués ici.

-- Index des points par id (source de vérité serveur).
local Points = {}
for _, p in ipairs(Config.Points) do Points[p.id] = p end

-- Locations actives, indexées par plaque : { citizenid, deposit, pointId }.
local Rentals = {}

local function formatMoney(amount)
    local s = tostring(math.floor(amount or 0))
    return (s:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^%s+', '')) .. ' FCFA'
end

local function notify(src, key, data, kind)
    TriggerClientEvent('QBCore:Notify', src, Lang:t(key, data), kind or 'primary')
end

-- Plaque unique (même format que qb-vehicleshop / ubuntu-premium).
local function generatePlate()
    return string.upper(QBCore.Shared.RandomStr(3) .. QBCore.Shared.RandomInt(2) .. QBCore.Shared.RandomStr(1) .. QBCore.Shared.RandomInt(2))
end

local function findVehicle(point, model)
    for _, v in ipairs(point.vehicles) do
        if v.model == model then return v end
    end
    return nil
end

-- --- Louer -----------------------------------------------------------------
RegisterNetEvent('ubuntu-location:server:rent', function(pointId, model)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local point = Points[pointId]
    if not point then return end
    local veh = findVehicle(point, model)
    if not veh then return end

    local total = (veh.fee or 0) + (veh.deposit or 0)
    if not player.Functions.RemoveMoney(Config.MoneyType, total, 'ubuntu-location:' .. pointId) then
        return notify(src, 'error.insufficient_funds', { amount = formatMoney(total) }, 'error')
    end

    local plate = generatePlate()
    Rentals[plate] = {
        citizenid = player.PlayerData.citizenid,
        deposit = veh.deposit or 0,
        pointId = pointId,
    }

    -- Table simple (pas de vector4) pour une sérialisation msgpack sans ambiguïté.
    local s = point.spawn
    TriggerClientEvent('ubuntu-location:client:spawnRental', src, {
        model = veh.model,
        spawn = { x = s.x, y = s.y, z = s.z, w = s.w },
        plate = plate,
    })
    notify(src, 'success.rented', {
        label = veh.label,
        fee = formatMoney(veh.fee or 0),
        deposit = formatMoney(veh.deposit or 0),
    }, 'success')
    print(('[ubuntu-location] %s loue %s (%s) à %s'):format(player.PlayerData.citizenid, veh.model, plate, pointId))
end)

-- --- Restituer (rembourse la caution) --------------------------------------
RegisterNetEvent('ubuntu-location:server:return', function(plate)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end
    if type(plate) ~= 'string' then return end

    local rental = Rentals[plate]
    if not rental or rental.citizenid ~= player.PlayerData.citizenid then
        return notify(src, 'error.not_your_rental', nil, 'error')
    end

    player.Functions.AddMoney(Config.MoneyType, rental.deposit, 'ubuntu-location:return:' .. plate)
    Rentals[plate] = nil
    notify(src, 'success.returned', { deposit = formatMoney(rental.deposit) }, 'success')
    print(('[ubuntu-location] %s restitue %s (+%d caution)'):format(player.PlayerData.citizenid, plate, rental.deposit))
end)

-- Nettoyage : si le joueur se déconnecte, on oublie ses locations (la caution
-- reste consommée — incite à restituer avant de quitter).
AddEventHandler('playerDropped', function()
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end
    local cid = player.PlayerData.citizenid
    for plate, rental in pairs(Rentals) do
        if rental.citizenid == cid then Rentals[plate] = nil end
    end
end)
