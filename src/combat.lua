local Data = require("src.data")
local Fleet = require("src.fleet")

local Combat = {}

function Combat.begin(app, pirateTemplate, routeType)
    routeType = routeType or (app.travel and app.travel.routeType) or "water"

    local playerFleet
    if routeType == "land" then
        playerFleet = app.player.garage
    else
        playerFleet = app.player.fleet
    end

    -- Build combat fleet: copy refs + inject Cat Tank for Downzee
    local combatFleet = {}
    for _, ship in ipairs(playerFleet) do
        combatFleet[#combatFleet + 1] = ship
    end
    if app.player.catTank and app.player.catTank.hullHP > 0 then
        combatFleet[#combatFleet + 1] = app.player.catTank
    end
    playerFleet = combatFleet

    local enemyFleet = Fleet.buildEnemyFleet(pirateTemplate)

    -- Position ships vertically
    local playerPositions = {}
    for i = 1, #playerFleet do
        playerPositions[i] = 140 + (i - 1) * 60
    end

    local enemyPositions = {}
    for i = 1, #enemyFleet do
        enemyPositions[i] = 140 + (i - 1) * 60
    end

    -- Cannon reload timers (player shoots first)
    local playerTimers = {}
    for i = 1, #playerFleet do
        playerTimers[i] = Data.cannonFireInterval * (0.2 + app.rng:random() * 0.3)
    end
    local enemyTimers = {}
    local enemyInterval = Data.enemyFireInterval or Data.cannonFireInterval
    for i = 1, #enemyFleet do
        enemyTimers[i] = enemyInterval * (0.7 + app.rng:random() * 0.5)
    end

    -- Combat labels based on route type
    local labels
    if routeType == "land" then
        labels = { enemy = "bandits", weapon = "guns" }
    else
        labels = { enemy = "pirates", weapon = "cannons" }
    end

    app.combat = {
        active = true,
        pirate = pirateTemplate,
        playerFleet = playerFleet,
        enemyFleet = enemyFleet,
        playerPositions = playerPositions,
        enemyPositions = enemyPositions,
        playerTimers = playerTimers,
        enemyTimers = enemyTimers,
        projectiles = {},
        targetMode = "closest",
        result = nil,
        fleeing = false,
        fleeTimer = 0,
        fleeDuration = 3.0,
        message = pirateTemplate.name .. " attacks!",
        routeType = routeType,
        labels = labels,
    }

    app.mode = "combat"
end

local function pickTarget(fleet, positions, mode, rng)
    local alive = Fleet.getAliveShips(fleet)
    if #alive == 0 then return nil end

    if mode == "weakest" then
        table.sort(alive, function(a, b) return a.ship.hullHP < b.ship.hullHP end)
        return alive[1]
    elseif mode == "strongest" then
        table.sort(alive, function(a, b) return a.ship.hullHP > b.ship.hullHP end)
        return alive[1]
    elseif type(mode) == "number" then
        for _, entry in ipairs(alive) do
            if entry.index == mode then return entry end
        end
        return alive[1]
    else
        -- closest = first alive
        return alive[1]
    end
end

function Combat.update(app, dt)
    local c = app.combat
    if not c or not c.active then return end

    -- Flee timer
    if c.fleeing then
        c.fleeTimer = c.fleeTimer + dt
        if c.fleeTimer >= c.fleeDuration then
            c.active = false
            c.result = "fled"
            c.message = "You escaped, but lost some cargo."
            return
        end
    end

    -- Player ships fire
    local playerAlive = Fleet.getAliveShips(c.playerFleet)
    local enemyAlive = Fleet.getAliveShips(c.enemyFleet)

    if #enemyAlive == 0 then
        c.active = false
        c.result = "victory"
        local reward = app.rng:random(c.pirate.cashReward[1], c.pirate.cashReward[2])
        app.player.cash = app.player.cash + reward
        c.message = "Victory! Looted $" .. reward .. " from the " .. c.pirate.name .. "."
        return
    end

    if #playerAlive == 0 then
        c.active = false
        c.result = "defeat"
        c.message = "Your fleet was destroyed!"
        return
    end

    -- Auto-fire for player ships
    for _, entry in ipairs(playerAlive) do
        local i = entry.index
        local ship = entry.ship
        if ship.cannons > 0 and not c.fleeing then
            c.playerTimers[i] = (c.playerTimers[i] or 0) - dt
            if c.playerTimers[i] <= 0 then
                c.playerTimers[i] = Data.cannonFireInterval
                local target = pickTarget(c.enemyFleet, c.enemyPositions, c.targetMode, app.rng)
                if target then
                    local damage = ship.cannons * Data.cannonDamage * (0.8 + app.rng:random() * 0.4)
                    -- Snivel: refresher damage buff (+5% per crate)
                    if app.player.characterId == "snivel" then
                        local qty = app.player.inventory.dunkin_refreshers or 0
                        damage = damage * (1 + 0.05 * qty)
                    end
                    damage = math.floor(damage)
                    c.projectiles[#c.projectiles + 1] = {
                        fromX = 180,
                        fromY = c.playerPositions[i] or 200,
                        toX = 1050,
                        toY = c.enemyPositions[target.index] or 200,
                        timer = 0,
                        duration = 0.4,
                        damage = damage,
                        targetFleet = "enemy",
                        targetIndex = target.index,
                    }
                end
            end
        end
    end

    -- Auto-fire for enemy ships (slower fire rate)
    local enemyReload = Data.enemyFireInterval or Data.cannonFireInterval
    for _, entry in ipairs(enemyAlive) do
        local i = entry.index
        local ship = entry.ship
        if ship.cannons > 0 then
            c.enemyTimers[i] = (c.enemyTimers[i] or 0) - dt
            if c.enemyTimers[i] <= 0 then
                c.enemyTimers[i] = enemyReload
                local target = pickTarget(c.playerFleet, c.playerPositions, "closest", app.rng)
                if target then
                    local damage = ship.cannons * Data.cannonDamage * (0.8 + app.rng:random() * 0.4)
                    damage = damage * (c.pirate.damageMultiplier or 1.0)
                    damage = math.floor(damage)
                    c.projectiles[#c.projectiles + 1] = {
                        fromX = 1050,
                        fromY = c.enemyPositions[i] or 200,
                        toX = 180,
                        toY = c.playerPositions[target.index] or 200,
                        timer = 0,
                        duration = 0.4,
                        damage = damage,
                        targetFleet = "player",
                        targetIndex = target.index,
                    }
                end
            end
        end
    end

    -- Update projectiles
    local nextProjectiles = {}
    for _, p in ipairs(c.projectiles) do
        p.timer = p.timer + dt
        if p.timer >= p.duration then
            -- Hit
            local fleet = p.targetFleet == "player" and c.playerFleet or c.enemyFleet
            local target = fleet[p.targetIndex]
            if target and target.hullHP > 0 then
                target.hullHP = math.max(0, target.hullHP - p.damage)
            end
        else
            nextProjectiles[#nextProjectiles + 1] = p
        end
    end
    c.projectiles = nextProjectiles
end

function Combat.setTarget(app, mode)
    if app.combat and app.combat.active then
        app.combat.targetMode = mode
    end
end

function Combat.tryFlee(app)
    if app.combat and app.combat.active and not app.combat.fleeing then
        app.combat.fleeing = true
        app.combat.fleeTimer = 0
        app.combat.message = "Fleeing..."
    end
end

function Combat.resolveResult(app)
    local c = app.combat
    if not c or c.active then return end

    -- Determine which fleet was in combat
    local combatFleet = c.playerFleet

    if c.result == "defeat" then
        -- Scale penalties by day (30% at day 1, full at day 14+)
        local penaltyScale = math.min(1.0, 0.3 + app.world.day * 0.05)
        -- Lose cargo and cash
        local cashLoss = math.floor(app.player.cash * Data.combatDefeatCashLoss * penaltyScale)
        app.player.cash = app.player.cash - cashLoss

        -- Remove some inventory
        local toRemove = {}
        for goodId, qty in pairs(app.player.inventory) do
            local loss = math.ceil(qty * Data.combatDefeatCargoLoss * penaltyScale)
            toRemove[goodId] = loss
        end
        for goodId, loss in pairs(toRemove) do
            app.player.inventory[goodId] = app.player.inventory[goodId] - loss
            if app.player.inventory[goodId] <= 0 then
                app.player.inventory[goodId] = nil
            end
        end

        -- Set all ships in combat fleet to 1 HP
        for _, ship in ipairs(combatFleet) do
            if ship.hullHP <= 0 then
                ship.hullHP = 1
            end
        end

        -- Cat Tank heals after defeat (loyal companion)
        if app.player.catTank then
            local catTemplate = Data.ships.cat_tank or Data.cars.cat_tank
            if catTemplate then
                app.player.catTank.hullHP = math.max(1, math.floor(catTemplate.hullHP * 0.5))
            end
        end
    elseif c.result == "fled" then
        -- Lose some cargo
        local toRemove = {}
        for goodId, qty in pairs(app.player.inventory) do
            local loss = math.ceil(qty * Data.combatFleeCargoLoss)
            if loss > 0 then
                toRemove[goodId] = loss
            end
        end
        for goodId, loss in pairs(toRemove) do
            app.player.inventory[goodId] = app.player.inventory[goodId] - loss
            if app.player.inventory[goodId] <= 0 then
                app.player.inventory[goodId] = nil
            end
        end
    end

    -- After combat, continue travel
    local Travel = require("src.travel")
    if c.result == "defeat" or c.result == "fled" then
        -- Return to origin
        app.player.currentLandmarkId = app.travel and app.travel.fromId or app.player.currentLandmarkId
        app.combat = nil
        app.travel = nil
        app.mode = "landmark"
    else
        -- Victory: continue to destination
        app.combat = nil
        if app.travel then
            Travel.arrive(app)
        else
            app.mode = "landmark"
        end
    end
end

return Combat
