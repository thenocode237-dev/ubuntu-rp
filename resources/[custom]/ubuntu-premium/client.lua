local QBCore = exports['qb-core']:GetCoreObject()

local shopPed = nil
local isOpen = false

-- --- Ouverture / fermeture de la boutique (NUI) -----------------------------

local function buildCatalogForUI()
    -- On envoie le catalogue (labels/coûts/descriptions) et les catégories.
    -- Les coûts sont informatifs pour l'affichage ; le serveur reste la source
    -- de vérité au moment de l'achat (revalidation du coût côté serveur).
    return { catalog = Config.Catalog, categories = Config.Categories, currency = Config.CurrencyName }
end

local function openShop()
    if isOpen then return end
    QBCore.Functions.TriggerCallback('ubuntu-premium:server:getStore', function(store)
        isOpen = true
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'open',
            data = buildCatalogForUI(),
            balance = store.balance,
            owned = store.owned,
        })
    end)
end

local function closeShop()
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNUICallback('buy', function(data, cb)
    if data and data.id then
        TriggerServerEvent('ubuntu-premium:server:buy', data.id)
    end
    cb('ok')
end)

RegisterNUICallback('close', function(_, cb)
    closeShop()
    cb('ok')
end)

-- Rafraîchissement poussé par le serveur après un achat.
RegisterNetEvent('ubuntu-premium:client:refresh', function(store)
    SendNUIMessage({ action = 'refresh', balance = store.balance, owned = store.owned })
end)

RegisterCommand('boutique', function() openShop() end, false)
RegisterKeyMapping('boutique', 'Ouvrir la boutique premium (Kubi)', 'keyboard', '')

-- --- PNJ + blip + marqueur de la boutique -----------------------------------

CreateThread(function()
    -- Blip
    local blip = AddBlipForCoord(Config.Shop.coords.x, Config.Shop.coords.y, Config.Shop.coords.z)
    SetBlipSprite(blip, Config.Shop.blip.sprite)
    SetBlipColour(blip, Config.Shop.blip.color)
    SetBlipScale(blip, Config.Shop.blip.scale)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(Lang:t('misc.blip_name'))
    EndTextCommandSetBlipName(blip)

    -- PNJ vendeur
    local model = GetHashKey(Config.Shop.ped)
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end
    shopPed = CreatePed(4, model, Config.Shop.coords.x, Config.Shop.coords.y, Config.Shop.coords.z - 1.0, Config.Shop.coords.w, false, true)
    FreezeEntityPosition(shopPed, true)
    SetEntityInvincible(shopPed, true)
    SetBlockingOfNonTemporaryEvents(shopPed, true)
    SetModelAsNoLongerNeeded(model)
end)

-- Interaction de proximité (cohérent avec UseTarget=false du serveur).
CreateThread(function()
    local shopVec = vector3(Config.Shop.coords.x, Config.Shop.coords.y, Config.Shop.coords.z)
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local dist = #(GetEntityCoords(ped) - shopVec)
        if dist < 15.0 then
            sleep = 0
            local c = Config.Shop.markerColor
            DrawMarker(1, shopVec.x, shopVec.y, shopVec.z - 0.98, 0, 0, 0, 0, 0, 0, 1.2, 1.2, 0.5, c.r, c.g, c.b, 120, false, false, 2, false)
            if dist < 1.6 then
                QBCore.Functions.DrawText3D(shopVec.x, shopVec.y, shopVec.z, Lang:t('misc.open_prompt'))
                if IsControlJustReleased(0, 38) then -- E
                    openShop()
                end
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and shopPed then
        DeleteEntity(shopPed)
    end
end)
