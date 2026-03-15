local Data = require("src.data")

local Economy = {}

local function hasValue(list, value)
    for _, entry in ipairs(list or {}) do
        if entry == value then
            return true
        end
    end
    return false
end

local function findGood(goodId)
    for _, good in ipairs(Data.goods) do
        if good.id == goodId then
            return good
        end
    end
end

-- Build adjacency map from landmark connections
local function buildAdjacency()
    local adj = {}
    for _, landmark in ipairs(Data.landmarks) do
        adj[landmark.id] = {}
        for _, conn in ipairs(landmark.connections) do
            adj[landmark.id][conn.id] = true
        end
    end
    return adj
end

function Economy.graphDistance(fromId, toId)
    if fromId == toId then return 0 end
    local adj = buildAdjacency()
    -- BFS
    local queue = { fromId }
    local visited = { [fromId] = true }
    local dist = { [fromId] = 0 }
    local head = 1
    while head <= #queue do
        local current = queue[head]
        head = head + 1
        for neighbor, _ in pairs(adj[current] or {}) do
            if not visited[neighbor] then
                visited[neighbor] = true
                dist[neighbor] = dist[current] + 1
                if neighbor == toId then return dist[neighbor] end
                queue[#queue + 1] = neighbor
            end
        end
    end
    return math.huge -- unreachable
end

function Economy.nearestSupplier(landmarkId, goodId)
    local minDist = math.huge
    for _, landmark in ipairs(Data.landmarks) do
        if hasValue(landmark.marketProfile.supply, goodId) then
            local d = Economy.graphDistance(landmarkId, landmark.id)
            if d < minDist then minDist = d end
        end
    end
    return minDist
end

local function getDemandMultiplier(distance)
    if distance == math.huge then return Data.demandDistanceDefault end
    return Data.demandDistanceMultiplier[distance] or Data.demandDistanceDefault
end

function Economy.getAvailableGoods(netWorth)
    local available = {}
    for _, good in ipairs(Data.goods) do
        local threshold = Data.tierThresholds[good.tier] or 0
        if netWorth >= threshold then
            available[#available + 1] = good
        end
    end
    return available
end

function Economy.rollMarkets(day, rng, netWorth)
    netWorth = netWorth or 0
    local markets = {}
    local availableGoods = Economy.getAvailableGoods(netWorth)

    for _, landmark in ipairs(Data.landmarks) do
        markets[landmark.id] = {}
        local slots = Data.stockSlots[landmark.zone] or Data.stockSlots.town
        local maxGoods = rng:random(slots.minGoods, slots.maxGoods)

        -- Collect must-include goods (supply + demand lists)
        local included = {}
        local includedSet = {}
        for _, goodId in ipairs(landmark.marketProfile.supply) do
            local good = findGood(goodId)
            if good then
                local threshold = Data.tierThresholds[good.tier] or 0
                if netWorth >= threshold and not includedSet[goodId] then
                    included[#included + 1] = good
                    includedSet[goodId] = true
                end
            end
        end
        for _, goodId in ipairs(landmark.marketProfile.demand) do
            local good = findGood(goodId)
            if good then
                local threshold = Data.tierThresholds[good.tier] or 0
                if netWorth >= threshold and not includedSet[goodId] then
                    included[#included + 1] = good
                    includedSet[goodId] = true
                end
            end
        end

        -- Fill remaining slots randomly from tier-eligible goods
        local remaining = maxGoods - #included
        if remaining > 0 then
            local candidates = {}
            for _, good in ipairs(availableGoods) do
                if not includedSet[good.id] then
                    candidates[#candidates + 1] = good
                end
            end
            -- Shuffle candidates
            for i = #candidates, 2, -1 do
                local j = rng:random(1, i)
                candidates[i], candidates[j] = candidates[j], candidates[i]
            end
            for i = 1, math.min(remaining, #candidates) do
                included[#included + 1] = candidates[i]
                includedSet[candidates[i].id] = true
            end
        end

        -- Price and stock each included good
        for _, good in ipairs(included) do
            local range = good.maxPrice - good.minPrice
            local rawPrice = good.minPrice + rng:random() * range

            -- Supply modifier
            local isSupply = hasValue(landmark.marketProfile.supply, good.id)
            if isSupply then
                rawPrice = rawPrice * 0.7
            end

            -- Demand modifier (distance-scaled)
            local isDemand = hasValue(landmark.marketProfile.demand, good.id)
            if isDemand then
                local dist = Economy.nearestSupplier(landmark.id, good.id)
                local mult = getDemandMultiplier(dist)
                rawPrice = rawPrice * mult
            end

            -- Clamp to reasonable bounds
            rawPrice = math.max(good.minPrice * 0.5, math.min(good.maxPrice * 2.0, rawPrice))
            local price = math.floor(rawPrice + 0.5)

            -- Stock calculation
            local stockInfo = Data.goodBaseStock[good.tier] or Data.goodBaseStock[1]
            local stock = rng:random(stockInfo.min, stockInfo.max)
            if isSupply then
                stock = math.floor(stock * 1.5)
            elseif isDemand then
                stock = math.max(1, math.floor(stock * 0.7))
            end

            markets[landmark.id][good.id] = { price = price, stock = stock, traded = 0 }
        end
    end

    local event = Data.events[rng:random(1, #Data.events)]
    Economy.applyEvent(markets, event)

    return {
        day = day,
        event = event,
        prices = markets,
    }
end

function Economy.applyEvent(markets, event)
    if event.globalGoods then
        for _, priceTable in pairs(markets) do
            for goodId, multiplier in pairs(event.globalGoods) do
                if priceTable[goodId] then
                    priceTable[goodId].price = math.floor(priceTable[goodId].price * multiplier + 0.5)
                end
            end
        end
    end

    if event.targetLandmark and event.affectedGoods then
        if markets[event.targetLandmark] then
            for goodId, multiplier in pairs(event.affectedGoods) do
                if markets[event.targetLandmark][goodId] then
                    markets[event.targetLandmark][goodId].price = math.floor(markets[event.targetLandmark][goodId].price * multiplier + 0.5)
                end
            end
        end
    end

    if event.secondaryLandmark and event.affectedGoods then
        if markets[event.secondaryLandmark] then
            for goodId, multiplier in pairs(event.affectedGoods) do
                if markets[event.secondaryLandmark][goodId] then
                    markets[event.secondaryLandmark][goodId].price = math.floor(markets[event.secondaryLandmark][goodId].price * multiplier + 0.5)
                end
            end
        end
    end
end

function Economy.getPrice(world, landmarkId, goodId)
    if world.market.prices[landmarkId] and world.market.prices[landmarkId][goodId] then
        local entry = world.market.prices[landmarkId][goodId]
        if type(entry) == "table" then
            return entry.price
        end
        return entry
    end
    local good = findGood(goodId)
    return good and math.floor((good.minPrice + good.maxPrice) / 2) or 0
end

function Economy.getStock(world, landmarkId, goodId)
    if world.market.prices[landmarkId] and world.market.prices[landmarkId][goodId] then
        local entry = world.market.prices[landmarkId][goodId]
        if type(entry) == "table" then
            return math.max(0, entry.stock - entry.traded)
        end
    end
    return 0
end

function Economy.recordTrade(world, landmarkId, goodId, qty)
    if world.market.prices[landmarkId] and world.market.prices[landmarkId][goodId] then
        local entry = world.market.prices[landmarkId][goodId]
        if type(entry) == "table" then
            entry.traded = (entry.traded or 0) + qty
        end
    end
end

function Economy.getCargoUsage(inventory)
    local used = 0
    for goodId, quantity in pairs(inventory) do
        local good = findGood(goodId)
        if good then
            used = used + good.size * quantity
        end
    end
    return used
end

function Economy.getNetWorth(player, world)
    local worth = player.cash
    worth = worth + (player.bankBalance or 0)
    worth = worth - (player.debt or 0)

    -- Inventory value (use average price)
    for goodId, qty in pairs(player.inventory) do
        local good = findGood(goodId)
        if good then
            worth = worth + math.floor((good.minPrice + good.maxPrice) / 2) * qty
        end
    end

    -- Warehouse value
    if world and world.warehouses then
        for _, warehouse in pairs(world.warehouses) do
            for goodId, qty in pairs(warehouse.inventory or {}) do
                local good = findGood(goodId)
                if good then
                    worth = worth + math.floor((good.minPrice + good.maxPrice) / 2) * qty
                end
            end
        end
    end

    -- Vehicle values (50% of purchase price)
    local Fleet = require("src.fleet")
    local fleets = { player.fleet, player.garage }
    for _, fleet in ipairs(fleets) do
        if fleet then
            for _, ship in ipairs(fleet) do
                local template = Fleet.getVehicleTemplate(ship.shipId)
                if template then
                    worth = worth + math.floor(template.price * 0.5)
                end
            end
        end
    end

    return worth
end

return Economy
