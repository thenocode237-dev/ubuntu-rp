local QBCore = exports['qb-core']:GetCoreObject()

-- Vente de drogue de rue — logique serveur-authoritative. Le client n'envoie que
-- l'intention de deal (dans une zone) ou d'achat (au grossiste) ; la possession de
-- l'item, le prix, la chaleur et l'alerte Police sont validés et appliqués ICI.

local Zones = {}
for _, z in ipairs(Config.Zones) do Zones[z.id] = z end

local heat = {}     -- [citizenid] = chaleur cumulée
local lastSale = {} -- [citizenid] = os.time() de la dernière vente (throttle)
local layLow = {}   -- [citizenid] = os.time() d'expiration du blocage

local function formatMoney(amount)
    local s = tostring(math.floor(amount or 0))
    return (s:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^%s+', '')) .. ' FCFA'
end

local function notify(src, key, data, kind)
    TriggerClientEvent('QBCore:Notify', src, Lang:t(key, data), kind or 'primary')
end

local function onDutyPolice()
    local list = {}
    for _, p in pairs(QBCore.Functions.GetQBPlayers()) do
        local job = p.PlayerData.job
        if job and job.name == Config.PoliceJob and job.onduty then
            list[#list + 1] = p.PlayerData.source
        end
    end
    return list
end

-- Décroissance de la chaleur (toutes les minutes).
CreateThread(function()
    while true do
        Wait(60000)
        for cid, h in pairs(heat) do
            local nh = h - Config.HeatDecayPerMin
            if nh <= 0 then heat[cid] = nil else heat[cid] = nh end
        end
    end
end)

-- Alerte Police + « lay low » quand la chaleur dépasse le seuil.
local function checkHeat(cid, coords, zone)
    if (heat[cid] or 0) < Config.HeatThreshold then return end
    heat[cid] = nil
    layLow[cid] = os.time() + Config.LayLowCooldown
    local cops = onDutyPolice()
    for _, csrc in ipairs(cops) do
        TriggerClientEvent('QBCore:Notify', csrc, Lang:t('alert.dealing', { zone = zone.label }), 'error')
        TriggerClientEvent('ubuntu-drogue:client:alert', csrc, { coords = { x = coords.x, y = coords.y, z = coords.z } })
    end
end

-- --- Vendre à un PNJ (dans une zone) ----------------------------------------
RegisterNetEvent('ubuntu-drogue:server:sell', function(zoneId)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end
    local cid = player.PlayerData.citizenid
    local now = os.time()

    if layLow[cid] and layLow[cid] > now then
        return notify(src, 'error.lay_low', { mins = math.ceil((layLow[cid] - now) / 60) }, 'error')
    end
    if lastSale[cid] and (now - lastSale[cid]) < Config.SellCooldown then
        return -- throttle silencieux
    end

    local zone = Zones[zoneId]
    if not zone then return end

    -- Anti-triche : le joueur doit être dans la zone (tolérance).
    local pc = GetEntityCoords(GetPlayerPed(src))
    if #(pc - zone.center) > (zone.radius + 25.0) then return end

    -- Stock : premier item vendable détenu (choix aléatoire parmi ceux possédés).
    local owned = {}
    for item, info in pairs(Config.Products) do
        local it = player.Functions.GetItemByName(item)
        if it and it.amount and it.amount > 0 then
            owned[#owned + 1] = { item = item, info = info }
        end
    end
    if #owned == 0 then
        return notify(src, 'error.no_stock', nil, 'error')
    end

    lastSale[cid] = now

    if math.random() < Config.RefuseChance then
        -- PNJ méfiant : un peu de chaleur, pas de vente.
        heat[cid] = (heat[cid] or 0) + math.floor(Config.HeatPerSale * 0.5 * zone.heatMult)
        notify(src, 'info.refused', nil, 'error')
        checkHeat(cid, pc, zone)
        return
    end

    local pick = owned[math.random(#owned)]
    local base = math.random(pick.info.price.min, pick.info.price.max)
    local price = math.floor(base * zone.priceMult)

    if not player.Functions.RemoveItem(pick.item, 1) then
        return notify(src, 'error.no_stock', nil, 'error')
    end
    player.Functions.AddMoney(Config.MoneyType, price, 'ubuntu-drogue:sell:' .. zoneId)
    heat[cid] = (heat[cid] or 0) + math.floor(Config.HeatPerSale * zone.heatMult)
    notify(src, 'success.sold', { label = pick.info.label, amount = formatMoney(price) }, 'success')
    checkHeat(cid, pc, zone)
end)

-- --- Acheter du stock au grossiste ------------------------------------------
RegisterNetEvent('ubuntu-drogue:server:buy', function(item)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local entry
    for _, s in ipairs(Config.Supplier.stock) do
        if s.item == item then entry = s break end
    end
    if not entry then return end

    -- Anti-triche : proximité du grossiste.
    local sc = Config.Supplier.coords
    if #(GetEntityCoords(GetPlayerPed(src)) - vector3(sc.x, sc.y, sc.z)) > 5.0 then return end

    if not player.Functions.RemoveMoney(Config.MoneyType, entry.price, 'ubuntu-drogue:buy') then
        return notify(src, 'error.insufficient_funds', { amount = formatMoney(entry.price) }, 'error')
    end
    if not player.Functions.AddItem(item, 1) then
        player.Functions.AddMoney(Config.MoneyType, entry.price, 'ubuntu-drogue:refund') -- inventaire plein → remboursement
        return notify(src, 'error.inventory_full', nil, 'error')
    end
    notify(src, 'success.bought', { label = entry.label, amount = formatMoney(entry.price) }, 'success')
end)

AddEventHandler('playerDropped', function()
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end
    local cid = player.PlayerData.citizenid
    heat[cid] = nil
    lastSale[cid] = nil
    layLow[cid] = nil
end)
