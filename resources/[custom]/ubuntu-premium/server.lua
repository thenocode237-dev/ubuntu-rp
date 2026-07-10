local QBCore = exports['qb-core']:GetCoreObject()

-- Boutique premium « Kubi ». Toute la logique (coûts, effets, possession) vit
-- ici, côté serveur : le client n'envoie que l'`id` d'un article. Non P2W.

-- Index du catalogue par id (source de vérité serveur).
local Catalog = {}
for _, item in ipairs(Config.Catalog) do Catalog[item.id] = item end

local function formatKubi(amount)
    local s = tostring(math.floor(amount or 0))
    local formatted = s:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^%s+', '')
    return formatted .. ' ' .. Config.CurrencyName
end

local function notify(src, msg, kind)
    TriggerClientEvent('QBCore:Notify', src, msg, kind or 'primary')
end

-- Métadonnée premium du joueur : { owned = {id=true}, cosmetics = {}, rank, perks = {} }
local function getPremium(player)
    local meta = player.PlayerData.metadata['premium']
    if type(meta) ~= 'table' then
        meta = { owned = {}, cosmetics = {}, perks = {} }
    end
    meta.owned = meta.owned or {}
    meta.cosmetics = meta.cosmetics or {}
    meta.perks = meta.perks or {}
    return meta
end

local function isAdmin(src)
    return QBCore.Functions.HasPermission(src, Config.AdminGroups)
end

-- --- Effets d'achat ---------------------------------------------------------

-- Plaque unique de 8 caractères (comme qb-vehicleshop).
local function generatePlate()
    return string.upper(QBCore.Shared.RandomStr(3) .. QBCore.Shared.RandomInt(2) .. QBCore.Shared.RandomStr(1) .. QBCore.Shared.RandomInt(2))
end

-- Ajoute un véhicule cosmétique aux véhicules possédés (récupérable au garage).
local function grantVehicle(player, veh)
    local cid = player.PlayerData.citizenid
    local plate = generatePlate()
    MySQL.insert('INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, garage, state, fuel, engine, body) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', {
        player.PlayerData.license,
        cid,
        veh.model,
        GetHashKey(veh.model),
        '{}',                       -- mods neutres : aucune performance ajoutée
        plate,
        veh.garage or 'motelgarage',
        1,                          -- rangé au garage
        100, 1000.0, 1000.0,
    })
    return plate
end

-- Insère une tenue cosmétique dans la garde-robe (player_outfits) pour le
-- modèle d'apparence déjà utilisé par le joueur (respecte son genre).
local function grantOutfit(player, out)
    local cid = player.PlayerData.citizenid
    local skinRow = MySQL.single.await('SELECT model FROM playerskins WHERE citizenid = ? AND active = ?', { cid, 1 })
    local model = skinRow and skinRow.model or 'mp_m_freemode_01'
    local outfitId = 'premium-' .. cid .. '-' .. math.random(1000, 9999)
    MySQL.insert('INSERT INTO player_outfits (citizenid, outfitname, model, skin, outfitId) VALUES (?, ?, ?, ?, ?)', {
        cid, out.name, model, json.encode(out.skin), outfitId,
    })
end

local function grantRank(player, src, payload, meta)
    meta.rank = payload.rankId
    if payload.aceGroup then
        -- Best-effort : rattache le principal ace donateur (persistance ace via txAdmin/cfg conseillée).
        ExecuteCommand(('add_principal player.%s group.%s'):format(src, payload.aceGroup))
    end
end

-- --- Callbacks / events -----------------------------------------------------

-- État de la boutique pour l'UI : solde + articles possédés (le client n'a
-- jamais les coûts, ils viennent du catalogue partagé via config.lua).
QBCore.Functions.CreateCallback('ubuntu-premium:server:getStore', function(source, cb)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return cb({ balance = 0, owned = {} }) end
    local meta = getPremium(player)
    cb({
        balance = player.PlayerData.money[Config.MoneyType] or 0,
        owned = meta.owned,
    })
end)

