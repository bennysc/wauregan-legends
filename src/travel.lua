local Data = require("src.data")
local Fleet = require("src.fleet")

local Travel = {}

local function findLandmarkById(id)
    for _, landmark in ipairs(Data.landmarks) do
        if landmark.id == id then
            return landmark
        end
    end
end

local function weightedPick(rng, events)
    local total = 0
    for _, e in ipairs(events) do
        total = total + e.weight
    end
    local roll = rng:random() * total
    local running = 0
    for _, e in ipairs(events) do
        running = running + e.weight
        if roll <= running then
            return e
        end
    end
    return events[#events]
end

local function weightedEnemyPick(enemies, day, rng)
    local eligible = {}
    for _, e in ipairs(enemies) do
        if day >= e.minDay then
            local w = math.max(1, 10 - (day - e.minDay) / 3)
            eligible[#eligible + 1] = { enemy = e, weight = w }
        end
    end
    if #eligible == 0 then
        return enemies[1]
    end
    local total = 0
    for _, entry in ipairs(eligible) do
        total = total + entry.weight
    end
    local roll = rng:random() * total
    local running = 0
    for _, entry in ipairs(eligible) do
        running = running + entry.weight
        if roll <= running then
            return entry.enemy
        end
    end
    return eligible[#eligible].enemy
end

local function pickPirateForDay(day, rng)
    return weightedEnemyPick(Data.pirates, day, rng)
end

local function pickBanditForDay(day, rng)
    return weightedEnemyPick(Data.bandits, day, rng)
end

function Travel.getConnections(landmarkId)
    local landmark = findLandmarkById(landmarkId)
    if not landmark then return {} end
    local results = {}
    for _, conn in ipairs(landmark.connections) do
        -- Support both old string format and new typed format
        local connId, route
        if type(conn) == "string" then
            connId = conn
            route = "both"
        else
            connId = conn.id
            route = conn.route or "both"
        end
        local dest = findLandmarkById(connId)
        if dest then
            dest = setmetatable({}, { __index = dest })
            dest._route = route
            results[#results + 1] = dest
        end
    end
    return results
end

function Travel.canTraverse(app, route)
    -- Downzee can traverse any route
    if app.player.characterId == "downzee" then
        return true
    end

    if route == "land" then
        return app.player.garage and #app.player.garage > 0
    elseif route == "water" then
        return app.player.fleet and #app.player.fleet > 0
    else -- "both"
        return (app.player.fleet and #app.player.fleet > 0) or
               (app.player.garage and #app.player.garage > 0)
    end
end

function Travel.pickRouteType(app, route)
    if route == "land" then return "land" end
    if route == "water" then return "water" end
    -- "both": auto-pick based on fleet strength
    local hasFleet = app.player.fleet and #app.player.fleet > 0
    local hasGarage = app.player.garage and #app.player.garage > 0
    if hasFleet and not hasGarage then return "water" end
    if hasGarage and not hasFleet then return "land" end
    local waterFP = Fleet.getTotalFirepower(app.player.fleet)
    local landFP = Fleet.getTotalFirepower(app.player.garage or {})
    if waterFP >= landFP then return "water" else return "land" end
end

function Travel.begin(app, fromId, toId, routeType)
    local from = findLandmarkById(fromId)
    local to = findLandmarkById(toId)

    -- Determine route type if not provided
    if not routeType then
        -- Find the connection to get route info
        local landmark = findLandmarkById(fromId)
        local connRoute = "both"
        if landmark then
            for _, conn in ipairs(landmark.connections) do
                if type(conn) == "string" then
                    if conn == toId then break end
                else
                    if conn.id == toId then
                        connRoute = conn.route or "both"
                        break
                    end
                end
            end
        end
        routeType = Travel.pickRouteType(app, connRoute)
    end

    -- Select event table based on route type, scale combat weight by day
    local baseEvents = (routeType == "land") and Data.landTravelEvents or Data.travelEvents
    local combatWeight = math.min(55, 25 + app.world.day * 3)
    local eventTable = {}
    for _, e in ipairs(baseEvents) do
        local entry = { id = e.id, name = e.name, weight = e.weight, type = e.type,
            description = e.description, lootCashMin = e.lootCashMin, lootCashMax = e.lootCashMax }
        if e.type == "combat" then
            entry.weight = combatWeight
        end
        eventTable[#eventTable + 1] = entry
    end
    local event = weightedPick(app.rng, eventTable)

    -- If storm/flat tire, pick a random connected landmark of the origin instead
    local actualDestination = toId
    if event.type == "storm" then
        local fromLandmark = findLandmarkById(fromId)
        local options = {}
        for _, conn in ipairs(fromLandmark.connections) do
            local connId = type(conn) == "string" and conn or conn.id
            local connRoute = type(conn) == "string" and "both" or (conn.route or "both")
            if connId ~= toId then
                -- Only redirect to connections matching route type
                if connRoute == routeType or connRoute == "both" then
                    options[#options + 1] = connId
                end
            end
        end
        if #options > 0 then
            actualDestination = options[app.rng:random(1, #options)]
        end
    end

    local enemyTemplate = nil
    if event.type == "combat" then
        if routeType == "land" then
            enemyTemplate = pickBanditForDay(app.world.day, app.rng)
        else
            enemyTemplate = pickPirateForDay(app.world.day, app.rng)
        end
    end

    -- Jimmy: 40% faster land travel
    local travelDuration = 1.5
    if app.player.characterId == "jimmy" and routeType == "land" then
        travelDuration = 0.9
    end

    app.travel = {
        fromId = fromId,
        toId = toId,
        actualDestination = actualDestination,
        fromLandmark = from,
        toLandmark = to,
        event = event,
        pirate = enemyTemplate,
        routeType = routeType,
        state = "traveling",   -- traveling, event_shown, combat, arriving
        timer = 0,
        travelDuration = travelDuration,
        progress = 0,          -- 0 to 1 animation
        eventShown = false,
    }

    app.mode = "traveling"
end

function Travel.update(app, dt)
    local t = app.travel
    if not t then return end

    if t.state == "traveling" then
        t.timer = t.timer + dt
        t.progress = math.min(1, t.timer / t.travelDuration)

        if t.progress >= 1 then
            if t.event.type == "safe" then
                Travel.arrive(app)
            else
                t.state = "event_shown"
            end
        end
    end
end

function Travel.handleEventDismiss(app)
    local t = app.travel
    if not t or t.state ~= "event_shown" then return end

    if t.event.type == "combat" and t.pirate then
        -- Transition to combat
        t.state = "combat"
        local Combat = require("src.combat")
        Combat.begin(app, t.pirate, t.routeType)
    elseif t.event.type == "storm" then
        Travel.arrive(app)
    elseif t.event.type == "loot" then
        local reward = app.rng:random(t.event.lootCashMin or 20, t.event.lootCashMax or 120)
        app.player.cash = app.player.cash + reward
        Travel.arrive(app)
    else
        Travel.arrive(app)
    end
end

function Travel.arrive(app)
    local t = app.travel
    local dest = t.actualDestination or t.toId
    app.player.currentLandmarkId = dest
    app.travel = nil
    app.mode = "landmark"

    -- Cat Tank heals on arrival
    if app.player.catTank then
        local catTemplate = Data.ships.cat_tank or Data.cars.cat_tank
        if catTemplate then
            app.player.catTank.hullHP = catTemplate.hullHP
        end
    end

    -- Contraband check on arrival
    if app.world.contraband then
        local Contraband = require("src.contraband")
        local result = Contraband.checkOnEntry(app.player, app.world.contraband, dest, app.rng)
        if result.confiscated then
            local goodNames = {}
            for goodId, _ in pairs(result.goods or {}) do
                for _, g in ipairs(Data.goods) do
                    if g.id == goodId then goodNames[#goodNames + 1] = g.name break end
                end
            end
            app.overlayMessage = {
                title = "Contraband Confiscated!",
                body = "Authorities seized: " .. table.concat(goodNames, ", ") .. ". Fine: $" .. (result.fine or 50),
            }
        elseif result.smuggled then
            app:addNotification("Contraband slipped past inspection.")
        end
    end
end

return Travel
