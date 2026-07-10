local QBCore = exports['qb-core']:GetCoreObject()

local function formatMoney(amount)
    local s = tostring(math.floor(amount))
    local formatted = s:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^%s+', '')
    return formatted .. ' FCFA'
end

local function isNearKiosk()
    local coords = GetEntityCoords(PlayerPedId())
    for _, kiosk in ipairs(Config.Kiosks) do
        if #(coords - kiosk) <= Config.KioskRadius then
            return true
        end
    end
    return false
end

-- --- Menu -------------------------------------------------------------------

local function openMenu(balance)
    local nearKiosk = isNearKiosk()
    local menu = {
        {
            header = Config.ProviderName,
            txt = Lang:t('menu.balance', { amount = formatMoney(balance) }),
            icon = 'fas fa-mobile-alt',
            isMenuHeader = true,
        },
        {
            header = Lang:t('menu.transfer'),
            txt = Lang:t('menu.transfer_desc', { rate = Config.TransferFeeRate * 100 }),
            icon = 'fas fa-paper-plane',
            params = { event = 'ubuntu-mobilemoney:client:transfer' },
        },
    }
    if nearKiosk then
        menu[#menu + 1] = {
            header = Lang:t('menu.deposit'),
            txt = Lang:t('menu.deposit_desc'),
            icon = 'fas fa-money-bill-wave',
            params = { event = 'ubuntu-mobilemoney:client:deposit' },
        }
        menu[#menu + 1] = {
            header = Lang:t('menu.withdraw'),
            txt = Lang:t('menu.withdraw_desc'),
            icon = 'fas fa-hand-holding-usd',
            params = { event = 'ubuntu-mobilemoney:client:withdraw' },
        }
    end
    menu[#menu + 1] = {
        header = Lang:t('menu.close'),
        icon = 'fas fa-times',
        params = { event = 'qb-menu:client:closeMenu' },
    }
    exports['qb-menu']:openMenu(menu)
end

RegisterCommand('momo', function()
    QBCore.Functions.TriggerCallback('ubuntu-mobilemoney:server:getBalance', function(balance)
        openMenu(balance)
    end)
end, false)

-- --- Saisies ----------------------------------------------------------------

RegisterNetEvent('ubuntu-mobilemoney:client:transfer', function()
    local input = exports['qb-input']:ShowInput({
        header = Lang:t('input.transfer_header', { provider = Config.ProviderName }),
        submitText = Lang:t('input.submit'),
        inputs = {
            { text = Lang:t('input.target_id'), name = 'target', type = 'number', isRequired = true },
            { text = Lang:t('input.amount'), name = 'amount', type = 'number', isRequired = true },
        },
    })
    if input and input.target and input.amount then
        TriggerServerEvent('ubuntu-mobilemoney:server:transfer', input.target, input.amount)
    end
end)

RegisterNetEvent('ubuntu-mobilemoney:client:deposit', function()
    local input = exports['qb-input']:ShowInput({
        header = Lang:t('input.deposit_header', { provider = Config.ProviderName }),
        submitText = Lang:t('input.submit'),
        inputs = {
            { text = Lang:t('input.amount'), name = 'amount', type = 'number', isRequired = true },
        },
    })
    if input and input.amount then
        TriggerServerEvent('ubuntu-mobilemoney:server:deposit', input.amount)
    end
end)

RegisterNetEvent('ubuntu-mobilemoney:client:withdraw', function()
    local input = exports['qb-input']:ShowInput({
        header = Lang:t('input.withdraw_header', { provider = Config.ProviderName }),
        submitText = Lang:t('input.submit'),
        inputs = {
            { text = Lang:t('input.amount'), name = 'amount', type = 'number', isRequired = true },
        },
    })
    if input and input.amount then
        TriggerServerEvent('ubuntu-mobilemoney:server:withdraw', input.amount)
    end
end)

-- --- Blips des kiosques -----------------------------------------------------

CreateThread(function()
    for _, kiosk in ipairs(Config.Kiosks) do
        local blip = AddBlipForCoord(kiosk.x, kiosk.y, kiosk.z)
        SetBlipSprite(blip, Config.Blip.sprite)
        SetBlipColour(blip, Config.Blip.color)
        SetBlipScale(blip, Config.Blip.scale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(Lang:t('misc.blip_name', { provider = Config.ProviderName }))
        EndTextCommandSetBlipName(blip)
    end
end)
