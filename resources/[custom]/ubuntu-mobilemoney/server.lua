local QBCore = exports['qb-core']:GetCoreObject()

-- Toute la logique d'argent vit ici, côté serveur : les events clients ne
-- transportent que des intentions, jamais des soldes.

local function formatMoney(amount)
    local s = tostring(math.floor(amount))
    local formatted = s:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^%s+', '')
    return formatted .. ' FCFA'
end

-- Montant utilisateur -> entier FCFA strictement positif, sinon nil.
local function sanitizeAmount(raw)
    local amount = tonumber(raw)
    if not amount then return nil end
    amount = math.floor(amount)
    if amount <= 0 then return nil end
    return amount
end

local function transferFee(amount)
    local fee = math.floor(amount * Config.TransferFeeRate + 0.5)
    if fee < Config.TransferFeeMin then fee = Config.TransferFeeMin end
    return fee
end

local function isNearKiosk(src)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local coords = GetEntityCoords(ped)
    for _, kiosk in ipairs(Config.Kiosks) do
        -- Marge côté serveur (le client a déjà filtré à KioskRadius).
        if #(coords - kiosk) <= Config.KioskRadius + 2.0 then
            return true
        end
    end
    return false
end

local function charName(player)
    local info = player.PlayerData.charinfo
    return ('%s %s'):format(info.firstname, info.lastname)
end

QBCore.Functions.CreateCallback('ubuntu-mobilemoney:server:getBalance', function(source, cb)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return cb(0) end
    cb(player.PlayerData.money[Config.MoneyType] or 0)
end)

RegisterNetEvent('ubuntu-mobilemoney:server:transfer', function(targetId, rawAmount)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local amount = sanitizeAmount(rawAmount)
    if not amount then
        return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.invalid_amount'), 'error')
    end

    local target = QBCore.Functions.GetPlayer(tonumber(targetId) or -1)
    if not target then
        return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.invalid_target'), 'error')
    end
    if target.PlayerData.source == src then
        return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.self_transfer'), 'error')
    end

    local fee = transferFee(amount)
    if not player.Functions.RemoveMoney(Config.MoneyType, amount + fee, 'momo-transfert') then
        return TriggerClientEvent('QBCore:Notify', src,
            Lang:t('error.insufficient_funds', { provider = Config.ProviderName, fee = formatMoney(fee) }), 'error')
    end
    target.Functions.AddMoney(Config.MoneyType, amount, 'momo-reception')

    TriggerClientEvent('QBCore:Notify', src,
        Lang:t('success.transfer_sent', { amount = formatMoney(amount), name = charName(target), fee = formatMoney(fee) }), 'success')
    TriggerClientEvent('QBCore:Notify', target.PlayerData.source,
        Lang:t('success.transfer_received', { amount = formatMoney(amount), name = charName(player) }), 'success')

    print(('[ubuntu-mobilemoney] transfert %s -> %s : %d FCFA (frais %d)'):format(
        player.PlayerData.citizenid, target.PlayerData.citizenid, amount, fee))
end)

RegisterNetEvent('ubuntu-mobilemoney:server:deposit', function(rawAmount)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local amount = sanitizeAmount(rawAmount)
    if not amount then
        return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.invalid_amount'), 'error')
    end
    if not isNearKiosk(src) then
        return TriggerClientEvent('QBCore:Notify', src,
            Lang:t('error.not_near_kiosk', { provider = Config.ProviderName }), 'error')
    end
    if not player.Functions.RemoveMoney('cash', amount, 'momo-depot') then
        return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.insufficient_cash'), 'error')
    end
    player.Functions.AddMoney(Config.MoneyType, amount, 'momo-depot')
    TriggerClientEvent('QBCore:Notify', src,
        Lang:t('success.deposited', { amount = formatMoney(amount), provider = Config.ProviderName }), 'success')
end)

RegisterNetEvent('ubuntu-mobilemoney:server:withdraw', function(rawAmount)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local amount = sanitizeAmount(rawAmount)
    if not amount then
        return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.invalid_amount'), 'error')
    end
    if not isNearKiosk(src) then
        return TriggerClientEvent('QBCore:Notify', src,
            Lang:t('error.not_near_kiosk', { provider = Config.ProviderName }), 'error')
    end
    if not player.Functions.RemoveMoney(Config.MoneyType, amount, 'momo-retrait') then
        return TriggerClientEvent('QBCore:Notify', src,
            Lang:t('error.insufficient_funds', { provider = Config.ProviderName, fee = formatMoney(0) }), 'error')
    end
    player.Functions.AddMoney('cash', amount, 'momo-retrait')
    TriggerClientEvent('QBCore:Notify', src,
        Lang:t('success.withdrew', { amount = formatMoney(amount), provider = Config.ProviderName }), 'success')
end)
