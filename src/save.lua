local Data = require("src.data")
local Economy = require("src.economy")
local Fleet = require("src.fleet")
local Warehouse = require("src.warehouse")
local Contraband = require("src.contraband")
local Json = require("src.json")

local Save = {}

local function copyTable(source)
    local result = {}
    for key, value in pairs(source or {}) do
        if type(value) == "table" then
            result[key] = copyTable(value)
        else
            result[key] = value
        end
    end
    return result
end

function Save.newProfile(rng, characterId)
    characterId = characterId or "snivel"
    local char = Data.characters[characterId]

    -- Build fleet from character data
    local fleet = {}
    for _, shipId in ipairs(char.startingFleet) do
        Fleet.addShip(fleet, shipId)
    end

    -- Build garage from character data
    local garage = {}
    for _, carId in ipairs(char.startingGarage) do
        Fleet.addShip(garage, carId)
    end

    -- Build items from character data
    local items = {}
    for itemId, qty in pairs(char.startingItems) do
        items[itemId] = qty
    end

    -- Build starting inventory (trade goods) from character data
    local inventory = {}
    if char.startingInventory then
        for goodId, qty in pairs(char.startingInventory) do
            inventory[goodId] = qty
        end
    end

    -- Cat Tank for Downzee (personal combat companion)
    local catTank = nil
    if char.hasCatTank then
        local catTemplate = Data.ships.cat_tank or Data.cars.cat_tank
        if catTemplate then
            catTank = {
                shipId = "cat_tank",
                cannons = 2,
                hullHP = catTemplate.hullHP,
                maxHP = catTemplate.hullHP,
            }
        end
    end

    local profile = {
        player = {
            characterId = characterId,
            cash = char.startingCash,
            inventory = inventory,
            costBasis = {},
            fishInventory = {},
            fleet = fleet,
            garage = garage,
            catTank = catTank,
            currentLandmarkId = char.startingLandmarkId,
            unlockedLandmarks = { [char.startingLandmarkId] = true },
            fishingStats = { caught = 0, escaped = 0, earnings = 0 },
            discoveredFish = {},
            bankBalance = 0,
            debt = 0,
            items = items,
        },
        world = {
            day = 1,
            hour = 6,  -- 6 AM start, day ends at 18 (6 PM) = 12 hours
            market = Economy.rollMarkets(1, rng, 0),
            warehouses = Warehouse.initForLandmarks(),
            contraband = Contraband.init(rng),
        },
        saveVersion = 6,
    }

    -- Grant starting warehouse if character has one
    if char.startingWarehouse and profile.world.warehouses[char.startingWarehouse] then
        profile.world.warehouses[char.startingWarehouse].owned = true
    end

    return profile
end

function Save.serialize(app)
    return Json.encode({
        player = copyTable(app.player),
        world = copyTable(app.world),
        saveVersion = 6,
    })
end

function Save.restore(text)
    local data = Json.decode(text)

    -- Migrate v1 saves
    if not data.saveVersion or data.saveVersion < 2 then
        data = Save.migrateV1(data)
    end

    -- Migrate v2 saves
    if data.saveVersion < 3 then
        data = Save.migrateV2(data)
    end

    -- Migrate v3 saves
    if data.saveVersion < 4 then
        data = Save.migrateV3(data)
    end

    -- Migrate v4 saves
    if data.saveVersion < 5 then
        data = Save.migrateV4(data)
    end

    -- Migrate v5 saves
    if data.saveVersion < 6 then
        data = Save.migrateV5(data)
    end

    return data
end

function Save.migrateV1(data)
    local player = data.player or {}
    local world = data.world or {}

    -- Convert vehicle to fleet
    if player.vehicleId and not player.fleet then
        player.fleet = Fleet.newPlayerFleet()
    end
    player.vehicleId = nil
    player.x = nil
    player.y = nil

    -- Set current landmark
    if not player.currentLandmarkId then
        player.currentLandmarkId = Data.startingLandmarkId
    end

    -- Add missing player fields
    player.bankBalance = player.bankBalance or 0
    player.debt = player.debt or 0
    player.items = player.items or {}
    player.fishInventory = player.fishInventory or {}
    player.fishingStats = player.fishingStats or { caught = 0, escaped = 0, earnings = 0 }
    player.discoveredFish = player.discoveredFish or {}
    player.fleet = player.fleet or Fleet.newPlayerFleet()

    -- Add missing world fields
    world.warehouses = world.warehouses or Warehouse.initForLandmarks()
    local rng = love.math.newRandomGenerator(os.time())
    world.contraband = world.contraband or Contraband.init(rng)

    -- Clear old traveled field
    world.traveled = nil

    data.player = player
    data.world = world
    data.saveVersion = 2
    return data
end

function Save.migrateV2(data)
    local player = data.player or {}

    -- Add garage if missing
    player.garage = player.garage or Fleet.newPlayerGarage()

    -- Rename dunkin_cold_brew → dunkin_refreshers in player inventory
    if player.inventory and player.inventory.dunkin_cold_brew then
        player.inventory.dunkin_refreshers = (player.inventory.dunkin_refreshers or 0) + player.inventory.dunkin_cold_brew
        player.inventory.dunkin_cold_brew = nil
    end

    -- Rename in all warehouse inventories
    local world = data.world or {}
    if world.warehouses then
        for _, warehouse in pairs(world.warehouses) do
            if warehouse.inventory and warehouse.inventory.dunkin_cold_brew then
                warehouse.inventory.dunkin_refreshers = (warehouse.inventory.dunkin_refreshers or 0) + warehouse.inventory.dunkin_cold_brew
                warehouse.inventory.dunkin_cold_brew = nil
            end
        end
    end

    data.player = player
    data.world = world
    data.saveVersion = 3
    return data
end

function Save.migrateV3(data)
    local player = data.player or {}

    -- Add characterId if missing (default to snivel for legacy saves)
    player.characterId = player.characterId or "snivel"

    data.player = player
    data.saveVersion = 4
    return data
end

function Save.migrateV4(data)
    local world = data.world or {}

    -- Add hour-of-day tracking
    world.hour = world.hour or 6

    data.world = world
    data.saveVersion = 5
    return data
end

function Save.migrateV5(data)
    local player = data.player or {}
    local world = data.world or {}

    -- Add cost basis tracking
    player.costBasis = player.costBasis or {}

    -- Existing warehouses get owned = true (grandfathered), pendingShipments = {}
    if world.warehouses then
        for _, warehouse in pairs(world.warehouses) do
            if warehouse.owned == nil then
                warehouse.owned = true
            end
            warehouse.pendingShipments = warehouse.pendingShipments or {}
        end
    end

    -- Market prices: convert number → { price = val, stock = 99, traded = 0 }
    if world.market and world.market.prices then
        for _, goods in pairs(world.market.prices) do
            for goodId, val in pairs(goods) do
                if type(val) == "number" then
                    goods[goodId] = { price = val, stock = 99, traded = 0 }
                end
            end
        end
    end

    data.player = player
    data.world = world
    data.saveVersion = 6
    return data
end

return Save
