local ESX = exports['es_extended']:getSharedObject()

local cooldown = {} -- [src] = os.time()

local function getIdentifier(src)
    for _, v in ipairs(GetPlayerIdentifiers(src)) do
        if v:find('license:') then return v end
    end
    return GetPlayerIdentifiers(src)[1]
end

local function getPostFaction(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return nil end

    local job = xPlayer.getJob()
    if not job or not job.name then return nil end

    local fac = Config.Factions[job.name]
    if not fac then return nil end

    return {
        job = job.name,
        grade = job.grade or 0,
        label = fac.label or job.label or job.name,
        image = fac.image or nil,
        minGrade = fac.minGrade or 0
    }
end

local function canPost(src)
    local fac = getPostFaction(src)
    if not fac then return false end
    return (fac.grade >= (fac.minGrade or 0))
end

-- Broadcast helper (so kompatibel wie moeglich, weil codem-phone builds variieren)
local function broadcastToPhoneApp(targetSrc, identifier, payload)
    -- 1) Try exports (wenn codem-phone sowas anbietet) - mehrere moegliche Namen
    local ok = false

    local tryExports = {
        function()
            if exports['codem-phone'] and exports['codem-phone'].CustomAppBroadcast then
                exports['codem-phone']:CustomAppBroadcast(targetSrc, identifier, payload)
                return true
            end
            return false
        end,
        function()
            if exports['codem-phone'] and exports['codem-phone'].SendCustomAppBroadcast then
                exports['codem-phone']:SendCustomAppBroadcast(targetSrc, identifier, payload)
                return true
            end
            return false
        end,
        function()
            if exports['codem-phone'] and exports['codem-phone'].BroadcastCustomApp then
                exports['codem-phone']:BroadcastCustomApp(targetSrc, identifier, payload)
                return true
            end
            return false
        end
    }

    for _, fn in ipairs(tryExports) do
        local success, res = pcall(fn)
        if success and res == true then
            ok = true
            break
        end
    end

    if ok then return true end

    -- 2) Fallback: Try common client events (codem-phone leitet das dann als window message {type:'broadcast', payload:...} ins iframe)
    local candidates = {
        'codem-phone:customAppBroadcast',
        'codem-phone:client:customAppBroadcast',
        'codem-phone:sendCustomAppBroadcast',
        'codem-phone:customApp:broadcast',
    }

    for _, ev in ipairs(candidates) do
        TriggerClientEvent(ev, targetSrc, identifier, payload)
    end

    return true
end

local function broadcastAllExcept(source, identifier, payload)
    for _, pid in ipairs(GetPlayers()) do
        local t = tonumber(pid)
        if t and t ~= source then
            broadcastToPhoneApp(t, identifier, payload)
        end
    end
end

CreateThread(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `moritz_frakwerbung_posts` (
          `id` INT NOT NULL AUTO_INCREMENT,
          `job` VARCHAR(60) NOT NULL,
          `label` VARCHAR(120) NOT NULL,
          `image` VARCHAR(255) NULL,
          `message` VARCHAR(300) NOT NULL,
          `author_identifier` VARCHAR(100) NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          INDEX (`created_at`),
          INDEX (`job`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    print('^2[moritz-codem-frakwerbung]^7 DB ready')
end)

-- INIT: UI fragt ab ob + Button gezeigt werden darf + eigene Frak-Daten fuers Modal
AddEventHandler('codem-phone:customApp:moritz-codem-frakwerbung:init', function(source, payload, cb)
    local fac = getPostFaction(source)
    cb({
        success = true,
        canPost = fac ~= nil and (fac.grade >= fac.minGrade),
        faction = fac
    })
end)

-- POSTS LADEN (paged)
AddEventHandler('codem-phone:customApp:moritz-codem-frakwerbung:getPosts', function(source, payload, cb)
    local page = tonumber(payload and payload.page) or 0
    if page < 0 then page = 0 end

    local limit = Config.PageSize or 25
    local offset = page * limit

    local rows = MySQL.query.await([[
        SELECT id, job, label, image, message, created_at
        FROM moritz_frakwerbung_posts
        ORDER BY id DESC
        LIMIT ? OFFSET ?;
    ]], { limit, offset })

    cb({
        success = true,
        page = page,
        pageSize = limit,
        posts = rows or {}
    })
end)

-- POST ERSTELLEN
AddEventHandler('codem-phone:customApp:moritz-codem-frakwerbung:createPost', function(source, payload, cb)
    if not payload or type(payload.message) ~= 'string' then
        cb({ success = false, error = 'no_message' })
        return
    end

    local msg = payload.message:gsub('%s+$', ''):gsub('^%s+', '')
    if msg == '' then
        cb({ success = false, error = 'empty' })
        return
    end

    local maxLen = Config.MaxMessageLength or 240
    if #msg > maxLen then
        cb({ success = false, error = 'too_long' })
        return
    end

    if not canPost(source) then
        cb({ success = false, error = 'no_permission' })
        return
    end

    local now = os.time()
    local last = cooldown[source] or 0
    local cd = Config.PostCooldownSeconds or 60
    if (now - last) < cd then
        cb({ success = false, error = 'cooldown', wait = cd - (now - last) })
        return
    end
    cooldown[source] = now

    local fac = getPostFaction(source)
    if not fac then
        cb({ success = false, error = 'faction_missing' })
        return
    end

    local author = getIdentifier(source)

    local insertedId = MySQL.insert.await([[
        INSERT INTO moritz_frakwerbung_posts (job, label, image, message, author_identifier)
        VALUES (?, ?, ?, ?, ?)
    ]], { fac.job, fac.label, fac.image, msg, author })

    -- Payload fuer UI broadcast (Readme: "broadcast" server -> app)
    local post = {
        id = insertedId,
        job = fac.job,
        label = fac.label,
        image = fac.image,
        message = msg,
        created_at = os.date('!%Y-%m-%d %H:%M:%S')
    }

    -- Wichtig: Keine ESX notif hier -> UI macht echte phone notification via mphone:notification
    -- Wir broadcasten an alle ausser Verfasser (damit er sich nicht selbst zuspammt)
    broadcastAllExcept(source, 'moritz-codem-frakwerbung', post)

    cb({ success = true, post = post })
end)

AddEventHandler('playerDropped', function()
    cooldown[source] = nil
end)

print('^2[moritz-codem-frakwerbung]^7 Server callbacks registered')
