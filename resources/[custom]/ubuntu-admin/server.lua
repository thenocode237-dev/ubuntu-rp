local QBCore = exports['qb-core']:GetCoreObject()

-- Panel de gestion des joueurs (staff). TOUTES les actions revérifient la
-- permission côté serveur : le client n'est jamais une source d'autorité.

local function isAllowed(src)
    return QBCore.Functions.HasPermission(src, Config.AllowedGroups)
end

local function adminName(src)
    local p = QBCore.Functions.GetPlayer(src)
    if p then
        return ('%s %s (%s)'):format(p.PlayerData.charinfo.firstname, p.PlayerData.charinfo.lastname, src)
    end
    return ('console/%s'):format(src)
end

local function notify(src, msg, kind)
    if src == 0 then return end
    TriggerClientEvent('QBCore:Notify', src, msg, kind or 'primary')
end

-- --- Log Discord (best-effort) ----------------------------------------------

local function discordLog(action, admin, detail)
    local url = GetConvar(Config.DiscordWebhookConvar, '')
    if url == '' then return end
    local embed = { {
        title = 'Admin — ' .. action,
        color = 12000320,
        fields = {
            { name = 'Staff', value = admin, inline = true },
            { name = 'Détail', value = detail or '—', inline = false },
        },
        footer = { text = os.date('%Y-%m-%d %H:%M:%S') },
    } }
    PerformHttpRequest(url, function() end, 'POST',
        json.encode({ username = Config.DiscordBotName, embeds = embed }),
        { ['Content-Type'] = 'application/json' })
end

-- Garde commune : renvoie le Player admin si autorisé, sinon nil (+ notif).
local function guard(src)
    if not isAllowed(src) then
        notify(src, Lang:t('error.no_permission'), 'error')
        return false
    end
    return true
end

-- --- Lecture : autorisation, liste des joueurs, jobs ------------------------

QBCore.Functions.CreateCallback('ubuntu-admin:server:isAllowed', function(source, cb)
    cb(isAllowed(source))
end)

QBCore.Functions.CreateCallback('ubuntu-admin:server:getPlayers', function(source, cb)
    if not isAllowed(source) then return cb({ allowed = false, players = {} }) end
    local list = {}
    for _, player in pairs(QBCore.Functions.GetQBPlayers()) do
        local pd = player.PlayerData
        list[#list + 1] = {
            id = pd.source,
            name = ('%s %s'):format(pd.charinfo.firstname, pd.charinfo.lastname),
            citizenid = pd.citizenid,
            job = ('%s (%s)'):format(pd.job.label, pd.job.grade.name),
            jobName = pd.job.name,
            grade = pd.job.grade.level,
            ping = GetPlayerPing(pd.source),
            cash = pd.money.cash or 0,
            bank = pd.money.bank or 0,
            momo = pd.money.momo or 0,
            kubi = pd.money.kubi or 0,
        }
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    cb({ allowed = true, players = list, jobs = QBCore.Shared.Jobs, moneyTypes = Config.MoneyTypes })
end)

-- --- Actions ----------------------------------------------------------------

local function getTarget(src, targetId)
    local target = QBCore.Functions.GetPlayer(tonumber(targetId) or -1)
    if not target then notify(src, Lang:t('error.invalid_target'), 'error') end
    return target
end

