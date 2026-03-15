local Data = require("src.data")

local Fishing = {}

local function weightedPick(rng, options)
    local total = 0
    for _, option in ipairs(options) do
        total = total + option.rarity
    end

    local roll = rng:random() * total
    local running = 0
    for _, option in ipairs(options) do
        running = running + option.rarity
        if roll <= running then
            return option
        end
    end

    return options[#options]
end

-- Fish movement AI
local function updateFishPosition(mini, dt)
    local behavior = mini.target.behavior or "steady"
    local difficulty = mini.target.difficulty

    if behavior == "lazy" then
        local speed = 0.3 + difficulty * 0.2
        mini.fishPos = mini.fishPos + math.sin(mini.fishTimer * speed * 2) * speed * dt
        mini.fishTimer = mini.fishTimer + dt

    elseif behavior == "steady" then
        local speed = 0.5 + difficulty * 0.3
        mini.fishPos = mini.fishPos + math.sin(mini.fishTimer * speed * 2.5) * speed * dt
        mini.fishTimer = mini.fishTimer + dt
        -- Slight random drift
        mini.fishPos = mini.fishPos + (math.sin(mini.fishTimer * 7.3) * 0.05 * dt)

    elseif behavior == "darting" then
        -- Slow base movement with sudden darts
        local baseSpeed = 0.3
        mini.fishPos = mini.fishPos + math.sin(mini.fishTimer * baseSpeed * 2) * baseSpeed * dt
        mini.fishTimer = mini.fishTimer + dt

        mini.dartTimer = mini.dartTimer - dt
        if mini.dartTimer <= 0 then
            -- Dart to a random position
            mini.dartTarget = 0.1 + math.random() * 0.8
            mini.dartTimer = 2 + math.random() * 2
        end
        -- Move toward dart target
        if mini.dartTarget then
            local dir = mini.dartTarget - mini.fishPos
            local dartSpeed = 1.5 + difficulty * 0.5
            mini.fishPos = mini.fishPos + dir * math.min(1, dartSpeed * dt)
        end

    elseif behavior == "frantic" then
        local speed = 0.8 + difficulty * 0.4
        mini.fishTimer = mini.fishTimer + dt

        mini.dartTimer = mini.dartTimer - dt
        if mini.dartTimer <= 0 then
            mini.dartTarget = 0.1 + math.random() * 0.8
            mini.dartTimer = 0.3 + math.random() * 0.7
        end
        if mini.dartTarget then
            local dir = mini.dartTarget - mini.fishPos
            mini.fishPos = mini.fishPos + dir * math.min(1, speed * 2 * dt)
        end
        -- Rapid oscillation
        mini.fishPos = mini.fishPos + math.sin(mini.fishTimer * speed * 8) * 0.15 * dt
    end

    -- Clamp fish position
    mini.fishPos = math.max(0, math.min(1, mini.fishPos))
end

local function buildCandidates(app, habitat, landmarkId)
    local candidates = {}

    -- Check for per-landmark fish overrides
    local overrides = Data.fishOverrides and Data.fishOverrides[landmarkId]

    for _, fish in ipairs(Data.fish) do
        local eligible = false

        if overrides then
            -- Only allow fish in the override list
            for _, allowedId in ipairs(overrides) do
                if fish.id == allowedId then eligible = true break end
            end
        elseif fish.habitat == habitat then
            eligible = true
        elseif fish.migratory and habitat == "freshwater" then
            local dayInCycle = app.world.day % Data.MIGRATION_CYCLE
            if dayInCycle >= Data.MIGRATION_START and dayInCycle <= Data.MIGRATION_END then
                eligible = true
            end
        end

        if eligible then
            candidates[#candidates + 1] = fish
        end
    end

    -- Lucky lure boosts rare fish
    local luckyLures = (app.player.items and app.player.items.lucky_lure) or 0
    if luckyLures > 0 then
        for _, c in ipairs(candidates) do
            if c.rarity < 0.7 then
                c.rarity = c.rarity * (1 + 0.25 * luckyLures)
            end
        end
    end

    return candidates
end

function Fishing.start(app, habitat, landmarkId)
    landmarkId = landmarkId or app.player.currentLandmarkId
    local candidates = buildCandidates(app, habitat, landmarkId)
    local target = weightedPick(app.rng, candidates)

    -- Initialize discovery tracking if needed
    app.player.discoveredFish = app.player.discoveredFish or {}

    -- Check if this fish has been discovered
    local discovered = app.player.discoveredFish[target.id] or false

    app.fishing = {
        active = true,
        habitat = habitat,
        landmarkId = landmarkId,
        candidates = candidates,
        target = target,
        discovered = discovered,
        phase = "cast",  -- "cast" or "reel"
        -- Cast phase
        marker = 0.0,
        direction = 1,
        castTime = 0,
        splashTime = nil,
        -- Reel phase
        fishPos = 0.5,
        fishTimer = 0,
        dartTimer = 2 + math.random() * 2,
        dartTarget = nil,
        reelZonePos = 0.5,
        reeling = false,
        progress = 0,
        outsideTimer = 0,
        result = nil,
    }
    app.mode = "fishing"
end

function Fishing.update(app, dt)
    local mini = app.fishing
    if not mini or not mini.active then
        return
    end

    if mini.phase == "cast" then
        mini.castTime = (mini.castTime or 0) + dt
        -- Bounce power meter 0→1→0
        local speed = 0.8
        mini.marker = mini.marker + speed * dt * mini.direction
        if mini.marker >= 1 then
            mini.marker = 1
            mini.direction = -1
        elseif mini.marker <= 0 then
            mini.marker = 0
            mini.direction = 1
        end

    elseif mini.phase == "reel" then
        local difficulty = mini.target.difficulty

        -- Move fish
        updateFishPosition(mini, dt)

        -- Move reel zone
        if mini.reeling then
            mini.reelZonePos = mini.reelZonePos + 0.8 * dt
        else
            mini.reelZonePos = mini.reelZonePos - 0.4 * dt
        end
        mini.reelZonePos = math.max(0, math.min(1, mini.reelZonePos))

        -- Reel zone size
        local zoneSize = 0.25 - difficulty * 0.1

        -- Penn II X: wider zone
        if app.player.items and (app.player.items.penn_ii_x or 0) > 0 then
            zoneSize = zoneSize + 0.04
        end

        mini.reelZoneSize = zoneSize

        -- Check if fish is inside reel zone
        local zoneTop = mini.reelZonePos + zoneSize / 2
        local zoneBottom = mini.reelZonePos - zoneSize / 2
        local fishInZone = mini.fishPos >= zoneBottom and mini.fishPos <= zoneTop

        -- Update progress (higher value fish fill slower)
        local value = mini.target.value or 30
        local valueFactor = 1 - math.min(0.4, (value - 25) * 0.008)
        local fillRate = 0.15 * valueFactor
        local drainRate = 0.04 + difficulty * 0.02

        -- Penn II X: faster fill
        if app.player.items and (app.player.items.penn_ii_x or 0) > 0 then
            fillRate = fillRate + 0.03
        end

        -- Snivel: refresher fishing bonus
        if app.player.characterId == "snivel" then
            local qty = app.player.inventory.dunkin_refreshers or 0
            fillRate = fillRate + 0.01 * qty
        end

        if fishInZone then
            mini.outsideTimer = 0
            mini.progress = mini.progress + fillRate * dt
        else
            mini.outsideTimer = mini.outsideTimer + dt
            local effectiveDrain = drainRate
            if mini.outsideTimer > 1.5 then
                effectiveDrain = effectiveDrain + (mini.outsideTimer - 1.5) ^ 2 * 0.08
            end
            mini.progress = mini.progress - effectiveDrain * dt
        end

        -- Win/lose
        if mini.progress >= 1 then
            mini.active = false
            mini.result = "caught"
            app:addFishCatch(mini.target)
        elseif mini.progress <= 0 then
            mini.active = false
            mini.result = "escaped"
        end
    end
end

function Fishing.tryCast(app)
    local mini = app.fishing
    if not mini or not mini.active or mini.phase ~= "cast" then
        return
    end

    local marker = mini.marker
    -- Sweet spot: 0.6–0.8
    if marker >= 0.6 and marker <= 0.8 then
        -- Good cast — transition to reel phase
        mini.progress = 0.50
        mini.phase = "reel"
        mini.fishPos = 0.5
        mini.reelZonePos = 0.5
        mini.reeling = false
        mini.outsideTimer = 0
        mini.splashTime = nil
    else
        -- Missed the zone — fish spooked, re-roll species
        local newTarget = weightedPick(app.rng, mini.candidates)
        mini.target = newTarget
        mini.discovered = app.player.discoveredFish[newTarget.id] or false
        -- Reset cast meter
        mini.marker = 0.0
        mini.direction = 1
        mini.castTime = 0
        mini.splashTime = love.timer.getTime()
    end
end

function Fishing.setReeling(app, isReeling)
    local mini = app.fishing
    if not mini or not mini.active or mini.phase ~= "reel" then
        return
    end
    mini.reeling = isReeling
end

return Fishing
