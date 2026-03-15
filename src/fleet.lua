local Data = require("src.data")

local Fleet = {}

function Fleet.getVehicleTemplate(vehicleId)
    return Data.ships[vehicleId] or Data.cars[vehicleId]
end

function Fleet.isCarId(vehicleId)
    return Data.cars[vehicleId] ~= nil
end

function Fleet.newPlayerFleet()
    local template = Data.ships.rowboat
    return {
        {
            shipId = "rowboat",
            cannons = 1,
            hullHP = template.hullHP,
            maxHP = template.hullHP,
        },
    }
end

function Fleet.newPlayerGarage()
    local template = Data.cars.mustang_98
    return {
        {
            shipId = "mustang_98",
            cannons = 1,
            hullHP = template.hullHP,
            maxHP = template.hullHP,
        },
    }
end

function Fleet.getShipTemplate(shipId)
    return Fleet.getVehicleTemplate(shipId)
end

function Fleet.addShip(fleet, vehicleId, maxSize)
    maxSize = maxSize or Data.MAX_FLEET_SIZE
    if #fleet >= maxSize then
        return false, "Fleet is full"
    end
    local template = Fleet.getVehicleTemplate(vehicleId)
    if not template then
        return false, "Unknown vehicle"
    end
    fleet[#fleet + 1] = {
        shipId = vehicleId,
        cannons = math.min(1, template.maxCannons),
        hullHP = template.hullHP,
        maxHP = template.hullHP,
    }
    return true
end

function Fleet.removeShip(fleet, index)
    if #fleet <= 1 then
        return false, "Need at least one vehicle"
    end
    if index < 1 or index > #fleet then
        return false, "Invalid vehicle"
    end
    table.remove(fleet, index)
    return true
end

function Fleet.equipCannon(fleet, shipIndex, count)
    local ship = fleet[shipIndex]
    if not ship then return false, "Invalid vehicle" end
    local template = Fleet.getVehicleTemplate(ship.shipId)
    local newCannons = ship.cannons + count
    if newCannons < 0 then
        return false, "Can't remove more than equipped"
    end
    if newCannons > template.maxCannons then
        return false, "Max weapons reached"
    end
    ship.cannons = newCannons
    return true
end

function Fleet.getShipCargoCapacity(ship)
    local template = Fleet.getVehicleTemplate(ship.shipId)
    return math.max(0, template.cargoCapacity - ship.cannons * Data.CANNON_CARGO_COST)
end

function Fleet.getTotalCargoCapacity(fleet)
    local total = 0
    for _, ship in ipairs(fleet) do
        total = total + Fleet.getShipCargoCapacity(ship)
    end
    return total
end

function Fleet.getTotalFirepower(fleet)
    local total = 0
    for _, ship in ipairs(fleet) do
        total = total + ship.cannons
    end
    return total
end

function Fleet.getFleetHP(fleet)
    local current, max = 0, 0
    for _, ship in ipairs(fleet) do
        current = current + ship.hullHP
        max = max + ship.maxHP
    end
    return current, max
end

function Fleet.repairShip(ship, amount)
    local healed = math.min(amount, ship.maxHP - ship.hullHP)
    ship.hullHP = ship.hullHP + healed
    return healed
end

function Fleet.repairAll(fleet)
    for _, ship in ipairs(fleet) do
        ship.hullHP = ship.maxHP
    end
end

function Fleet.getRepairCost(fleet)
    local cost = 0
    for _, ship in ipairs(fleet) do
        local missing = ship.maxHP - ship.hullHP
        cost = cost + missing * 2
    end
    return cost
end

function Fleet.isDestroyed(fleet)
    for _, ship in ipairs(fleet) do
        if ship.hullHP > 0 then
            return false
        end
    end
    return true
end

function Fleet.buildEnemyFleet(pirateTemplate)
    local fleet = {}
    for _, entry in ipairs(pirateTemplate.ships) do
        local template = Fleet.getVehicleTemplate(entry.shipId)
        for _ = 1, entry.count do
            fleet[#fleet + 1] = {
                shipId = entry.shipId,
                cannons = entry.cannons,
                hullHP = template.hullHP,
                maxHP = template.hullHP,
            }
        end
    end
    return fleet
end

function Fleet.getAliveShips(fleet)
    local alive = {}
    for i, ship in ipairs(fleet) do
        if ship.hullHP > 0 then
            alive[#alive + 1] = { index = i, ship = ship }
        end
    end
    return alive
end

return Fleet