RegisterNetEvent('ubuntu-admin:server:action', function(action, targetId, args)
    local src = source
    if not guard(src) then return end
    args = args or {}

    -- Actions serveur globales (sans cible).
    if action == 'announce' then
        local msg = tostring(args.message or '')
        if msg == '' then return end
        TriggerClientEvent('ubuntu-admin:client:announce', -1, msg)
        discordLog('Annonce', adminName(src), msg)
        return notify(src, Lang:t('success.announced'), 'success')
    end

    -- Actions ciblant un joueur.
    local target = getTarget(src, targetId)
    if not target then return end
    local tsrc = target.PlayerData.source
    local tname = ('%s %s [%s]'):format(target.PlayerData.charinfo.firstname, target.PlayerData.charinfo.lastname, tsrc)

    if action == 'kick' then
        local reason = tostring(args.reason or 'Expulsé par un administrateur')
        discordLog('Kick', adminName(src), tname .. ' — ' .. reason)
        QBCore.Functions.Kick(tsrc, reason, nil, nil)

    elseif action == 'ban' then
        local reason = tostring(args.reason or 'Banni par un administrateur')
        local days = tonumber(args.days) or Config.DefaultBanDays
        local expire = os.time() + math.floor(days * 86400)
        MySQL.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)', {
            tname,
            QBCore.Functions.GetIdentifier(tsrc, 'license'),
            QBCore.Functions.GetIdentifier(tsrc, 'discord'),
            QBCore.Functions.GetIdentifier(tsrc, 'ip'),
            reason, expire, adminName(src),
        })
        discordLog('Ban', adminName(src), ('%s — %s (%d j)'):format(tname, reason, days))
        QBCore.Functions.Kick(tsrc, ('Banni : %s'):format(reason), nil, nil)
        notify(src, Lang:t('success.banned', { name = tname }), 'success')

    elseif action == 'money' then
        local mtype = tostring(args.moneyType or 'cash')
        local amount = math.floor(tonumber(args.amount) or 0)
        local ok = false
        if amount > 0 then
            ok = target.Functions.AddMoney(mtype, amount, 'admin-give')
        elseif amount < 0 then
            ok = target.Functions.RemoveMoney(mtype, -amount, 'admin-remove')
        end
        if ok then
            discordLog('Argent', adminName(src), ('%s : %+d %s'):format(tname, amount, mtype))
            notify(src, Lang:t('success.money', { amount = amount, type = mtype, name = tname }), 'success')
            notify(tsrc, Lang:t('success.money_target', { amount = amount, type = mtype }), 'primary')
        else
            notify(src, Lang:t('error.money_failed'), 'error')
        end

    elseif action == 'setjob' then
        local jobName = tostring(args.jobName or '')
        local grade = math.floor(tonumber(args.grade) or 0)
        if not QBCore.Shared.Jobs[jobName] then return notify(src, Lang:t('error.invalid_job'), 'error') end
        if not QBCore.Shared.Jobs[jobName].grades[tostring(grade)] then grade = 0 end
        target.Functions.SetJob(jobName, grade)
        discordLog('Job', adminName(src), ('%s -> %s grade %d'):format(tname, jobName, grade))
        notify(src, Lang:t('success.job', { name = tname, job = jobName, grade = grade }), 'success')

    elseif action == 'revive' then
        TriggerClientEvent('ubuntu-admin:client:revive', tsrc)
        discordLog('Revive', adminName(src), tname)
        notify(src, Lang:t('success.revived', { name = tname }), 'success')

    elseif action == 'heal' then
        TriggerClientEvent('ubuntu-admin:client:heal', tsrc)
        notify(src, Lang:t('success.healed', { name = tname }), 'success')

    elseif action == 'freeze' then
        TriggerClientEvent('ubuntu-admin:client:freeze', tsrc, args.state and true or false)
        notify(src, Lang:t(args.state and 'success.frozen' or 'success.unfrozen', { name = tname }), 'success')

    elseif action == 'goto' then
        -- Téléporte l'admin vers la cible (coords serveur-side, OneSync).
        local coords = GetEntityCoords(GetPlayerPed(tsrc))
        TriggerClientEvent('ubuntu-admin:client:teleport', src, { x = coords.x, y = coords.y, z = coords.z })

    elseif action == 'bring' then
        -- Ramène la cible vers l'admin.
        local coords = GetEntityCoords(GetPlayerPed(src))
        TriggerClientEvent('ubuntu-admin:client:teleport', tsrc, { x = coords.x, y = coords.y, z = coords.z })
        notify(src, Lang:t('success.brought', { name = tname }), 'success')

    elseif action == 'spectate' then
        local coords = GetEntityCoords(GetPlayerPed(tsrc))
        TriggerClientEvent('ubuntu-admin:client:spectate', src, tsrc, { x = coords.x, y = coords.y, z = coords.z })

    elseif action == 'addkubi' then
        -- Réutilise la logique de la boutique premium (crédit de dons).
        local amount = math.floor(tonumber(args.amount) or 0)
        if amount > 0 then
            exports['ubuntu-premium']:AddKubi(tsrc, amount)
            discordLog('Kubi', adminName(src), ('%s : +%d Kubi'):format(tname, amount))
            notify(src, Lang:t('success.kubi', { amount = amount, name = tname }), 'success')
        end
    end
end)