RegisterNetEvent('ubuntu-premium:server:buy', function(itemId)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local item = Catalog[itemId]
    if not item then
        return notify(src, Lang:t('error.unknown_item'), 'error')
    end

    local meta = getPremium(player)
    if item.oneTime and meta.owned[item.id] then
        return notify(src, Lang:t('error.already_owned'), 'error')
    end

    -- Débit des Kubi (échoue proprement si solde insuffisant, sans effet appliqué).
    if not player.Functions.RemoveMoney(Config.MoneyType, item.cost, 'boutique-premium:' .. item.id) then
        return notify(src, Lang:t('error.insufficient_funds', { currency = Config.CurrencyName }), 'error')
    end

    -- Application de l'effet selon le type.
    local payload = item.payload or {}
    if item.type == 'bundle' then
        if payload.vehicle then grantVehicle(player, payload.vehicle) end
        if payload.outfit then grantOutfit(player, payload.outfit) end
    elseif item.type == 'vehicle' then
        if payload.vehicle then grantVehicle(player, payload.vehicle) end
    elseif item.type == 'cosmetic' then
        if payload.outfit then
            grantOutfit(player, payload.outfit)
            meta.cosmetics[#meta.cosmetics + 1] = payload.outfit.name
        end
    elseif item.type == 'rank' then
        grantRank(player, src, payload, meta)
    elseif item.type == 'perk' then
        if payload.key then
            meta.perks[payload.key] = (meta.perks[payload.key] or 0) + (payload.value or 1)
        end
    end

    -- Marque l'article possédé + persiste la métadonnée premium.
    if item.oneTime then meta.owned[item.id] = true end
    player.Functions.SetMetaData('premium', meta)

    -- Journal d'audit (best-effort).
    MySQL.insert('INSERT INTO ubuntu_premium_purchases (citizenid, item_id, item_label, cost, purchased_at) VALUES (?, ?, ?, ?, NOW())', {
        player.PlayerData.citizenid, item.id, item.label, item.cost,
    })

    notify(src, Lang:t('success.purchased', { label = item.label, cost = formatKubi(item.cost) }), 'success')

    -- Renvoie le nouvel état à l'UI (rafraîchit solde + possessions).
    local newMeta = getPremium(player)
    TriggerClientEvent('ubuntu-premium:client:refresh', src, {
        balance = player.PlayerData.money[Config.MoneyType] or 0,
        owned = newMeta.owned,
    })

    print(('[ubuntu-premium] %s a acheté %s (%d Kubi)'):format(player.PlayerData.citizenid, item.id, item.cost))
end)

-- --- Crédit admin (simule un don) : /addkubi <id> <montant> -----------------

local function addKubi(src, targetId, rawAmount)
    if src ~= 0 and not isAdmin(src) then
        return notify(src, Lang:t('error.no_permission'), 'error')
    end
    local target = QBCore.Functions.GetPlayer(tonumber(targetId) or -1)
    if not target then
        if src ~= 0 then notify(src, Lang:t('error.invalid_target'), 'error') end
        return
    end
    local amount = math.floor(tonumber(rawAmount) or 0)
    if amount <= 0 then
        if src ~= 0 then notify(src, Lang:t('error.invalid_amount'), 'error') end
        return
    end
    target.Functions.AddMoney(Config.MoneyType, amount, 'don-kubi')
    notify(target.PlayerData.source, Lang:t('success.kubi_received', { amount = formatKubi(amount) }), 'success')
    if src ~= 0 then
        notify(src, Lang:t('success.kubi_granted', { amount = formatKubi(amount), id = target.PlayerData.source }), 'success')
    end
    print(('[ubuntu-premium] +%d Kubi -> %s (par %s)'):format(amount, target.PlayerData.citizenid, src == 0 and 'console' or src))
end

RegisterCommand('addkubi', function(source, args)
    addKubi(source, args[1], args[2])
end, false)

-- Export réutilisable (ex. depuis ubuntu-admin) pour créditer des Kubi.
exports('AddKubi', function(targetId, amount)
    addKubi(0, targetId, amount)
end)
