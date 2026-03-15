local Data = require("src.data")
local Economy = require("src.economy")
local Fleet = require("src.fleet")
local Fishing = require("src.fishing")
local Travel = require("src.travel")
local Combat = require("src.combat")
local Bank = require("src.bank")
local Warehouse = require("src.warehouse")
local Moneylender = require("src.moneylender")
local Contraband = require("src.contraband")
local Save = require("src.save")
local UI = require("src.ui")
local Input = require("src.input")
local MapCanvas = require("src.mapcanvas")

local App = {}
App.__index = App

local function findLandmarkById(id)
    for _, landmark in ipairs(Data.landmarks) do
        if landmark.id == id then return landmark end
    end
end

local function fishInventoryId(fish)
    return "fish:" .. fish.id
end

-- =============================================================================
-- Construction
-- =============================================================================

function App.new()
    local self = setmetatable({}, App)
    self.rng = love.math.newRandomGenerator(os.time())
    self.fonts = {
        small = love.graphics.newFont(14),
        body = love.graphics.newFont(18),
        title = love.graphics.newFont(32),
    }
    self.screen = { width = 1280, height = 720 }
    self.notifications = {}
    self.overlayMessage = nil
    self.diary = {}
    self.diaryScroll = 0
    self.diaryOpen = false
    self.menuIndex = 1
    self.shopIndex = 1
    self.shipyardFleetIndex = 1
    self.shipyardBuyIndex = 1
    self.shipyardMode = "fleet"  -- "fleet" or "buy"
    self.shipyardCategory = "boats" -- "boats" or "cars"
    self.warehouseIndex = 1
    self.charSelectIndex = 1
    self.mode = "menu"
    self.travel = nil
    self.combat = nil
    self.fishing = nil
    -- Map zoom/pan state
    self.mapZoom = 1.0
    self.mapCamX = 640  -- center of virtual screen
    self.mapCamY = 360
    self.mapDragging = false
    self.mapDragLastX = 0
    self.mapDragLastY = 0
    self:newGame()
    MapCanvas.generate(30, 45, 1220, 630)
    self:centerMapOnPlayer()
    self.mode = "menu"
    return self
end

function App:newGame(characterId)
    local profile = Save.newProfile(self.rng, characterId)
    self.player = profile.player
    self.world = profile.world
    self.travel = nil
    self.combat = nil
    self.fishing = nil
    self.diary = {}
    self.diaryScroll = 0
    self:addDiary(self.world.market.event.description, "event")
end

-- =============================================================================
-- Helpers
-- =============================================================================

function App:addNotification(text)
    self:addDiary(text)
end

