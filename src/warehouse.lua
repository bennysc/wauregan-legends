local Data = require("src.data")

local Warehouse = {}

function Warehouse.initForLandmarks()
    local warehouses = {}
    for _, landmark in ipairs(Data.landmarks) do
        if landmark.services.warehouse then
            warehouses[landmark.id] = {
                owned = false,
                inventory = {},
                capacity = Data.warehouseBaseCapacity,
                pendingShipments = {},
            }
        end
    end
    return warehouses
end

function Warehouse.purchase(player, warehouse)
    if warehouse.owned then
        return false, "Already owned"
    end
    if player.cash < Data.warehousePurchaseCost then
        return false, "Not enough cash"
    end
    player.cash = player.cash - Data.warehousePurchaseCost
    warehouse.owned = true
    return true
end

function Warehouse.getUsed(warehouse)
    local used = 0
    for _, qty in pairs(warehouse.inventory) do
        used = used + qty
    end
    return used
end

function Warehouse.store(player, warehouse, goodId, quantity)
    if not warehouse.owned then return 0 end
    local available = player.inventory[goodId] or 0
    quantity = math.min(quantity, available)
    local space = warehouse.capacity - Warehouse.getUsed(warehouse)
    quantity = math.min(quantity, space)
    if quantity <= 0 then return 0 end

    player.inventory[goodId] = available - quantity
    if player.inventory[goodId] <= 0 then
        player.inventory[goodId] = nil
    end
    warehouse.inventory[goodId] = (warehouse.inventory[goodId] or 0) + quantity
    return quantity
end

function Warehouse.retrieve(player, warehouse, goodId, quantity, maxCargo, currentCargo)
    if not warehouse.owned then return 0 end
    local stored = warehouse.inventory[goodId] or 0
    quantity = math.min(quantity, stored)
    local cargoRoom = maxCargo - currentCargo
    quantity = math.min(quantity, cargoRoom)
    if quantity <= 0 then return 0 end

    warehouse.inventory[goodId] = stored - quantity
    if warehouse.inventory[goodId] <= 0 then
        warehouse.inventory[goodId] = nil
    end
    player.inventory[goodId] = (player.inventory[goodId] or 0) + quantity
    return quantity
end

function Warehouse.expand(player, warehouse)
    if not warehouse.owned then
        return false, "Must purchase warehouse first"
    end
    if warehouse.capacity >= Data.warehouseMaxCapacity then
        return false, "Already at max capacity"
    end
    if player.cash < Data.warehouseExpandCost then
        return false, "Not enough cash"
    end
    player.cash = player.cash - Data.warehouseExpandCost
    warehouse.capacity = warehouse.capacity + Data.warehouseExpandAmount
    return true
end

function Warehouse.dailyUpkeep(player, warehouses)
    local totalCost = 0
    for _, warehouse in pairs(warehouses) do
        if warehouse.owned and Warehouse.getUsed(warehouse) > 0 then
            totalCost = totalCost + Data.warehouseUpkeepPerDay
        end
    end
    player.cash = player.cash - totalCost
    return totalCost
end

function Warehouse.sendGoods(player, warehouse, goodId, qty, arrivalDay)
    if not warehouse.owned then return false end
    local space = warehouse.capacity - Warehouse.getUsed(warehouse)
    qty = math.min(qty, space)
    if qty <= 0 then return false end

    -- Remove from player inventory
    local available = player.inventory[goodId] or 0
    qty = math.min(qty, available)
    if qty <= 0 then return false end
    player.inventory[goodId] = available - qty
    if player.inventory[goodId] <= 0 then
        player.inventory[goodId] = nil
    end

    warehouse.pendingShipments = warehouse.pendingShipments or {}
    warehouse.pendingShipments[#warehouse.pendingShipments + 1] = {
        goodId = goodId,
        quantity = qty,
        arrivesOnDay = arrivalDay,
        type = "inbound",
    }
    return true
end

function Warehouse.sellRemote(warehouse, world, goodId, qty, landmarkId, arrivalDay)
    if not warehouse.owned then return false end
    local stored = warehouse.inventory[goodId] or 0
    qty = math.min(qty, stored)
    if qty <= 0 then return false end

    -- Remove from warehouse
    warehouse.inventory[goodId] = stored - qty
    if warehouse.inventory[goodId] <= 0 then
        warehouse.inventory[goodId] = nil
    end

    -- Calculate sale price at target landmark
    local Economy = require("src.economy")
    local unitPrice = Economy.getPrice(world, landmarkId, goodId)
    local totalCash = unitPrice * qty

    warehouse.pendingShipments = warehouse.pendingShipments or {}
    warehouse.pendingShipments[#warehouse.pendingShipments + 1] = {
        cash = totalCash,
        arrivesOnDay = arrivalDay,
        type = "payment",
    }
    return true
end

function Warehouse.processPendingShipments(player, warehouses, currentDay)
    local notifications = {}
    for warehouseId, warehouse in pairs(warehouses) do
        if warehouse.pendingShipments then
            local remaining = {}
            for _, shipment in ipairs(warehouse.pendingShipments) do
                if currentDay >= shipment.arrivesOnDay then
                    if shipment.type == "inbound" then
                        warehouse.inventory[shipment.goodId] = (warehouse.inventory[shipment.goodId] or 0) + shipment.quantity
                        notifications[#notifications + 1] = "Shipment arrived at " .. warehouseId .. ": " .. shipment.quantity .. "x goods"
                    elseif shipment.type == "payment" then
                        player.cash = player.cash + shipment.cash
                        notifications[#notifications + 1] = "Payment received: $" .. shipment.cash
                    end
                else
                    remaining[#remaining + 1] = shipment
                end
            end
            warehouse.pendingShipments = remaining
        end
    end
    return notifications
end

function Warehouse.getPendingInbound(warehouse)
    local pending = {}
    for _, shipment in ipairs(warehouse.pendingShipments or {}) do
        pending[#pending + 1] = shipment
    end
    return pending
end

return Warehouse