function App:addDiary(text, category)
    category = category or "action"
    local day = self.world and self.world.day or 1
    self.diary[#self.diary + 1] = {
        day = day,
        text = text,
        category = category,
    }
    -- Auto-scroll to newest entry
    self.diaryScroll = math.max(0, #self.diary - 20)
end

function App:getCurrentLandmark()
    return findLandmarkById(self.player.currentLandmarkId)
end

function App:getCargoUsed()
    return Economy.getCargoUsage(self.player.inventory)
end

function App:findWarehouseForOverflow(currentLandmarkId)
    if not self.world.warehouses then return nil, nil end
    local bestWh, bestId, bestDist = nil, nil, math.huge

    -- Prefer local warehouse first
    local localWh = self.world.warehouses[currentLandmarkId]
    if localWh and localWh.owned then
        local space = localWh.capacity - Warehouse.getUsed(localWh)
        if space > 0 then
            return localWh, currentLandmarkId
        end
    end

    -- Find nearest owned warehouse with space
    for whId, wh in pairs(self.world.warehouses) do
        if wh.owned and whId ~= currentLandmarkId then
            local space = wh.capacity - Warehouse.getUsed(wh)
            if space > 0 then
                local dist = Economy.graphDistance(currentLandmarkId, whId)
                if dist < bestDist then
                    bestWh, bestId, bestDist = wh, whId, dist
                end
            end
        end
    end
    return bestWh, bestId
end

function App:getCargoMax()
    local base = Fleet.getTotalCargoCapacity(self.player.fleet)
               + Fleet.getTotalCargoCapacity(self.player.garage or {})

    -- Downzee: base cargo when no vehicles (carrying on foot/cat)
    local charId = self.player.characterId
    if charId == "downzee" and #self.player.fleet == 0 and #(self.player.garage or {}) == 0 then
        base = 10
    end

    local netBonus = (self.player.items.cargo_net or 0) * 4
    local total = base + netBonus

    -- Snivel: refresher cargo bonus (+2 per crate)
    if charId == "snivel" then
        local qty = self.player.inventory.dunkin_refreshers or 0
        total = total + qty * 2
    end

    -- Downzee: cargo penalty (offset by carrying capacity)
    if charId == "downzee" then
        total = math.max(6, total - 2)
    end

    return total
end

-- =============================================================================
-- Time-of-day constants
-- =============================================================================
local DAY_START_HOUR = 6   -- 6 AM
local DAY_END_HOUR = 18    -- 6 PM (12 hours of activity)
local TRAVEL_HOURS = 2
local FISH_CAST_HOURS = 1

function App:getHoursLeft()
    return math.max(0, DAY_END_HOUR - (self.world.hour or DAY_START_HOUR))
end

function App:spendHours(hours)
    self.world.hour = (self.world.hour or DAY_START_HOUR) + hours
    if self.world.hour >= DAY_END_HOUR then
        self:endDay()
    end
end

function App:endDay()
    -- Rest flavor text for current location
    local landmark = self:getCurrentLandmark()
    local flavorList = landmark and Data.restFlavor[landmark.id]
    if flavorList and #flavorList > 0 then
        local text = flavorList[self.rng:random(1, #flavorList)]
        self:addDiary(text, "event")
    end

    -- Start fade-to-black transition
    self.dayFade = { timer = 0, duration = 1.5, phase = "out" }
end

function App:finishEndDay()
    self:advanceDay()
    self.world.hour = DAY_START_HOUR
    self:addDiary("A new day begins.", "system")
end

function App:formatTime()
    local h = self.world.hour or DAY_START_HOUR
    local period = h >= 12 and "PM" or "AM"
    local display = h > 12 and (h - 12) or h
    if display == 0 then display = 12 end
    return string.format("%d:00 %s", display, period)
end

function App:centerMapOnPlayer()
    local landmark = self:getCurrentLandmark()
    if landmark then
        self.mapCamX = landmark.x
        self.mapCamY = landmark.y
    end
end

-- Map coordinate transforms (map area: 30,45 -> 1250,675)
local MAP_X, MAP_Y, MAP_W, MAP_H = 30, 45, 1220, 630

function App:worldToScreen(wx, wy)
    local viewCX = MAP_X + MAP_W / 2
    local viewCY = MAP_Y + MAP_H / 2
    local sx = viewCX + (wx - self.mapCamX) * self.mapZoom
    local sy = viewCY + (wy - self.mapCamY) * self.mapZoom
    return sx, sy
end

function App:screenToWorld(sx, sy)
    local viewCX = MAP_X + MAP_W / 2
    local viewCY = MAP_Y + MAP_H / 2
    local wx = (sx - viewCX) / self.mapZoom + self.mapCamX
    local wy = (sy - viewCY) / self.mapZoom + self.mapCamY
    return wx, wy
end

function App:advanceDay()
    self.world.day = self.world.day + 1

    -- Bank interest
    Bank.accrueInterest(self.player)

    -- Loan interest
    Moneylender.accrueInterest(self.player)

    -- Warehouse upkeep
    Warehouse.dailyUpkeep(self.player, self.world.warehouses)

    -- Process pending warehouse shipments
    local shipmentNotes = Warehouse.processPendingShipments(self.player, self.world.warehouses, self.world.day)
    for _, note in ipairs(shipmentNotes) do
        self:addNotification(note)
    end

    -- Contraband rotation
    if self.world.day >= self.world.contraband.nextRotationDay then
        Contraband.rotate(self.world.contraband, self.rng)
        self:addNotification("Contraband enforcement has changed!")
    end

    -- New market prices
    local netWorth = Economy.getNetWorth(self.player, self.world)
    self.world.market = Economy.rollMarkets(self.world.day, self.rng, netWorth)

    -- Debt check
    if Moneylender.checkGameOver(self.player, self.world) then
        self.overlayMessage = {
            title = "Game Over",
            body = "Your debts have consumed everything. The moneylender sends regards.",
        }
        self:newGame()
        self.mode = "menu"
        return
    end

    self:addDiary(self.world.market.event.description, "event")
end

-- =============================================================================
-- Update
-- =============================================================================

function App:update(dt)
    if self.overlayMessage then return end

    -- Day-end fade transition
    if self.dayFade then
        self.dayFade.timer = self.dayFade.timer + dt
        if self.dayFade.phase == "out" then
            if self.dayFade.timer >= self.dayFade.duration * 0.5 then
                -- Hit full black — advance the day
                self:finishEndDay()
                self.dayFade.phase = "in"
                self.dayFade.timer = 0
            end
        elseif self.dayFade.phase == "in" then
            if self.dayFade.timer >= self.dayFade.duration * 0.5 then
                self.dayFade = nil
            end
        end
        return
    end

    if self.mode == "traveling" then
        Travel.update(self, dt)
    elseif self.mode == "combat" then
        Combat.update(self, dt)
    elseif self.mode == "fishing" then
        Fishing.update(self, dt)
        if self.fishing and not self.fishing.active and not self.fishing.reported then
            self.fishing.reported = true
            if self.fishing.result == "caught" then
                self:addNotification("Caught " .. self.fishing.target.name .. " for $" .. self.fishing.target.value)
            else
                self.player.fishingStats.escaped = self.player.fishingStats.escaped + 1
                self:addNotification(self.fishing.target.name .. " got away.")
            end
        end
    end
end

function App:updateNotifications(dt)
    local next = {}
    for _, item in ipairs(self.notifications) do
        item.timer = item.timer - dt
        if item.timer > 0 then
            next[#next + 1] = item
        end
    end
    self.notifications = next
end

-- =============================================================================
-- Drawing
-- =============================================================================

function App:draw()
    love.graphics.clear(0.82, 0.78, 0.68)
    Input.beginFrame()

    if self.mode == "menu" then
        UI.drawMenu(self)
    elseif self.mode == "character_select" then
        UI.drawCharacterSelect(self)
    elseif self.mode == "combat" then
        UI.drawCombat(self)
    elseif self.mode == "traveling" then
        UI.drawTraveling(self)
        UI.drawHud(self)
    elseif self.mode == "travel_select" then
        UI.drawTravelSelect(self)
        UI.drawHud(self)
        UI.drawDiary(self)
    elseif self.mode == "map" then
        UI.drawMap(self)
        UI.drawMapInteraction(self)
        UI.drawHud(self)
        UI.drawDiary(self)
    elseif self.mode == "landmark" then
        UI.drawLocationView(self)
        UI.drawHud(self)
        UI.drawDiary(self)
    else
        UI.drawMap(self)
        UI.drawHud(self)
        UI.drawDiary(self)
        if self.mode == "shop" then
            UI.drawShopPanel(self)
        elseif self.mode == "shipyard" then
            UI.drawShipyard(self)
        elseif self.mode == "fishing" then
            UI.drawFishing(self)
        elseif self.mode == "bank" then
            UI.drawBank(self)
        elseif self.mode == "warehouse" then
            UI.drawWarehouse(self)
        elseif self.mode == "moneylender" then
            UI.drawMoneylender(self)
        elseif self.mode == "general_store" then
            UI.drawGeneralStore(self)
        end
    end

    UI.drawOverlay(self)
    UI.drawDayFade(self)

    Input.updateHover()
end

-- =============================================================================
-- Input: Top-level dispatch
-- =============================================================================

function App:keypressed(key)
    if self.dayFade then return end

    if key == "escape" then
        if self.overlayMessage then
            self.overlayMessage = nil
        elseif self.mode == "menu" then
            love.event.quit()
        elseif self.mode == "character_select" then
            self.mode = "menu"
        elseif self.mode == "map" then
            self.mode = "menu"
        elseif self.mode == "landmark" then
            self.mode = "map"
        elseif self.mode == "shop" or self.mode == "shipyard" or self.mode == "bank"
            or self.mode == "warehouse" or self.mode == "moneylender"
            or self.mode == "general_store" then
            self.mode = "landmark"
        elseif self.mode == "fishing" then
            self.mode = "landmark"
            self.fishing = nil
        elseif self.mode == "travel_select" then
            self.mode = "map"
        end
        return
    end

    if self.overlayMessage then
        self.overlayMessage = nil
        return
    end

    if key == "f5" then self:saveGame() return end
    if key == "f9" then self:loadGame() return end

    if self.mode == "menu" then
        self:handleMenuInput(key)
    elseif self.mode == "map" then
        self:handleMapInput(key)
    elseif self.mode == "character_select" then
        self:handleCharacterSelectInput(key)
    elseif self.mode == "landmark" then
        self:handleLandmarkInput(key)
    elseif self.mode == "shop" then
        self:handleShopInput(key)
    elseif self.mode == "shipyard" then
        self:handleShipyardInput(key)
    elseif self.mode == "travel_select" then
        self:handleTravelSelectInput(key)
    elseif self.mode == "traveling" then
        self:handleTravelingInput(key)
    elseif self.mode == "combat" then
        self:handleCombatInput(key)
    elseif self.mode == "fishing" then
        self:handleFishingInput(key)
    elseif self.mode == "bank" then
        self:handleBankInput(key)
    elseif self.mode == "warehouse" then
        self:handleWarehouseInput(key)
    elseif self.mode == "moneylender" then
        self:handleMoneylenderInput(key)
    elseif self.mode == "general_store" then
        self:handleGeneralStoreInput(key)
    end
end

function App:mousepressed(x, y, button)
    if self.dayFade then return end
    if button == 1 then
        -- Try click handlers first
        local handled = Input.handleClick(x, y)
        if not handled and (self.mode == "map" or self.mode == "travel_select") then
            -- Start drag for panning
            self.mapDragging = true
            self.mapDragLastX = x
            self.mapDragLastY = y
        end
    elseif button == 2 then
        -- Right click to start drag
        if self.mode == "map" or self.mode == "travel_select" or self.mode == "traveling" then
            self.mapDragging = true
            self.mapDragLastX = x
            self.mapDragLastY = y
        end
    end
end

function App:mousereleased(_x, _y, button)
    if button == 1 or button == 2 then
        self.mapDragging = false
    end
end

function App:mousemoved(x, y)
    Input.updateHover(x, y)

    if self.mapDragging then
        local dx = x - self.mapDragLastX
        local dy = y - self.mapDragLastY
        self.mapCamX = self.mapCamX - dx / self.mapZoom
        self.mapCamY = self.mapCamY - dy / self.mapZoom
        self.mapDragLastX = x
        self.mapDragLastY = y
    end
end

function App:textinput(_text)
end

function App:wheelmoved(_x, y)
    if y == 0 then return end

    -- Map zoom in map-related modes
    if self.mode == "map" or self.mode == "travel_select" or self.mode == "traveling" then
        local oldZoom = self.mapZoom
        if y > 0 then
            self.mapZoom = math.min(3.0, self.mapZoom * 1.15)
        else
            self.mapZoom = math.max(0.5, self.mapZoom / 1.15)
        end

        -- Zoom toward mouse position
        local mx, my = Input.mouseX, Input.mouseY
        local viewCX = 30 + 1220 / 2
        local viewCY = 45 + 630 / 2
        -- World coords under mouse before zoom
        local wxBefore = (mx - viewCX) / oldZoom + self.mapCamX
        local wyBefore = (my - viewCY) / oldZoom + self.mapCamY
        -- World coords under mouse after zoom
        local wxAfter = (mx - viewCX) / self.mapZoom + self.mapCamX
        local wyAfter = (my - viewCY) / self.mapZoom + self.mapCamY
        -- Adjust camera so mouse stays on same world point
        self.mapCamX = self.mapCamX + (wxBefore - wxAfter)
        self.mapCamY = self.mapCamY + (wyBefore - wyAfter)
        return
    end

    -- Diary scroll for other modes
    self.diaryScroll = self.diaryScroll - y * 3
    self.diaryScroll = math.max(0, math.min(self.diaryScroll, math.max(0, #self.diary - 1)))
end

-- =============================================================================
-- Input: Menu
-- =============================================================================

function App:handleMenuInput(key)
    local options = { "Resume / Start", "New Game", "Load Save", "Quit" }
    if key == "up" or key == "w" then
        self.menuIndex = math.max(1, self.menuIndex - 1)
    elseif key == "down" or key == "s" then
        self.menuIndex = math.min(#options, self.menuIndex + 1)
    elseif key == "return" or key == "space" then
        local chosen = options[self.menuIndex]
        if chosen == "Resume / Start" then
            self:centerMapOnPlayer()
            self.mode = "map"
        elseif chosen == "New Game" then
            self.charSelectIndex = 1
            self.mode = "character_select"
        elseif chosen == "Load Save" then
            self:loadGame()
        elseif chosen == "Quit" then
            love.event.quit()
        end
    end
end

-- =============================================================================
-- Input: Map
-- =============================================================================

function App:handleMapInput(key)
    if key == "return" or key == "space" then
        self.mode = "landmark"
    elseif key == "home" then
        self:centerMapOnPlayer()
        self.mapZoom = 1.0
    elseif key == "r" then
        self:endDay()
    end
end

-- =============================================================================
-- Input: Character Select
-- =============================================================================

function App:handleCharacterSelectInput(key)
    local count = #Data.characterOrder
    if key == "left" or key == "a" or key == "up" or key == "w" then
        self.charSelectIndex = self.charSelectIndex - 1
        if self.charSelectIndex < 1 then self.charSelectIndex = count end
    elseif key == "right" or key == "d" or key == "down" or key == "s" then
        self.charSelectIndex = self.charSelectIndex + 1
        if self.charSelectIndex > count then self.charSelectIndex = 1 end
    elseif key == "return" or key == "space" then
        local characterId = Data.characterOrder[self.charSelectIndex]
        self:newGame(characterId)
        self:centerMapOnPlayer()
        self.mode = "map"
    end
end

-- =============================================================================
-- Input: Landmark
-- =============================================================================

function App:handleLandmarkInput(key)
    local landmark = self:getCurrentLandmark()
    if not landmark then return end

    -- Build service list in display order
    local services = {}
    local serviceKeys = { "shop", "shipyard", "fishing", "bank", "warehouse", "moneylender", "general_store" }
    for _, sKey in ipairs(serviceKeys) do
        if landmark.services[sKey] then
            services[#services + 1] = sKey
        end
    end

    -- Number keys map to services
    local num = tonumber(key)
    if num and num >= 1 and num <= #services then
        local service = services[num]
        if service == "shop" then
            self.mode = "shop"
            self.shopIndex = 1
        elseif service == "shipyard" then
            self.mode = "shipyard"
            self.shipyardFleetIndex = 1
            self.shipyardBuyIndex = 1
        elseif service == "fishing" then
            self:startFishing()
        elseif service == "bank" then
            self.mode = "bank"
        elseif service == "warehouse" then
            self.mode = "warehouse"
        elseif service == "moneylender" then
            self.mode = "moneylender"
        elseif service == "general_store" then
            self.mode = "general_store"
        end
        return
    end

    if key == "s" then
        self.mode = "travel_select"
    elseif key == "f" then
        self:trySellFish()
    elseif key == "r" and landmark.services.shipyard then
        local fleetCost = Fleet.getRepairCost(self.player.fleet)
        local garageCost = Fleet.getRepairCost(self.player.garage or {})
        local cost = fleetCost + garageCost
        if cost > 0 and self.player.cash >= cost then
            self.player.cash = self.player.cash - cost
            Fleet.repairAll(self.player.fleet)
            if self.player.garage then Fleet.repairAll(self.player.garage) end
            self:addNotification("All vehicles repaired for $" .. cost)
        elseif cost == 0 then
            self:addNotification("Everything is at full health.")
        else
            self:addNotification("Not enough cash for repairs.")
        end
    end
end

-- =============================================================================
-- Input: Shop
-- =============================================================================

function App:getShopGoods()
    local landmark = self:getCurrentLandmark()
    if not landmark then return {} end
    local netWorth = Economy.getNetWorth(self.player, self.world)
    local allGoods = Economy.getAvailableGoods(netWorth)
    local goods = {}
    for _, good in ipairs(allGoods) do
        local hasMarket = self.world.market.prices[landmark.id] and self.world.market.prices[landmark.id][good.id]
        local owned = (self.player.inventory[good.id] or 0) > 0
        if hasMarket or owned then
            goods[#goods + 1] = good
        end
    end
    return goods
end

function App:handleShopInput(key)
    local availableGoods = self:getShopGoods()

    if key == "up" or key == "w" then
        self.shopIndex = math.max(1, self.shopIndex - 1)
    elseif key == "down" or key == "s" then
        self.shopIndex = math.min(#availableGoods, self.shopIndex + 1)
    elseif key == "b" then
        local good = availableGoods[self.shopIndex]
        if good then self:tryBuyGood(good) end
    elseif key == "x" then
        local good = availableGoods[self.shopIndex]
        if good then self:trySellGood(good) end
    end
end

function App:tryBuyGood(good)
    local landmark = self:getCurrentLandmark()
    if not landmark then return end

    -- Check stock
    local stock = Economy.getStock(self.world, landmark.id, good.id)
    if stock <= 0 then
        self:addNotification("Out of stock.")
        return
    end

    local price = Economy.getPrice(self.world, landmark.id, good.id)
    -- Apply contraband multiplier for buying
    if self.world.contraband then
        price = math.floor(price * Contraband.getPriceMultiplier(self.world.contraband, landmark.id, good.id))
    end

    -- Dil: 20% discount on refreshers
    if self.player.characterId == "dil" and good.id == "dunkin_refreshers" then
        price = math.floor(price * 0.8)
    end

    if self.player.cash < price then
        self:addNotification("Not enough cash.")
        return
    end

    -- Check if buying would exceed cargo capacity
    local wouldUse = self:getCargoUsed() + good.size
    local cargoMax = self:getCargoMax()
    if wouldUse > cargoMax then
        -- Try to route to a warehouse
        local targetWh, targetWhId = self:findWarehouseForOverflow(landmark.id)
        if not targetWh then
            self:addNotification("Over capacity! Buy a warehouse or sell goods first.")
            return
        end

        -- Buy the good, then ship it to warehouse
        self.player.cash = self.player.cash - price

        -- Update cost basis (weighted average) — count it even though it's going to warehouse
        self.player.costBasis = self.player.costBasis or {}
        local oldQty = self.player.inventory[good.id] or 0
        local oldAvg = self.player.costBasis[good.id] or 0
        self.player.costBasis[good.id] = math.floor((oldAvg * oldQty + price) / (oldQty + 1) + 0.5)

        Economy.recordTrade(self.world, landmark.id, good.id, 1)

        if targetWhId == landmark.id then
            -- Local warehouse: store instantly
            targetWh.inventory[good.id] = (targetWh.inventory[good.id] or 0) + 1
            self:addNotification("Bought " .. good.name .. " for $" .. price .. " → stored in warehouse")
        else
            -- Remote warehouse: ship with delay
            local dist = Economy.graphDistance(landmark.id, targetWhId)
            local arrivalDay = self.world.day + dist
            targetWh.pendingShipments = targetWh.pendingShipments or {}
            targetWh.pendingShipments[#targetWh.pendingShipments + 1] = {
                goodId = good.id,
                quantity = 1,
                arrivesOnDay = arrivalDay,
                type = "inbound",
            }
            self:addNotification("Bought " .. good.name .. " for $" .. price .. " → shipping to warehouse (day " .. arrivalDay .. ")")
        end
        return
    end

    self.player.cash = self.player.cash - price
    local oldQty = self.player.inventory[good.id] or 0
    self.player.inventory[good.id] = oldQty + 1

    -- Update cost basis (weighted average)
    self.player.costBasis = self.player.costBasis or {}
    local oldAvg = self.player.costBasis[good.id] or 0
    self.player.costBasis[good.id] = math.floor((oldAvg * oldQty + price) / (oldQty + 1) + 0.5)

    -- Record trade
    Economy.recordTrade(self.world, landmark.id, good.id, 1)
    self:addNotification("Bought " .. good.name .. " for $" .. price)
end

function App:trySellGood(good)
    local landmark = self:getCurrentLandmark()
    if not landmark then return end

    local quantity = self.player.inventory[good.id] or 0
    if quantity <= 0 then
        self:addNotification("None to sell.")
        return
    end

    -- Check stock (absorption limit)
    local stock = Economy.getStock(self.world, landmark.id, good.id)
    if stock <= 0 then
        self:addNotification("No demand here.")
        return
    end

    local price = Economy.getPrice(self.world, landmark.id, good.id)
    if self.world.contraband then
        price = math.floor(price * Contraband.getPriceMultiplier(self.world.contraband, landmark.id, good.id))
    end

    -- Dil: 50% markup on pokemon cards
    if self.player.characterId == "dil" and good.id == "pokemon_cards" then
        price = math.floor(price * 1.5)
    end

    self.player.inventory[good.id] = quantity - 1
    if self.player.inventory[good.id] <= 0 then
        self.player.inventory[good.id] = nil
        -- Clear cost basis when qty hits 0
        if self.player.costBasis then
            self.player.costBasis[good.id] = nil
        end
    end
    self.player.cash = self.player.cash + price
    Economy.recordTrade(self.world, landmark.id, good.id, 1)
    self:addNotification("Sold " .. good.name .. " for $" .. price)
end

-- =============================================================================
-- Input: Shipyard
-- =============================================================================

function App:getShipyardFleet()
    if self.shipyardCategory == "cars" then
        return self.player.garage or {}
    else
        return self.player.fleet
    end
end

function App:getShipyardOrder()
    if self.shipyardCategory == "cars" then
        return Data.carOrder
    else
        return Data.shipOrder
    end
end

function App:getShipyardMaxSize()
    local char = Data.characters[self.player.characterId]
    if self.shipyardCategory == "cars" then
        return (char and char.maxGarageSize) or Data.MAX_GARAGE_SIZE
    else
        return (char and char.maxFleetSize) or Data.MAX_FLEET_SIZE
    end
end

function App:handleShipyardInput(key)
    if key == "tab" then
        self.shipyardMode = self.shipyardMode == "fleet" and "buy" or "fleet"
        return
    end

    if key == "q" then
        -- Toggle category
        self.shipyardCategory = self.shipyardCategory == "boats" and "cars" or "boats"
        self.shipyardFleetIndex = 1
        self.shipyardBuyIndex = 1
        return
    end

    local currentFleet = self:getShipyardFleet()
    local currentOrder = self:getShipyardOrder()
    local maxSize = self:getShipyardMaxSize()

    if self.shipyardMode == "fleet" then
        if key == "up" or key == "w" then
            self.shipyardFleetIndex = math.max(1, self.shipyardFleetIndex - 1)
        elseif key == "down" or key == "s" then
            self.shipyardFleetIndex = math.min(#currentFleet, self.shipyardFleetIndex + 1)
        elseif key == "x" then
            -- Sell selected vehicle
            local ship = currentFleet[self.shipyardFleetIndex]
            if ship then
                local template = Fleet.getVehicleTemplate(ship.shipId)
                if template.unsellable then
                    self:addNotification("Can't sell the " .. template.name .. " — no title.")
                else
                    local sellPrice = math.floor(template.price * 0.5)
                    local ok, err = Fleet.removeShip(currentFleet, self.shipyardFleetIndex)
                    if ok then
                        self.player.cash = self.player.cash + sellPrice
                        self:addNotification("Sold " .. template.name .. " for $" .. sellPrice)
                        self.shipyardFleetIndex = math.min(self.shipyardFleetIndex, #currentFleet)
                    else
                        self:addNotification(err)
                    end
                end
            end
        elseif key == "c" then
            -- Add weapon
            local ship = currentFleet[self.shipyardFleetIndex]
            if ship then
                local cannonCost = 50
                if self.player.cash < cannonCost then
                    self:addNotification("Not enough cash.")
                    return
                end
                local ok, err = Fleet.equipCannon(currentFleet, self.shipyardFleetIndex, 1)
                if ok then
                    self.player.cash = self.player.cash - cannonCost
                    local label = self.shipyardCategory == "cars" and "Gun" or "Cannon"
                    self:addNotification(label .. " equipped.")
                else
                    self:addNotification(err)
                end
            end
        elseif key == "v" then
            -- Remove weapon
            local ok, err = Fleet.equipCannon(currentFleet, self.shipyardFleetIndex, -1)
            if ok then
                self.player.cash = self.player.cash + 25
                local label = self.shipyardCategory == "cars" and "Gun" or "Cannon"
                self:addNotification(label .. " removed. +$25")
            else
                self:addNotification(err or "Nothing to remove.")
            end
        end
    else
        -- Buy mode
        if key == "up" or key == "w" then
            self.shipyardBuyIndex = math.max(1, self.shipyardBuyIndex - 1)
        elseif key == "down" or key == "s" then
            self.shipyardBuyIndex = math.min(#currentOrder, self.shipyardBuyIndex + 1)
        elseif key == "b" or key == "return" then
            local vehicleId = currentOrder[self.shipyardBuyIndex]
            local template = Fleet.getVehicleTemplate(vehicleId)
            if self.player.cash < template.price then
                self:addNotification("Not enough cash for " .. template.name)
                return
            end
            if #currentFleet >= maxSize then
                self:addNotification("No room!")
                return
            end
            self.player.cash = self.player.cash - template.price
            Fleet.addShip(currentFleet, vehicleId, maxSize)
            self:addNotification("Purchased " .. template.name)
        end
    end
end

-- =============================================================================
-- Input: Travel
-- =============================================================================

function App:handleTravelSelectInput(key)
    local connections = Travel.getConnections(self.player.currentLandmarkId)
    local num = tonumber(key)
    if num and num >= 1 and num <= #connections then
        local conn = connections[num]
        local route = conn._route or "both"
        if not Travel.canTraverse(self, route) then
            self:addNotification("No vehicle for that route.")
            return
        end
        if self:getCargoUsed() > self:getCargoMax() then
            self:addNotification("Over cargo capacity! Sell or store goods first.")
            return
        end
        self:startTravel(conn.id)
    end
end

function App:startTravel(destId, routeType)
    if self:getHoursLeft() < TRAVEL_HOURS then
        self:addNotification("Too late to travel today. Rest to start a new day.")
        return
    end
    Travel.begin(self, self.player.currentLandmarkId, destId, routeType)
    self:spendHours(TRAVEL_HOURS)
end

function App:handleTravelingInput(key)
    local t = self.travel
    if not t then return end

    if t.state == "event_shown" then
        Travel.handleEventDismiss(self)
    end
end

-- =============================================================================
-- Input: Combat
-- =============================================================================

function App:handleCombatInput(key)
    local c = self.combat
    if not c then return end

    if not c.active and c.result then
        if key == "return" or key == "space" then
            Combat.resolveResult(self)
        end
        return
    end

    if key == "1" then Combat.setTarget(self, "weakest")
    elseif key == "2" then Combat.setTarget(self, "strongest")
    elseif key == "3" then Combat.setTarget(self, 1)
    elseif key == "4" then Combat.setTarget(self, 2)
    elseif key == "5" then Combat.setTarget(self, 3)
    elseif key == "6" then Combat.setTarget(self, 4)
    elseif key == "7" then Combat.setTarget(self, 5)
    elseif key == "8" then Combat.setTarget(self, 6)
    elseif key == "9" then Combat.setTarget(self, 7)
    elseif key == "f" then Combat.tryFlee(self)
    end
end

-- =============================================================================
-- Input: Fishing
-- =============================================================================

function App:startFishing()
    local landmark = self:getCurrentLandmark()
    if not landmark or not landmark.services.fishing then return end

    if self:getHoursLeft() < FISH_CAST_HOURS then
        self:addNotification("Too late to fish today.")
        return
    end

    -- Allow fishing over capacity at port (travel blocked until under capacity)

    local habitat = landmark.fishTags.saltwater and "saltwater" or "freshwater"
    Fishing.start(self, habitat, landmark.id)
    -- First cast costs an hour
    self:spendHours(FISH_CAST_HOURS)
end

function App:addFishCatch(fish)
    local id = fishInventoryId(fish)
    self.player.fishInventory[id] = (self.player.fishInventory[id] or 0) + 1
    self.player.fishingStats.caught = self.player.fishingStats.caught + 1
    self.player.fishingStats.earnings = self.player.fishingStats.earnings + fish.value

    -- Mark as discovered
    self.player.discoveredFish = self.player.discoveredFish or {}
    if not self.player.discoveredFish[fish.id] then
        self.player.discoveredFish[fish.id] = true
        if self.fishing then self.fishing.discovered = true end
    end
end

function App:handleFishingInput(key)
    if not self.fishing then return end

    if key == "space" then
        if self.fishing.phase == "cast" then
            local wasCast = self.fishing.phase
            Fishing.tryCast(self)
            -- Missed cast (still in cast phase) costs another hour
            if self.fishing.phase == "cast" and wasCast == "cast" then
                if self:getHoursLeft() < FISH_CAST_HOURS then
                    self:addNotification("Too late to keep fishing today.")
                    self.mode = "landmark"
                    self.fishing = nil
                    return
                end
                self:spendHours(FISH_CAST_HOURS)
            end
        elseif self.fishing.phase == "reel" then
            Fishing.setReeling(self, true)
        end
    elseif key == "return" and not self.fishing.active then
        self.mode = "landmark"
        self.fishing = nil
    end
end

function App:keyreleased(key)
    if self.mode == "fishing" and self.fishing and self.fishing.phase == "reel" then
        if key == "space" then
            Fishing.setReeling(self, false)
        end
    end
end

function App:getFishSellPrice(fish)
    local landmark = self:getCurrentLandmark()
    local basePrice = fish.value
    if not landmark then return basePrice end

    -- Determine if the fish is "foreign" to this port's habitat
    local portHabitat = nil
    if landmark.fishTags then
        if landmark.fishTags.saltwater then portHabitat = "saltwater"
        elseif landmark.fishTags.freshwater then portHabitat = "freshwater"
        end
    end

    if portHabitat and fish.habitat ~= portHabitat then
        -- Foreign fish sells for a premium
        local mult = Data.fishPriceMultiplier or {}
        if fish.habitat == "freshwater" then
            return math.floor(basePrice * (mult.freshwater_at_saltwater or 1.6))
        else
            return math.floor(basePrice * (mult.saltwater_at_freshwater or 1.8))
        end
    end

    return basePrice
end

function App:trySellFish()
    local soldAny = false
    local totalEarnings = 0
    for _, fish in ipairs(Data.fish) do
        local id = fishInventoryId(fish)
        local quantity = self.player.fishInventory[id] or 0
        if quantity > 0 then
            self.player.fishInventory[id] = nil
            local price = self:getFishSellPrice(fish)
            local earnings = price * quantity
            self.player.cash = self.player.cash + earnings
            totalEarnings = totalEarnings + earnings
            soldAny = true
        end
    end
    if soldAny then
        self:addNotification("Sold fish for $" .. totalEarnings)
    else
        self:addNotification("No fish to sell.")
    end
end

-- =============================================================================
-- Input: Bank
-- =============================================================================

function App:handleBankInput(key)
    local depositAmounts = { 10, 50, 100, 500 }
    local withdrawAmounts = { 10, 50, 100, 500 }

    -- 1-4 deposit, 5-8 withdraw
    local num = tonumber(key)
    if num and num >= 1 and num <= 4 then
        local amount = Bank.deposit(self.player, depositAmounts[num])
        if amount > 0 then
            self:addNotification("Deposited $" .. amount)
        else
            self:addNotification("Nothing to deposit.")
        end
    elseif num and num >= 5 and num <= 8 then
        local amount = Bank.withdraw(self.player, withdrawAmounts[num - 4])
        if amount > 0 then
            self:addNotification("Withdrew $" .. amount)
        else
            self:addNotification("Nothing to withdraw.")
        end
    end
end

-- =============================================================================
-- Input: Warehouse
-- =============================================================================

function App:handleWarehouseInput(key)
    local landmark = self:getCurrentLandmark()
    if not landmark then return end
    local warehouse = self.world.warehouses[landmark.id]
    if not warehouse then return end

    -- Must purchase before using
    if not warehouse.owned then
        if key == "b" or key == "return" then
            local ok, err = Warehouse.purchase(self.player, warehouse)
            if ok then
                self:addNotification("Warehouse purchased!")
            else
                self:addNotification(err)
            end
        end
        return
    end

    if key == "e" then
        local ok, err = Warehouse.expand(self.player, warehouse)
        if ok then
            self:addNotification("Warehouse expanded!")
        else
            self:addNotification(err)
        end
    elseif key == "s" then
        -- Store first available inventory item
        for goodId, qty in pairs(self.player.inventory) do
            if qty > 0 then
                local stored = Warehouse.store(self.player, warehouse, goodId, 1)
                if stored > 0 then
                    local good = nil
                    for _, g in ipairs(Data.goods) do if g.id == goodId then good = g break end end
                    self:addNotification("Stored " .. (good and good.name or goodId))
                end
                return
            end
        end
        self:addNotification("No cargo to store.")
    elseif key == "r" then
        -- Retrieve first available warehouse item
        for goodId, qty in pairs(warehouse.inventory) do
            if qty > 0 then
                local retrieved = Warehouse.retrieve(self.player, warehouse, goodId, 1, 99999, self:getCargoUsed())
                if retrieved > 0 then
                    local good = nil
                    for _, g in ipairs(Data.goods) do if g.id == goodId then good = g break end end
                    self:addNotification("Retrieved " .. (good and good.name or goodId))
                end
                return
            end
        end
        self:addNotification("Warehouse is empty.")
    end
end

-- =============================================================================
-- Input: Moneylender
-- =============================================================================

function App:handleMoneylenderInput(key)
    if self.player.debt <= 0 then
        if key == "m" or key == "return" then
            -- Borrow max
            local maxLoan = Moneylender.maxLoan(self.player, self.world)
            if maxLoan > 0 then
                local ok, err = Moneylender.borrow(self.player, maxLoan, self.world)
                if ok then
                    self:addNotification("Borrowed $" .. maxLoan)
                else
                    self:addNotification(err)
                end
            else
                self:addNotification("Nothing to borrow.")
            end
        end
    else
        local amounts = { 50, 100, 500 }
        local num = tonumber(key)
        if num and num >= 1 and num <= 3 then
            local repaid = Moneylender.repay(self.player, amounts[num])
            if repaid > 0 then
                self:addNotification("Repaid $" .. repaid)
            else
                self:addNotification("Nothing to repay.")
            end
        elseif key == "m" or key == "4" then
            -- Repay all
            local repaid = Moneylender.repay(self.player, self.player.debt)
            if repaid > 0 then
                self:addNotification("Repaid $" .. repaid)
            else
                self:addNotification("Nothing to repay.")
            end
        end
    end
end

-- =============================================================================
-- Input: General Store
-- =============================================================================

function App:handleGeneralStoreInput(key)
    local num = tonumber(key)
    if num and num >= 1 and num <= #Data.items then
        local item = Data.items[num]
        if self.player.cash < item.price then
            self:addNotification("Not enough cash.")
            return
        end
        local owned = self.player.items[item.id] or 0
        local maxOwn = item.stackable and (item.maxStack or 1) or 1
        if owned >= maxOwn then
            self:addNotification("Already at max.")
            return
        end
        self.player.cash = self.player.cash - item.price
        self.player.items[item.id] = owned + 1
        self:addNotification("Bought " .. item.name)
    end
end

-- =============================================================================
-- Save / Load
-- =============================================================================

function App:saveGame()
    love.filesystem.write("save.json", Save.serialize(self))
    self:addNotification("Game saved.")
end

function App:loadGame()
    if not love.filesystem.getInfo("save.json") then
        self:addNotification("No save file yet.")
        return
    end

    local text = love.filesystem.read("save.json")
    local profile = Save.restore(text)
    self.player = profile.player
    self.world = profile.world
    self.travel = nil
    self.combat = nil
    self.fishing = nil
    self.mode = "map"
    self.diary = {}
    self.diaryScroll = 0
    self:centerMapOnPlayer()
    self:addDiary("Save loaded. Back on day " .. self.world.day .. ".", "system")
end

return App
