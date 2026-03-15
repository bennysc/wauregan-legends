local Data = require("src.data")
local P = require("src.palette")
local Draw = require("src.draw")
local Fleet = require("src.fleet")
local Economy = require("src.economy")
local Travel = require("src.travel")
local Input = require("src.input")
local Assets = require("src.assets")
local Scaler = require("src.scaler")
local MapCanvas = require("src.mapcanvas")

local UI = {}

local lg = love.graphics

-- =============================================================================
-- Helpers
-- =============================================================================

local function findLandmarkById(id)
    for _, landmark in ipairs(Data.landmarks) do
        if landmark.id == id then return landmark end
    end
end

local function findGoodById(id)
    for _, good in ipairs(Data.goods) do
        if good.id == id then return good end
    end
end

-- =============================================================================
-- Menu
-- =============================================================================

function UI.drawMenu(app)
    local time = love.timer.getTime()

    -- Background
    lg.setColor(P.skyWash)
    lg.rectangle("fill", 0, 0, 1280, 720)
    Draw.mapBackground(0, 0, 1280, 720)

    -- Decorative compass rose
    Draw.compassRose(1140, 600, 40)

    -- Title panel
    Draw.panel(60, 50, 600, 110)
    lg.setFont(app.fonts.title)
    Draw.textShadow("Wauregan Legends", 90, 68, app.fonts.title, P.burgundy)
    lg.setFont(app.fonts.body)
    Draw.textShadow("A port-to-port trading game with boats, bandits, and decent fish.", 90, 116, app.fonts.body, P.inkLight)

    -- Menu options
    local options = { "Resume / Start", "New Game", "Load Save", "Quit" }
    local menuActions = {
        function() app:centerMapOnPlayer(); app.mode = "map" end,
        function() app.charSelectIndex = 1; app.mode = "character_select" end,
        function() app:loadGame() end,
        function() love.event.quit() end,
    }
    Draw.panel(60, 200, 400, #options * 44 + 20)
    for index, option in ipairs(options) do
        local bx, by, bw, bh = 75, 208 + (index - 1) * 44, 370, 36
        Draw.buttonClickable("menu_" .. index, bx, by, bw, bh, option, index == app.menuIndex, app.fonts.body, menuActions[index])
    end

    -- Controls hint
    Draw.panel(60, 200 + #options * 44 + 40, 500, 60)
    lg.setFont(app.fonts.small)
    Draw.textShadow("Click or arrow keys + Enter. F5 Save, F9 Load.", 80, 200 + #options * 44 + 58, app.fonts.small, P.inkLight)
end

-- =============================================================================
-- Map
-- =============================================================================

function UI.drawMap(app)
    local time = love.timer.getTime()
    local mapX, mapY, mapW, mapH = 30, 45, 1220, 630
    local zoom = app.mapZoom or 1
    local camX = app.mapCamX or (mapX + mapW / 2)
    local camY = app.mapCamY or (mapY + mapH / 2)
    local viewCX = mapX + mapW / 2
    local viewCY = mapY + mapH / 2

    -- Scissor to map area
    Scaler.setScissor(mapX, mapY, mapW, mapH)

    -- Push zoom/pan transform
    lg.push()
    lg.translate(viewCX, viewCY)
    lg.scale(zoom, zoom)
    lg.translate(-camX, -camY)

    -- Painted terrain (canvas + animated water)
    MapCanvas.draw(mapX, mapY, time)

    -- CT/RI state border
    Draw.stateBorder({
        mapX + 770, mapY + 20,
        mapX + 780, mapY + 150,
        mapX + 790, mapY + 300,
        mapX + 800, mapY + 450,
        mapX + 810, mapY + mapH,
    })

    -- State labels
    lg.setFont(app.fonts.small)
    lg.setColor(P.inkLight[1], P.inkLight[2], P.inkLight[3], 0.3)
    lg.print("CT", mapX + 720, mapY + 60)
    lg.print("RI", mapX + 830, mapY + 60)

    -- Water routes (on top of water, semi-transparent)
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.35)
    lg.setLineWidth(3 / zoom)
    for _, wr in ipairs(MapCanvas.waterRoutes) do
        lg.line(wr[1], wr[2], wr[3], wr[4])
    end

    -- Landmark icons (larger, 72px)
    local currentId = app.player.currentLandmarkId
    for _, landmark in ipairs(Data.landmarks) do
        local isCurrent = landmark.id == currentId
        local isConnected = false
        if currentId then
            local currentLandmark = findLandmarkById(currentId)
            if currentLandmark then
                for _, conn in ipairs(currentLandmark.connections) do
                    local connId = type(conn) == "string" and conn or conn.id
                    if connId == landmark.id then isConnected = true break end
                end
            end
        end

        -- Strong "YOU ARE HERE" indicator for current location
        if isCurrent then
            -- Large outer glow (shadow/halo)
            local glowRadius = 52 + math.sin(time * 2) * 8
            for i = 5, 1, -1 do
                local alpha = 0.12 - i * 0.02
                lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], alpha)
                lg.circle("fill", landmark.x, landmark.y, glowRadius + i * 8)
            end
            -- Thick pulsing gold ring
            local ringRadius = 42 + math.sin(time * 3) * 4
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.7)
            lg.setLineWidth(4 / zoom)
            lg.circle("line", landmark.x, landmark.y, ringRadius)
            -- Inner bright glow
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.15)
            lg.circle("fill", landmark.x, landmark.y, ringRadius)
            -- Drop shadow beneath icon
            lg.setColor(0, 0, 0, 0.25)
            lg.ellipse("fill", landmark.x, landmark.y + 20, 30, 10)
        elseif isConnected then
            -- Bright highlight ring for reachable neighbors
            local pulse = 0.45 + math.sin(time * 2.5 + landmark.x * 0.01) * 0.15
            lg.setColor(P.gold[1], P.gold[2], P.gold[3], pulse)
            lg.setLineWidth(3 / zoom)
            lg.circle("line", landmark.x, landmark.y, 34)
            -- Soft glow fill
            lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.08)
            lg.circle("fill", landmark.x, landmark.y, 34)
        end

        -- Draw icon: full brightness for current/connected, dimmed for unreachable
        local accessible = isCurrent or isConnected
        Draw.landmarkIcon(landmark.x, landmark.y, landmark.zone, isCurrent, accessible, time, landmark.id)

        -- Arrow pointing down to current location
        if isCurrent then
            local arrowY = landmark.y - 52 - math.sin(time * 4) * 6
            lg.setColor(P.goldBright)
            lg.polygon("fill",
                landmark.x, arrowY + 14,
                landmark.x - 10, arrowY,
                landmark.x + 10, arrowY
            )
            -- "YOU ARE HERE" label above arrow
            lg.setFont(app.fonts.small)
            local label = "YOU ARE HERE"
            local lw = app.fonts.small:getWidth(label)
            local lh = app.fonts.small:getHeight()
            local lx = landmark.x - lw / 2
            local ly = arrowY - lh - 6
            -- Badge bg
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.9)
            lg.rectangle("fill", lx - 6, ly - 2, lw + 12, lh + 4, 4, 4)
            lg.setColor(0, 0, 0, 0.85)
            lg.print(label, lx, ly)
        end

        -- Label with background badge for readability
        lg.setFont(app.fonts.body)
        local labelX = landmark.x + 40
        local labelY = landmark.y - 10
        local labelW = app.fonts.body:getWidth(landmark.name)
        local labelH = app.fonts.body:getHeight()

        -- Badge background
        if isCurrent or isConnected then
            lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], 0.85)
        else
            lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], 0.5)
        end
        lg.rectangle("fill", labelX - 4, labelY - 2, labelW + 8, labelH + 4, 3, 3)

        if isCurrent then
            Draw.textShadow(landmark.name, labelX, labelY, app.fonts.body, P.goldBright)
        elseif isConnected then
            Draw.textShadow(landmark.name, labelX, labelY, app.fonts.body, P.ink)
        else
            lg.setColor(P.inkLight[1], P.inkLight[2], P.inkLight[3], 0.4)
            lg.print(landmark.name, labelX, labelY)
        end
    end

    -- Compass rose
    Draw.compassRose(mapX + mapW - 50, mapY + mapH - 50, 25)

    lg.pop()
    Scaler.setScissor()

    -- Map border (on top, outside transform)
    Draw.mapBorder(mapX, mapY, mapW, mapH)

    -- Zoom indicator (outside transform)
    if zoom ~= 1.0 then
        lg.setFont(app.fonts.small)
        local zoomText = string.format("%.0f%%", zoom * 100)
        Draw.textShadow(zoomText, mapX + 10, mapY + mapH - 24, app.fonts.small, P.inkLight)
    end
end

-- =============================================================================
-- Map Interaction (clickable landmarks in map mode)
-- =============================================================================

function UI.drawMapInteraction(app)
    local zoom = app.mapZoom or 1
    local currentId = app.player.currentLandmarkId
    local currentLandmark = findLandmarkById(currentId)

    -- Register clickable landmarks
    for _, landmark in ipairs(Data.landmarks) do
        local sx, sy = app:worldToScreen(landmark.x, landmark.y)
        local hitSize = math.max(30, 36 * zoom)

        local isCurrent = landmark.id == currentId
        local isConnected = false
        if currentLandmark then
            for _, conn in ipairs(currentLandmark.connections) do
                local connId = type(conn) == "string" and conn or conn.id
                if connId == landmark.id then isConnected = true break end
            end
        end

        if isCurrent then
            -- Click current location to enter it
            Input.registerButton("map_lm_" .. landmark.id, sx - hitSize, sy - hitSize, hitSize * 2, hitSize * 2, function()
                app.mode = "landmark"
            end)
        elseif isConnected then
            -- Click connected location to travel
            local destId = landmark.id
            Input.registerButton("map_lm_" .. landmark.id, sx - hitSize, sy - hitSize, hitSize * 2, hitSize * 2, function()
                local route = "both"
                for _, conn in ipairs(currentLandmark.connections) do
                    local cId = type(conn) == "string" and conn or conn.id
                    if cId == destId then
                        route = type(conn) == "string" and "both" or (conn.route or "both")
                        break
                    end
                end
                local Travel = require("src.travel")
                if not Travel.canTraverse(app, route) then
                    app:addNotification("No vehicle for that route.")
                    return
                end
                if app:getCargoUsed() > app:getCargoMax() then
                    app:addNotification("Over cargo capacity! Sell or store goods first.")
                    return
                end
                app:startTravel(destId)
            end)
        end
    end

end

-- =============================================================================
-- HUD
-- =============================================================================

function UI.drawHud(app)
    -- Background bar
    lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.95)
    lg.rectangle("fill", 0, 0, 1280, 42)
    lg.setColor(P.burgundy)
    lg.setLineWidth(2)
    lg.line(0, 42, 1280, 42)

    lg.setFont(app.fonts.small)
    local font = app.fonts.small
    local x = 16

    -- Day + Time
    local dayText = "Day " .. app.world.day
    Draw.textShadow(dayText, x, 12, font, P.ink)
    x = x + font:getWidth(dayText) + 8

    local timeText = app:formatTime()
    local hoursLeft = app:getHoursLeft()
    local timeColor = hoursLeft <= 2 and P.red or P.inkLight
    Draw.textShadow(timeText, x, 12, font, timeColor)
    x = x + font:getWidth(timeText) + 16

    -- Cash
    Draw.coinIcon(x, 20, 9)
    x = x + 16
    local cashText = "$" .. app.player.cash
    Draw.textShadow(cashText, x, 12, font, P.gold)
    x = x + font:getWidth(cashText) + 16

    -- Cargo meter (combined)
    local cargoUsed = app:getCargoUsed()
    local cargoMax = app:getCargoMax()
    Draw.cargoMeter(x, 10, 100, 20, cargoUsed, cargoMax)
    x = x + 116

    -- Fleet + Garage info
    local fleetSize = #app.player.fleet
    local garageSize = app.player.garage and #app.player.garage or 0
    local fleetText = fleetSize .. "B"
    if garageSize > 0 then
        fleetText = fleetText .. " " .. garageSize .. "C"
    end
    Draw.textShadow(fleetText, x, 12, font, P.ink)
    x = x + font:getWidth(fleetText) + 16

    -- Net worth
    local netWorth = Economy.getNetWorth(app.player, app.world)
    local nwText = "NW $" .. netWorth
    Draw.textShadow(nwText, x, 12, font, P.inkLight)
    x = x + font:getWidth(nwText) + 16

    -- Debt warning
    if app.player.debt > 0 then
        local debtText = "DEBT $" .. app.player.debt
        Draw.textShadow(debtText, x, 12, font, P.red)
        x = x + font:getWidth(debtText) + 16
    end

    -- Firepower
    local waterFP = Fleet.getTotalFirepower(app.player.fleet)
    local landFP = Fleet.getTotalFirepower(app.player.garage or {})
    if waterFP + landFP > 0 then
        local fpText = ""
        if waterFP > 0 then fpText = waterFP .. "C" end
        if landFP > 0 then
            if fpText ~= "" then fpText = fpText .. " " end
            fpText = fpText .. landFP .. "G"
        end
        Draw.textShadow(fpText, x, 12, font, P.ink)
    end

    -- Controls (right-aligned)
    local ctrlText = "F5 Save  F9 Load  Esc Menu"
    local ctrlW = font:getWidth(ctrlText)
    Draw.textShadow(ctrlText, 1280 - ctrlW - 12, 12, font, P.inkLight)
end

-- =============================================================================
-- Landmark Panel
-- =============================================================================

function UI.drawLandmarkPanel(app)
    local landmark = findLandmarkById(app.player.currentLandmarkId)
    if not landmark then return end

    Draw.panel(700, 60, 530, 420)

    lg.setFont(app.fonts.title)
    Draw.textCentered(landmark.name, 700, 80, 530, app.fonts.title, P.burgundy)

    lg.setFont(app.fonts.body)
    lg.setColor(P.inkLight)
    lg.printf(landmark.description, 730, 126, 480)

    lg.setFont(app.fonts.body)
    local y = 180

    -- Build service list in same order as app.lua handler
    local serviceKeys = { "shop", "shipyard", "fishing", "bank", "warehouse", "moneylender", "general_store" }
    local serviceLabels = {
        shop = "Market", shipyard = "Shipyard", fishing = "Go Fishing",
        bank = "Bank", warehouse = "Warehouse", moneylender = "Moneylender",
        general_store = "General Store",
    }
    local serviceNum = 1
    for _, sKey in ipairs(serviceKeys) do
        if landmark.services[sKey] then
            local svc = sKey
            local callback = function()
                if svc == "shop" then
                    app.mode = "shop"; app.shopIndex = 1
                elseif svc == "shipyard" then
                    app.mode = "shipyard"; app.shipyardFleetIndex = 1; app.shipyardBuyIndex = 1
                    -- Default category based on landmark access
                    if landmark.access == "land" then
                        app.shipyardCategory = "cars"
                    else
                        app.shipyardCategory = "boats"
                    end
                elseif svc == "fishing" then
                    app:startFishing()
                elseif svc == "bank" then
                    app.mode = "bank"
                elseif svc == "warehouse" then
                    app.mode = "warehouse"
                elseif svc == "moneylender" then
                    app.mode = "moneylender"
                elseif svc == "general_store" then
                    app.mode = "general_store"
                end
            end
            Draw.buttonClickable("lm_svc_" .. sKey, 730, y, 240, 32, serviceNum .. "  " .. serviceLabels[sKey], false, app.fonts.body, callback)
            serviceNum = serviceNum + 1
            y = y + 36
        end
    end

    -- Travel button with contextual label
    local travelLabel = "Travel"
    local access = landmark.access or "both"
    if access == "water" then
        travelLabel = "Set Sail"
    elseif access == "land" then
        travelLabel = "Hit the Road"
    end
    Draw.buttonClickable("lm_sail", 730, y, 240, 32, travelLabel, false, app.fonts.body, function()
        app.mode = "travel_select"
    end)
    y = y + 36

    -- Sell fish
    Draw.buttonClickable("lm_sell_fish", 730, y, 240, 32, "Sell Fish", false, app.fonts.body, function()
        app:trySellFish()
    end)
    y = y + 36

    -- Repair (if shipyard and damaged)
    if landmark.services.shipyard then
        local fleetCost = Fleet.getRepairCost(app.player.fleet)
        local garageCost = Fleet.getRepairCost(app.player.garage or {})
        local repairCost = fleetCost + garageCost
        if repairCost > 0 then
            Draw.buttonClickable("lm_repair", 730, y, 240, 32, "Repair ($" .. repairCost .. ")", false, app.fonts.body, function()
                local fc = Fleet.getRepairCost(app.player.fleet)
                local gc = Fleet.getRepairCost(app.player.garage or {})
                local cost = fc + gc
                if cost > 0 and app.player.cash >= cost then
                    app.player.cash = app.player.cash - cost
                    Fleet.repairAll(app.player.fleet)
                    if app.player.garage then Fleet.repairAll(app.player.garage) end
                    app:addNotification("All vehicles repaired for $" .. cost)
                elseif cost == 0 then
                    app:addNotification("Everything is at full health.")
                else
                    app:addNotification("Not enough cash for repairs.")
                end
            end)
        end
    end

    lg.setFont(app.fonts.small)
    Draw.textShadow("Esc to open menu", 730, 450, app.fonts.small, P.inkLight)
end

-- =============================================================================
-- NPC Portrait Helper
-- =============================================================================

function UI.drawNpcPortrait(serviceKey, panelRight, panelTop, panelH, font, landmarkId)
    -- Look up NPC for this location + service
    local npcId
    if landmarkId and Data.npcAssignments[landmarkId] then
        npcId = Data.npcAssignments[landmarkId][serviceKey]
    end
    local npc = npcId and Data.npcs[npcId]
    if not npc then return end

    -- Draw portrait: top 2/3 of sprite, filling right third of panel
    local sprite = Assets.get("portraits", "npc_" .. npc.id)
    local portraitW = 280
    local x = panelRight - portraitW - 10
    if sprite then
        local sw, sh = sprite:getWidth(), sprite:getHeight()
        -- Show top 2/3 of the sprite (head + torso, crop legs)
        local cropH = math.floor(sh * 0.66)
        local scale = portraitW / sw
        local drawH = cropH * scale
        local y = panelTop + 40
        -- Use scissor to crop the bottom third
        Scaler.setScissor(x, y, portraitW, drawH)
        lg.setColor(1, 1, 1, 0.9)
        lg.draw(sprite, x, y, 0, scale, scale)
        Scaler.setScissor()
    end

    -- Draw name + greeting below portrait area
    if font and npc.greeting then
        local textX = x
        local textY = panelTop + panelH - 60
        lg.setFont(font)
        Draw.textShadow(npc.name, textX, textY, font, P.ink)
        lg.setColor(P.shadow)
        lg.printf("\"" .. npc.greeting .. "\"", textX + 1, textY + 17, portraitW, "left")
        lg.setColor(P.inkLight)
        lg.printf("\"" .. npc.greeting .. "\"", textX, textY + 16, portraitW, "left")
    end
end

-- =============================================================================
-- Shop Panel
-- =============================================================================

function UI.drawShopPanel(app)
    local landmark = findLandmarkById(app.player.currentLandmarkId)
    if not landmark then return end

    Draw.panel(50, 50, 1180, 620)

    lg.setFont(app.fonts.title)
    Draw.textShadow(landmark.name .. " Market", 80, 68, app.fonts.title, P.burgundy)

    UI.drawNpcPortrait("shop", 1230, 50, 620, app.fonts.small, landmark.id)

    lg.setFont(app.fonts.small)
    Draw.textShadow("Click row to select. B buy  X sell  Esc back", 80, 110, app.fonts.small, P.inkLight)

    -- Column headers
    local headerY = 138
    lg.setFont(app.fonts.small)
    Draw.textShadow("Item", 80, headerY, app.fonts.small, P.ink)
    Draw.textShadow("Price", 340, headerY, app.fonts.small, P.ink)
    Draw.textShadow("Stock", 440, headerY, app.fonts.small, P.ink)
    Draw.textShadow("Owned", 510, headerY, app.fonts.small, P.ink)
    Draw.textShadow("Profit", 620, headerY, app.fonts.small, P.ink)
    Draw.textShadow("Size", 720, headerY, app.fonts.small, P.ink)
    Draw.textShadow("Tier", 780, headerY, app.fonts.small, P.ink)

    -- Divider
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.3)
    lg.setLineWidth(1)
    lg.line(80, headerY + 18, 1200, headerY + 18)

    local availableGoods = app:getShopGoods()

    for index, good in ipairs(availableGoods) do
        local y = 162 + (index - 1) * 28
        if y > 620 then break end

        local owned = app.player.inventory[good.id] or 0
        local price = Economy.getPrice(app.world, landmark.id, good.id)

        -- Apply contraband multiplier
        if app.world.contraband then
            local Contraband = require("src.contraband")
            price = math.floor(price * Contraband.getPriceMultiplier(app.world.contraband, landmark.id, good.id))
        end

        -- Selection highlight / clickable row
        local rowHovered = Input.isHovered("shop_row_" .. index)
        if index == app.shopIndex then
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.15)
            lg.rectangle("fill", 74, y - 2, 1140, 26, 3, 3)
        elseif rowHovered then
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.08)
            lg.rectangle("fill", 74, y - 2, 1140, 26, 3, 3)
        end

        local idx = index
        Input.registerButton("shop_row_" .. index, 74, y - 2, 1140, 26, function()
            app.shopIndex = idx
        end)

        -- Contraband indicator
        local nameColor = P.ink
        if good.contraband and app.world.contraband then
            local Contraband = require("src.contraband")
            if Contraband.isHot(app.world.contraband, good.id) then
                nameColor = P.red
            end
        end

        local stock = Economy.getStock(app.world, landmark.id, good.id)
        local isAvailable = stock > 0

        lg.setFont(app.fonts.small)
        local itemColor = index == app.shopIndex and P.goldBright or nameColor
        if not isAvailable then
            itemColor = P.inkLight
        end
        lg.setColor(P.shadow)
        lg.printf(good.name, 81, y + 1, 250, "left")
        lg.setColor(itemColor)
        lg.printf(good.name, 80, y, 250, "left")
        Draw.priceTag(340, y, price, { min = good.minPrice, max = good.maxPrice }, app.fonts.small)
        Draw.textShadow(tostring(stock), 440, y, app.fonts.small, isAvailable and P.ink or P.inkLight)

        -- Owned with avg cost
        local ownedText = tostring(owned)
        if owned > 0 and app.player.costBasis and app.player.costBasis[good.id] then
            ownedText = owned .. " (avg $" .. app.player.costBasis[good.id] .. ")"
        end
        Draw.textShadow(ownedText, 510, y, app.fonts.small, P.ink)

        -- Profit per unit
        if owned > 0 and app.player.costBasis and app.player.costBasis[good.id] then
            local profitPerUnit = price - app.player.costBasis[good.id]
            local profitColor = profitPerUnit >= 0 and P.green or P.red
            local profitText = profitPerUnit >= 0 and ("+" .. profitPerUnit .. "/ea") or (profitPerUnit .. "/ea")
            Draw.textShadow(profitText, 620, y, app.fonts.small, profitColor)
        end

        Draw.textShadow(tostring(good.size), 720, y, app.fonts.small, P.inkLight)

        local tierLabel = good.tier == 1 and "I" or (good.tier == 2 and "II" or "III")
        Draw.textShadow(tierLabel, 780, y, app.fonts.small, P.inkLight)
    end

    -- Buy / Sell / Back buttons at bottom
    Draw.buttonClickable("shop_buy", 700, 590, 120, 28, "Buy", false, app.fonts.small, function()
        local good = availableGoods[app.shopIndex]
        if good then app:tryBuyGood(good) end
    end)
    Draw.buttonClickable("shop_sell", 830, 590, 120, 28, "Sell", false, app.fonts.small, function()
        local good = availableGoods[app.shopIndex]
        if good then app:trySellGood(good) end
    end)
    Draw.buttonClickable("shop_back", 1100, 590, 100, 28, "Back", false, app.fonts.small, function()
        app.mode = "landmark"
    end)

    -- Cargo meter at bottom
    local cargoUsed = app:getCargoUsed()
    local cargoMax = app:getCargoMax()
    Draw.textShadow("Cargo:", 80, 594, app.fonts.small, P.ink)
    Draw.cargoMeter(140, 594, 200, 18, cargoUsed, cargoMax)
    Draw.textShadow("Cash: $" .. app.player.cash, 370, 594, app.fonts.small, P.gold)
end

-- =============================================================================
-- Shipyard Panel (dual-category: Dock & Garage)
-- =============================================================================

function UI.drawShipyard(app)
    local landmark = findLandmarkById(app.player.currentLandmarkId)
    local access = landmark and landmark.access or "both"

    Draw.panel(50, 50, 1180, 620)

    -- Title based on access
    local title = "Shipyard"
    if access == "land" then
        title = "Garage"
    elseif access == "both" then
        title = "Dock & Garage"
    else
        title = "Dock"
    end
    lg.setFont(app.fonts.title)
    Draw.textShadow(title, 80, 68, app.fonts.title, P.burgundy)

    UI.drawNpcPortrait("shipyard", 1230, 50, 620, app.fonts.small, landmark and landmark.id)

    lg.setFont(app.fonts.small)
    Draw.textShadow("Click to select. Q toggle category. Esc back.", 80, 108, app.fonts.small, P.inkLight)

    -- Category tabs (only show relevant ones)
    local showBoats = access == "both" or access == "water"
    local showCars = access == "both" or access == "land"

    local tabX = 80
    if showBoats then
        Draw.buttonClickable("sy_cat_boats", tabX, 130, 100, 26, "Boats", app.shipyardCategory == "boats", app.fonts.small, function()
            app.shipyardCategory = "boats"
            app.shipyardFleetIndex = 1
            app.shipyardBuyIndex = 1
        end)
        tabX = tabX + 110
    end
    if showCars then
        Draw.buttonClickable("sy_cat_cars", tabX, 130, 100, 26, "Cars", app.shipyardCategory == "cars", app.fonts.small, function()
            app.shipyardCategory = "cars"
            app.shipyardFleetIndex = 1
            app.shipyardBuyIndex = 1
        end)
        tabX = tabX + 110
    end

    -- Mode tabs
    Draw.buttonClickable("sy_tab_fleet", tabX + 20, 130, 120, 26, "Your Fleet", app.shipyardMode == "fleet", app.fonts.small, function()
        app.shipyardMode = "fleet"
    end)
    Draw.buttonClickable("sy_tab_buy", tabX + 150, 130, 120, 26, "Buy", app.shipyardMode == "buy", app.fonts.small, function()
        app.shipyardMode = "buy"
    end)

    local isCars = app.shipyardCategory == "cars"
    local weaponLabel = isCars and "Guns" or "Cannons"
    local currentFleet = app:getShipyardFleet()
    local currentOrder = app:getShipyardOrder()

    -- Current fleet
    local fleetLabel = isCars and "Your Garage" or "Your Fleet"
    Draw.sectionHeader(fleetLabel, 80, 164, 500, app.fonts.body)
    for i, ship in ipairs(currentFleet) do
        local template = Fleet.getVehicleTemplate(ship.shipId)
        local y = 194 + (i - 1) * 52
        if y > 560 then break end
        local selected = app.shipyardMode == "fleet" and i == (app.shipyardFleetIndex or 1)
        local hovered = Input.isHovered("sy_fleet_" .. i)

        if selected then
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.12)
            lg.rectangle("fill", 74, y - 2, 560, 48, 3, 3)
        elseif hovered then
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.06)
            lg.rectangle("fill", 74, y - 2, 560, 48, 3, 3)
        end

        local idx = i
        Input.registerButton("sy_fleet_" .. i, 74, y - 2, 560, 48, function()
            app.shipyardMode = "fleet"
            app.shipyardFleetIndex = idx
        end)

        Draw.textShadow(template.name, 80, y, app.fonts.body, selected and P.goldBright or P.ink)
        Draw.hpBar(80, y + 24, 100, 10, ship.hullHP, ship.maxHP)
        Draw.textShadow(weaponLabel .. ": " .. ship.cannons .. "/" .. template.maxCannons, 200, y + 22, app.fonts.small, P.ink)
        Draw.textShadow("Cargo: " .. Fleet.getShipCargoCapacity(ship), 370, y + 22, app.fonts.small, P.ink)
    end

    -- Vehicles for sale
    local buyLabel = isCars and "Cars for Sale" or "Ships for Sale"
    Draw.sectionHeader(buyLabel, 680, 164, 500, app.fonts.body)
    for i, vehicleId in ipairs(currentOrder) do
        local template = Fleet.getVehicleTemplate(vehicleId)
        local y = 194 + (i - 1) * 52
        if y > 560 then break end
        local selected = app.shipyardMode == "buy" and i == (app.shipyardBuyIndex or 1)
        local hovered = Input.isHovered("sy_buy_" .. i)

        if selected then
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.12)
            lg.rectangle("fill", 674, y - 2, 540, 48, 3, 3)
        elseif hovered then
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.06)
            lg.rectangle("fill", 674, y - 2, 540, 48, 3, 3)
        end

        local idx = i
        Input.registerButton("sy_buy_" .. i, 674, y - 2, 540, 48, function()
            app.shipyardMode = "buy"
            app.shipyardBuyIndex = idx
        end)

        Draw.textShadow(template.name, 680, y, app.fonts.small, selected and P.goldBright or P.ink)
        Draw.textShadow("$" .. template.price, 680, y + 16, app.fonts.small, P.gold)
        Draw.textShadow("HP:" .. template.hullHP .. " Cargo:" .. template.cargoCapacity .. " " .. weaponLabel .. ":" .. template.maxCannons, 800, y + 16, app.fonts.small, P.inkLight)
    end

    -- Action buttons at bottom
    local btnY = 590
    local buyBtnLabel = isCars and "Buy Car" or "Buy Ship"
    local sellBtnLabel = isCars and "Sell Car" or "Sell Ship"
    local addWpnLabel = "Add " .. (isCars and "Gun" or "Cannon")
    local rmWpnLabel = "Remove " .. (isCars and "Gun" or "Cannon")

    Draw.buttonClickable("sy_buy_btn", 80, btnY, 120, 30, buyBtnLabel, false, app.fonts.small, function()
        app:handleShipyardInput("b")
    end)
    Draw.buttonClickable("sy_sell_btn", 210, btnY, 120, 30, sellBtnLabel, false, app.fonts.small, function()
        app:handleShipyardInput("x")
    end)
    Draw.buttonClickable("sy_add_cannon", 340, btnY, 140, 30, addWpnLabel, false, app.fonts.small, function()
        app:handleShipyardInput("c")
    end)
    Draw.buttonClickable("sy_rm_cannon", 490, btnY, 150, 30, rmWpnLabel, false, app.fonts.small, function()
        app:handleShipyardInput("v")
    end)
    Draw.buttonClickable("sy_back", 1100, btnY, 100, 30, "Back", false, app.fonts.small, function()
        app.mode = "landmark"
    end)
end

-- =============================================================================
-- Travel Select
-- =============================================================================

function UI.drawTravelSelect(app)
    UI.drawMap(app)

    -- Overlay connected landmarks with selection highlights
    local landmark = findLandmarkById(app.player.currentLandmarkId)
    if not landmark then return end

    local connections = Travel.getConnections(app.player.currentLandmarkId)

    Draw.panel(30, 680, 500, 35)
    lg.setFont(app.fonts.small)
    if app:getCargoUsed() > app:getCargoMax() then
        Draw.textShadow("OVER CAPACITY - Sell or store goods before traveling!", 44, 688, app.fonts.small, P.red)
    else
        Draw.textShadow("Click a destination or press 1-" .. #connections .. ". Esc to cancel.", 44, 688, app.fonts.small, P.ink)
    end

    -- Cancel button
    Draw.buttonClickable("travel_cancel", 540, 684, 100, 28, "Cancel", false, app.fonts.small, function()
        app.mode = "map"
    end)

    -- Number labels on connected landmarks (converted to screen coords for zoom)
    for i, conn in ipairs(connections) do
        local route = conn._route or "both"
        local canTraverse = Travel.canTraverse(app, route)
        local sx, sy = app:worldToScreen(conn.x, conn.y)

        lg.setFont(app.fonts.body)

        -- Route type indicator
        local routeIcon = ""
        if route == "land" then routeIcon = " [road]"
        elseif route == "water" then routeIcon = " [water]"
        else routeIcon = " [any]" end

        if canTraverse then
            Draw.textShadow(tostring(i), sx - 20, sy - 24, app.fonts.body, P.goldBright)

            -- Highlight ring
            local hovered = Input.isHovered("travel_dest_" .. i)
            local ringAlpha = hovered and 0.7 or 0.4
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], ringAlpha)
            lg.setLineWidth(hovered and 4 or 3)
            lg.circle("line", sx, sy, 24)

            -- Route label
            lg.setFont(app.fonts.small)
            Draw.textShadow(routeIcon, sx + 18, sy + 10, app.fonts.small, P.inkLight)

            -- Register clickable circle
            local connId = conn.id
            Input.registerButton("travel_dest_" .. i, sx - 30, sy - 30, 60, 60, function()
                if app:getCargoUsed() > app:getCargoMax() then
                    app:addNotification("Over cargo capacity! Sell or store goods first.")
                else
                    app:startTravel(connId)
                end
            end)
        else
            -- Dimmed / unreachable
            Draw.textShadow(tostring(i), sx - 20, sy - 24, app.fonts.body, P.inkLight)
            lg.setColor(P.red[1], P.red[2], P.red[3], 0.3)
            lg.setLineWidth(2)
            lg.circle("line", sx, sy, 24)

            lg.setFont(app.fonts.small)
            lg.setColor(P.red[1], P.red[2], P.red[3], 0.6)
            lg.print("No vehicle", sx + 18, sy + 10)
        end
    end
end

-- =============================================================================
-- Traveling Animation
-- =============================================================================

function UI.drawTraveling(app)
    UI.drawMap(app)

    local t = app.travel
    if not t then return end

    -- Draw dotted line from origin to destination (in screen coords)
    local from = t.fromLandmark
    local to = t.toLandmark
    local fromSX, fromSY = app:worldToScreen(from.x, from.y)
    local toSX, toSY = app:worldToScreen(to.x, to.y)
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.6)
    lg.setLineWidth(2)

    -- Dotted line
    local dx, dy = toSX - fromSX, toSY - fromSY
    local len = math.sqrt(dx * dx + dy * dy)
    local dashLen = 10
    local gap = 6
    local traveled = 0
    while traveled < len do
        local t1 = traveled / len
        local t2 = math.min((traveled + dashLen) / len, 1)
        lg.line(
            fromSX + dx * t1, fromSY + dy * t1,
            fromSX + dx * t2, fromSY + dy * t2
        )
        traveled = traveled + dashLen + gap
    end

    -- Vehicle marker along path
    local px = fromSX + dx * t.progress
    local py = fromSY + dy * t.progress
    if t.routeType == "land" then
        Draw.car(px, py, 0.6, dx < 0, 0)
    else
        Draw.ship(px, py, 0.6, dx < 0, 0)
    end

    -- Status overlay
    if t.state == "event_shown" then
        lg.setColor(P.overlay)
        lg.rectangle("fill", 0, 0, 1280, 720)

        local Assets = require("src.assets")
        local hasCombatPortrait = t.event.type == "combat" and t.pirate

        if hasCombatPortrait then
            -- Wider panel for portrait + dialogue
            Draw.panel(200, 180, 880, 300)

            -- Enemy portrait
            local prefix = t.routeType == "land" and "bandit_" or "pirate_"
            local portrait = Assets.get("portraits", prefix .. t.pirate.id)
            local portraitX, portraitY = 260, 260
            local portraitSize = 120

            -- Portrait frame
            lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.4)
            lg.rectangle("fill", portraitX - 64, portraitY - 64, 128, 128, 6, 6)
            lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], 0.6)
            lg.setLineWidth(2)
            lg.rectangle("line", portraitX - 64, portraitY - 64, 128, 128, 6, 6)

            if portrait then
                local pw, ph = portrait:getWidth(), portrait:getHeight()
                local pScale = portraitSize / math.max(pw, ph)
                lg.setColor(1, 1, 1)
                lg.draw(portrait, portraitX, portraitY, 0, pScale, pScale, pw / 2, ph / 2)
            else
                -- Fallback: skull icon
                lg.setColor(P.red)
                lg.setFont(app.fonts.title)
                lg.printf("?", portraitX - 30, portraitY - 16, 60, "center")
            end

            -- Title + description (right of portrait)
            local textX = 340
            lg.setFont(app.fonts.title)
            Draw.textShadow(t.event.name, textX, 200, app.fonts.title, P.burgundy)

            lg.setFont(app.fonts.body)
            Draw.textShadow(t.pirate.name, textX, 240, app.fonts.body, P.red)

            -- Taunt dialogue
            if t.pirate.taunts and #t.pirate.taunts > 0 then
                -- Pick a deterministic taunt based on day
                local tauntIdx = ((app.world.day - 1) % #t.pirate.taunts) + 1
                local taunt = t.pirate.taunts[tauntIdx]
                lg.setFont(app.fonts.body)
                lg.setColor(P.ink)
                lg.printf('"' .. taunt .. '"', textX, 280, 700, "left")
            else
                lg.setFont(app.fonts.body)
                Draw.textShadow(t.event.description, textX, 280, app.fonts.body, P.ink)
            end

            Draw.buttonClickable("travel_event_dismiss", 500, 430, 200, 30, "Fight!", false, app.fonts.body, function()
                Travel.handleEventDismiss(app)
            end)
        else
            -- Non-combat events: original layout
            Draw.panel(280, 220, 720, 200)
            lg.setFont(app.fonts.title)
            Draw.textCentered(t.event.name, 280, 245, 720, app.fonts.title, P.burgundy)
            lg.setFont(app.fonts.body)
            Draw.textCentered(t.event.description, 280, 300, 720, app.fonts.body, P.ink)
            Draw.buttonClickable("travel_event_dismiss", 440, 375, 200, 30, "Continue", false, app.fonts.body, function()
                Travel.handleEventDismiss(app)
            end)
        end
    end
end

-- =============================================================================
-- Combat
-- =============================================================================

function UI.drawCombat(app)
    local c = app.combat
    if not c then return end
    local time = love.timer.getTime()
    local isLand = c.routeType == "land"
    local labels = c.labels or { enemy = "pirates", weapon = "cannons" }

    -- Background
    if isLand then
        lg.setColor(P.skyWash)
        lg.rectangle("fill", 0, 0, 1280, 720)
        -- Road at bottom
        Draw.combatRoad(0, 640, 1280, time)
        -- Grass/ground
        lg.setColor(P.hillTan)
        lg.rectangle("fill", 0, 680, 1280, 40)
    else
        lg.setColor(P.skyWash)
        lg.rectangle("fill", 0, 0, 1280, 720)
        -- Water at bottom
        Draw.combatWater(0, 640, 1280, time)
    end

    -- Player vehicles (left side)
    for i, ship in ipairs(c.playerFleet) do
        local y = c.playerPositions[i] or (140 + (i - 1) * 60)
        local template = Fleet.getVehicleTemplate(ship.shipId)
        if ship.hullHP > 0 then
            local damage = 1 - (ship.hullHP / ship.maxHP)
            if isLand then
                Draw.car(140, y, 1.0, false, damage, ship.shipId)
            else
                Draw.ship(140, y, 1.0, false, damage, ship.shipId)
            end
            Draw.hpBar(100, y + 14, 80, 8, ship.hullHP, ship.maxHP)
            lg.setFont(app.fonts.small)
            lg.setColor(P.ink)
            lg.print(template.name, 85, y + 24)
        else
            lg.setColor(P.red[1], P.red[2], P.red[3], 0.4)
            lg.setFont(app.fonts.small)
            lg.print(isLand and "WRECKED" or "SUNK", 120, y)
        end
    end

    -- Enemy vehicles (right side)
    for i, ship in ipairs(c.enemyFleet) do
        local y = c.enemyPositions[i] or (140 + (i - 1) * 60)
        local template = Fleet.getVehicleTemplate(ship.shipId)
        if ship.hullHP > 0 then
            local damage = 1 - (ship.hullHP / ship.maxHP)
            if isLand then
                Draw.car(1100, y, 1.0, true, damage, ship.shipId)
            else
                Draw.ship(1100, y, 1.0, true, damage, ship.shipId)
            end
            Draw.hpBar(1060, y + 14, 80, 8, ship.hullHP, ship.maxHP)
            lg.setFont(app.fonts.small)
            lg.setColor(P.ink)
            lg.print(template.name, 1055, y + 24)

            -- Clickable target
            local idx = i
            Input.registerButton("cb_enemy_" .. i, 1060, y - 25, 80, 50, function()
                local Combat = require("src.combat")
                Combat.setTarget(app, idx)
            end)

            -- Target indicator
            local isTarget = false
            if c.targetMode == "closest" then
                local alive = Fleet.getAliveShips(c.enemyFleet)
                isTarget = (alive[1] and alive[1].index == i)
            elseif c.targetMode == "weakest" then
                local alive = Fleet.getAliveShips(c.enemyFleet)
                table.sort(alive, function(a, b) return a.ship.hullHP < b.ship.hullHP end)
                isTarget = (alive[1] and alive[1].index == i)
            elseif c.targetMode == "strongest" then
                local alive = Fleet.getAliveShips(c.enemyFleet)
                table.sort(alive, function(a, b) return a.ship.hullHP > b.ship.hullHP end)
                isTarget = (alive[1] and alive[1].index == i)
            elseif type(c.targetMode) == "number" then
                isTarget = (c.targetMode == i)
            end
            if isTarget then
                lg.setColor(P.red[1], P.red[2], P.red[3], 0.5 + math.sin(time * 4) * 0.3)
                lg.setLineWidth(2)
                lg.circle("line", 1100, y, 28)
            end
        else
            lg.setColor(P.red[1], P.red[2], P.red[3], 0.4)
            lg.setFont(app.fonts.small)
            lg.print(isLand and "WRECKED" or "SUNK", 1080, y)
        end
    end

    -- Projectiles
    for _, p in ipairs(c.projectiles) do
        local pt = p.timer / p.duration
        local px = p.fromX + (p.toX - p.fromX) * pt
        local py = p.fromY + (p.toY - p.fromY) * pt
        Draw.cannonball(px, py, 4)
    end

    -- Command bar at bottom
    Draw.panel(20, 680, 1240, 35)
    lg.setFont(app.fonts.small)
    Draw.buttonClickable("cb_weakest", 40, 686, 160, 24, "Target Weakest", false, app.fonts.small, function()
        local Combat = require("src.combat")
        Combat.setTarget(app, "weakest")
    end)
    Draw.buttonClickable("cb_strongest", 210, 686, 170, 24, "Target Strongest", false, app.fonts.small, function()
        local Combat = require("src.combat")
        Combat.setTarget(app, "strongest")
    end)
    Draw.buttonClickable("cb_flee", 400, 686, 100, 24, "Flee", false, app.fonts.small, function()
        local Combat = require("src.combat")
        Combat.tryFlee(app)
    end)

    -- Status bar at top
    Draw.panel(20, 5, 1240, 35)
    Draw.textShadow(c.message or "", 40, 14, app.fonts.small, P.burgundy)

    -- Flee progress bar
    if c.fleeing then
        lg.setFont(app.fonts.small)
        Draw.textShadow("Fleeing...", 900, 14, app.fonts.small, P.amber)
        lg.setColor(P.amber)
        lg.rectangle("fill", 1000, 14, 200 * (c.fleeTimer / c.fleeDuration), 14, 3, 3)
        lg.setColor(P.gold)
        lg.setLineWidth(1)
        lg.rectangle("line", 1000, 14, 200, 14, 3, 3)
    end

    -- Result overlay
    if not c.active and c.result then
        lg.setColor(P.overlay)
        lg.rectangle("fill", 0, 0, 1280, 720)
        Draw.panel(300, 250, 680, 180)
        lg.setFont(app.fonts.title)
        local titleColor = c.result == "victory" and P.green or P.red
        Draw.textCentered(c.result == "victory" and "Victory!" or (c.result == "fled" and "Escaped!" or "Defeat!"),
            300, 270, 680, app.fonts.title, titleColor)
        lg.setFont(app.fonts.body)
        Draw.textCentered(c.message, 300, 320, 680, app.fonts.body, P.ink)
        Draw.buttonClickable("cb_continue", 440, 385, 200, 36, "Continue", false, app.fonts.body, function()
            local Combat = require("src.combat")
            Combat.resolveResult(app)
        end)
    end
end

-- =============================================================================
-- Bank Panel
-- =============================================================================

function UI.drawBank(app)
    Draw.panel(300, 150, 680, 350)
    lg.setFont(app.fonts.title)
    Draw.textShadow("Bank", 330, 170, app.fonts.title, P.burgundy)

    UI.drawNpcPortrait("bank", 980, 150, 350, app.fonts.small, app.player.currentLandmarkId)

    lg.setFont(app.fonts.body)
    Draw.textShadow("Cash on Hand: $" .. app.player.cash, 330, 220, app.fonts.body, P.gold)
    Draw.textShadow("Bank Balance: $" .. app.player.bankBalance, 330, 250, app.fonts.body, P.teal)
    Draw.textShadow("Daily Interest: " .. math.floor(Data.bankInterestRate * 100) .. "%", 330, 280, app.fonts.body, P.inkLight)

    lg.setFont(app.fonts.small)
    local amounts = { 10, 50, 100, 500 }
    local y = 320
    local BankMod = require("src.bank")
    Draw.textShadow("Deposit:", 330, y, app.fonts.small, P.ink)
    for i, amt in ipairs(amounts) do
        local a = amt
        Draw.buttonClickable("bank_dep_" .. i, 330 + (i - 1) * 100, y + 20, 90, 28, "$" .. amt, false, app.fonts.small, function()
            local deposited = BankMod.deposit(app.player, a)
            if deposited > 0 then
                app:addNotification("Deposited $" .. deposited)
            else
                app:addNotification("Nothing to deposit.")
            end
        end)
    end
    Draw.textShadow("Withdraw:", 330, y + 56, app.fonts.small, P.ink)
    for i, amt in ipairs(amounts) do
        local a = amt
        Draw.buttonClickable("bank_wth_" .. i, 330 + (i - 1) * 100, y + 76, 90, 28, "$" .. amt, false, app.fonts.small, function()
            local withdrawn = BankMod.withdraw(app.player, a)
            if withdrawn > 0 then
                app:addNotification("Withdrew $" .. withdrawn)
            else
                app:addNotification("Nothing to withdraw.")
            end
        end)
    end

    Draw.buttonClickable("bank_back", 330, 460, 100, 28, "Back", false, app.fonts.small, function()
        app.mode = "landmark"
    end)
end

-- =============================================================================
-- Warehouse Panel
-- =============================================================================

function UI.drawWarehouse(app)
    local landmark = findLandmarkById(app.player.currentLandmarkId)
    if not landmark then return end
    local warehouse = app.world.warehouses[landmark.id]
    if not warehouse then return end

    local Wh = require("src.warehouse")

    Draw.panel(200, 80, 880, 560)
    lg.setFont(app.fonts.title)
    Draw.textShadow("Warehouse", 230, 100, app.fonts.title, P.burgundy)

    UI.drawNpcPortrait("warehouse", 1080, 80, 560, app.fonts.small, landmark.id)

    -- Not owned: show purchase screen
    if not warehouse.owned then
        lg.setFont(app.fonts.body)
        Draw.textShadow("This warehouse is available for purchase.", 230, 160, app.fonts.body, P.ink)
        Draw.textShadow("Price: $" .. Data.warehousePurchaseCost, 230, 200, app.fonts.body, P.gold)
        Draw.buttonClickable("wh_buy", 230, 260, 300, 36, "Buy Warehouse — $" .. Data.warehousePurchaseCost, false, app.fonts.body, function()
            local ok, err = Wh.purchase(app.player, warehouse)
            if ok then
                app:addNotification("Warehouse purchased!")
            else
                app:addNotification(err)
            end
        end)
        Draw.buttonClickable("wh_back", 230, 320, 100, 28, "Back", false, app.fonts.small, function()
            app.mode = "landmark"
        end)
        return
    end

    lg.setFont(app.fonts.body)
    local used = Wh.getUsed(warehouse)
    Draw.textShadow("Capacity: " .. used .. "/" .. warehouse.capacity, 230, 140, app.fonts.body, P.ink)
    Draw.textShadow("Upkeep: $" .. Data.warehouseUpkeepPerDay .. "/day when in use", 230, 166, app.fonts.body, P.inkLight)

    -- Pending shipments
    local pending = Wh.getPendingInbound(warehouse)
    if #pending > 0 then
        lg.setFont(app.fonts.small)
        local py = 186
        for _, shipment in ipairs(pending) do
            local desc
            if shipment.type == "inbound" then
                desc = "Incoming: " .. shipment.quantity .. "x goods (day " .. shipment.arrivesOnDay .. ")"
            else
                desc = "Payment: $" .. shipment.cash .. " (day " .. shipment.arrivesOnDay .. ")"
            end
            Draw.textShadow(desc, 500, py, app.fonts.small, P.teal)
            py = py + 16
        end
    end

    -- Stored goods
    Draw.sectionHeader("Stored", 230, 200, 400, app.fonts.body)
    local y = 228
    lg.setFont(app.fonts.small)
    local hasStored = false
    local storeIdx = 0
    for goodId, qty in pairs(warehouse.inventory) do
        local good = findGoodById(goodId)
        if good and qty > 0 then
            hasStored = true
            storeIdx = storeIdx + 1
            Draw.textShadow(good.name .. " x" .. qty, 230, y, app.fonts.small, P.ink)
            local gid = goodId
            Draw.buttonClickable("wh_retrieve_" .. storeIdx, 460, y - 2, 100, 20, "Retrieve", false, app.fonts.small, function()
                local retrieved = Wh.retrieve(app.player, warehouse, gid, 1, 99999, app:getCargoUsed())
                if retrieved > 0 then
                    local g = findGoodById(gid)
                    app:addNotification("Retrieved " .. (g and g.name or gid))
                end
            end)
            y = y + 22
        end
    end
    if not hasStored then
        Draw.textShadow("(empty)", 230, y, app.fonts.small, P.inkLight)
    end

    -- Your inventory
    Draw.sectionHeader("Your Cargo", 630, 200, 400, app.fonts.body)
    y = 228
    local hasInventory = false
    local cargoIdx = 0
    for goodId, qty in pairs(app.player.inventory) do
        local good = findGoodById(goodId)
        if good and qty > 0 then
            hasInventory = true
            cargoIdx = cargoIdx + 1
            Draw.textShadow(good.name .. " x" .. qty, 630, y, app.fonts.small, P.ink)
            local gid = goodId
            Draw.buttonClickable("wh_store_" .. cargoIdx, 840, y - 2, 80, 20, "Store", false, app.fonts.small, function()
                local stored = Wh.store(app.player, warehouse, gid, 1)
                if stored > 0 then
                    local g = findGoodById(gid)
                    app:addNotification("Stored " .. (g and g.name or gid))
                end
            end)
            y = y + 22
        end
    end
    if not hasInventory then
        Draw.textShadow("(empty)", 630, y, app.fonts.small, P.inkLight)
    end

    -- Expand option
    if warehouse.capacity < Data.warehouseMaxCapacity then
        Draw.buttonClickable("wh_expand", 230, 580, 300, 30, "Expand (+5 capacity, $" .. Data.warehouseExpandCost .. ")", false, app.fonts.small, function()
            local ok, err = Wh.expand(app.player, warehouse)
            if ok then
                app:addNotification("Warehouse expanded!")
            else
                app:addNotification(err)
            end
        end)
    end

    Draw.buttonClickable("wh_back", 230, 618, 100, 24, "Back", false, app.fonts.small, function()
        app.mode = "landmark"
    end)
end

-- =============================================================================
-- Moneylender Panel
-- =============================================================================

function UI.drawMoneylender(app)
    Draw.panel(300, 150, 680, 380)
    lg.setFont(app.fonts.title)
    Draw.textShadow("Moneylender", 330, 170, app.fonts.title, P.burgundy)

    UI.drawNpcPortrait("moneylender", 980, 150, 380, app.fonts.small, app.player.currentLandmarkId)

    lg.setFont(app.fonts.body)
    Draw.textShadow("Cash: $" .. app.player.cash, 330, 220, app.fonts.body, P.gold)
    Draw.textShadow("Current Debt: $" .. app.player.debt, 330, 250, app.fonts.body, app.player.debt > 0 and P.red or P.ink)
    Draw.textShadow("Interest Rate: " .. math.floor(Data.loanInterestRate * 100) .. "% per day", 330, 280, app.fonts.body, P.inkLight)

    local ML = require("src.moneylender")
    local maxLoan = ML.maxLoan(app.player, app.world)
    Draw.textShadow("Max Loan: $" .. maxLoan, 330, 310, app.fonts.body, P.teal)

    lg.setFont(app.fonts.small)
    if app.player.debt <= 0 then
        Draw.buttonClickable("ml_borrow_max", 330, 350, 300, 32, "Borrow Max ($" .. maxLoan .. ")", false, app.fonts.body, function()
            if maxLoan > 0 then
                local ok, err = ML.borrow(app.player, maxLoan, app.world)
                if ok then
                    app:addNotification("Borrowed $" .. maxLoan)
                else
                    app:addNotification(err)
                end
            else
                app:addNotification("Nothing to borrow.")
            end
        end)
    else
        local amounts = { 50, 100, 500 }
        Draw.textShadow("Repay:", 330, 350, app.fonts.small, P.ink)
        for i, amt in ipairs(amounts) do
            local a = amt
            Draw.buttonClickable("ml_repay_" .. i, 330 + (i - 1) * 130, 370, 120, 28, "$" .. amt, false, app.fonts.small, function()
                local repaid = ML.repay(app.player, a)
                if repaid > 0 then
                    app:addNotification("Repaid $" .. repaid)
                else
                    app:addNotification("Nothing to repay.")
                end
            end)
        end
        Draw.buttonClickable("ml_repay_all", 330, 404, 250, 28, "Repay All ($" .. app.player.debt .. ")", false, app.fonts.small, function()
            local repaid = ML.repay(app.player, app.player.debt)
            if repaid > 0 then
                app:addNotification("Repaid $" .. repaid)
            else
                app:addNotification("Nothing to repay.")
            end
        end)
    end

    Draw.buttonClickable("ml_back", 330, 490, 100, 28, "Back", false, app.fonts.small, function()
        app.mode = "landmark"
    end)
end

-- =============================================================================
-- General Store Panel
-- =============================================================================

function UI.drawGeneralStore(app)
    Draw.panel(200, 80, 880, 560)
    lg.setFont(app.fonts.title)
    Draw.textShadow("General Store", 230, 100, app.fonts.title, P.burgundy)

    UI.drawNpcPortrait("general_store", 1080, 80, 560, app.fonts.small, app.player.currentLandmarkId)

    lg.setFont(app.fonts.small)
    Draw.textShadow("Click item to buy. Esc to return.", 230, 134, app.fonts.small, P.inkLight)

    for i, item in ipairs(Data.items) do
        local y = 165 + (i - 1) * 60
        local owned = (app.player.items[item.id] or 0)
        local canBuy = app.player.cash >= item.price
        local atMax = item.stackable and owned >= (item.maxStack or 1)

        local hovered = Input.isHovered("gs_item_" .. i)
        if hovered then
            lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.08)
            lg.rectangle("fill", 224, y - 4, 600, 54, 3, 3)
        end

        local idx = i
        Input.registerButton("gs_item_" .. i, 224, y - 4, 600, 54, function()
            app:handleGeneralStoreInput(tostring(idx))
        end)

        local nameColor = canBuy and not atMax and P.ink or P.inkLight
        lg.setFont(app.fonts.body)
        lg.setColor(P.shadow)
        lg.printf(item.name, 231, y + 1, 310, "left")
        lg.setColor(nameColor)
        lg.printf(item.name, 230, y, 310, "left")
        Draw.textShadow("$" .. item.price, 550, y, app.fonts.body, P.gold)
        if owned > 0 then
            Draw.textShadow("Owned: " .. owned, 660, y, app.fonts.small, P.teal)
        end
        lg.setFont(app.fonts.small)
        lg.setColor(P.shadow)
        lg.printf(item.description, 251, y + 23, 560, "left")
        lg.setColor(P.inkLight)
        lg.printf(item.description, 250, y + 22, 560, "left")
    end

    Draw.buttonClickable("gs_back", 230, 600, 100, 28, "Back", false, app.fonts.small, function()
        app.mode = "landmark"
    end)
    Draw.textShadow("Cash: $" .. app.player.cash, 370, 604, app.fonts.body, P.gold)
end

-- =============================================================================
-- Fishing Panel
-- =============================================================================

function UI.drawFishing(app)
    local mini = app.fishing
    if not mini then return end
    local time = love.timer.getTime()

    -- Scene dimensions (full panel area)
    local px, py, pw, ph = 250, 120, 780, 480

    Draw.panel(px, py, pw, ph)

    -- Draw water scene background inside panel
    local sceneX, sceneY, sceneW, sceneH = px + 15, py + 50, pw - 30, ph - 65
    Scaler.setScissor(sceneX, sceneY, sceneW, sceneH)
    local waterLine = Draw.fishingScene(sceneX, sceneY, sceneW, sceneH, time)
    Scaler.setScissor()

    -- Title + NPC + target info (hidden if not discovered)
    lg.setFont(app.fonts.title)
    Draw.textShadow("Fishing", px + 30, py + 12, app.fonts.title, P.burgundy)
    UI.drawNpcPortrait("fishing", px + pw, py, ph, nil, app.player.currentLandmarkId)
    lg.setFont(app.fonts.small)
    if mini.discovered then
        Draw.textShadow(mini.target.name .. "  $" .. mini.target.value, px + 200, py + 20, app.fonts.small, P.ink)
    else
        Draw.textShadow("???  $???", px + 200, py + 20, app.fonts.small, P.inkLight)
    end

    if mini.phase == "cast" and mini.active then
        -- Rod on dock
        local rodX = sceneX + 90
        local rodY = waterLine - 14

        -- Landing point moves with marker
        local landMinX = sceneX + 160
        local landMaxX = sceneX + sceneW - 40
        local landX = landMinX + (landMaxX - landMinX) * mini.marker
        local landY = waterLine + 10

        -- Draw cast line arc
        Draw.fishingCastLine(rodX, rodY, landX, landY, time)

        -- Sweet spot ripples (marker 0.6–0.8)
        if mini.marker >= 0.6 and mini.marker <= 0.8 then
            local sweetX = landX
            Draw.fishingRipples(sweetX, landY, 20, time, 0.6)
        end

        -- Splash animation if just cast
        if mini.splashTime then
            Draw.fishingSplash(landX, landY, time - mini.splashTime)
        end

        -- Power bar overlay at bottom of scene
        local barX, barY, barW, barH = sceneX + 40, sceneY + sceneH - 50, sceneW - 80, 24
        lg.setColor(0, 0, 0, 0.5)
        lg.rectangle("fill", barX, barY, barW, barH, 6, 6)

        -- Sweet spot zone (0.6–0.8)
        local sweetStart = barX + barW * 0.6
        local sweetWidth = barW * 0.2
        lg.setColor(P.green[1], P.green[2], P.green[3], 0.5)
        lg.rectangle("fill", sweetStart, barY, sweetWidth, barH, 6, 6)

        -- Power marker
        local markerX = barX + barW * mini.marker
        lg.setColor(P.goldBright)
        lg.rectangle("fill", markerX - 3, barY - 4, 6, barH + 8, 2, 2)

        -- Border
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5)
        lg.setLineWidth(1)
        lg.rectangle("line", barX, barY, barW, barH, 6, 6)

        lg.setFont(app.fonts.small)
        local castHint = "Press Space to cast! Aim for the green zone."
        if mini.splashTime then
            castHint = "Missed! Fish spooked — new one on the line."
        end
        Draw.textShadow(castHint, sceneX + 40, sceneY + sceneH - 22, app.fonts.small, P.cream)

        -- Clickable cast bar
        local Fishing = require("src.fishing")
        Input.registerButton("fish_cast", barX, barY, barW, barH, function()
            Fishing.tryCast(app)
        end)

    elseif mini.phase == "reel" and mini.active then
        -- Reel column on right side, semi-transparent over water scene
        local colW, colH = 50, sceneH - 20
        local colX = sceneX + sceneW - colW - 20
        local colY = sceneY + 10

        -- Dark backing for readability
        lg.setColor(0, 0, 0, 0.55)
        lg.rectangle("fill", colX, colY, colW, colH, 8, 8)

        -- Water gradient hint inside column
        lg.setColor(P.teal[1], P.teal[2], P.teal[3], 0.15)
        lg.rectangle("fill", colX, colY, colW, colH, 8, 8)

        -- Reel zone (player-controlled, green with shimmer)
        local zoneSize = mini.reelZoneSize or 0.2
        local zonePixels = colH * zoneSize
        local zoneCenter = colY + colH * (1 - mini.reelZonePos)
        local zoneTop = zoneCenter - zonePixels / 2
        local shimmer = 0.45 + math.sin(time * 4) * 0.08
        lg.setColor(P.green[1], P.green[2], P.green[3], shimmer)
        lg.rectangle("fill", colX, math.max(colY, zoneTop), colW, math.min(zonePixels, colH), 6, 6)

        -- Fish sprite in column
        local fishY = colY + colH * (1 - mini.fishPos)
        local fishMovingUp = mini.reeling
        Draw.fishSprite(colX + colW / 2, fishY, mini.target.id, 32, fishMovingUp)

        -- Column border
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5)
        lg.setLineWidth(1)
        lg.rectangle("line", colX, colY, colW, colH, 8, 8)

        -- Ripples on water surface at fish horizontal position
        local fishWaterX = sceneX + sceneW * 0.4 + (sceneW * 0.3) * mini.fishPos
        Draw.fishingRipples(fishWaterX, waterLine + 5, 15, time, 0.4)

        -- Progress bar at bottom of scene
        local progX, progY, progW, progH = sceneX + 30, sceneY + sceneH - 40, sceneW - colW - 80, 16
        lg.setColor(0, 0, 0, 0.5)
        lg.rectangle("fill", progX, progY, progW, progH, 4, 4)
        lg.setColor(P.amber)
        lg.rectangle("fill", progX, progY, progW * math.max(0, mini.progress), progH, 4, 4)
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5)
        lg.setLineWidth(1)
        lg.rectangle("line", progX, progY, progW, progH, 4, 4)

        -- Labels
        lg.setFont(app.fonts.small)
        Draw.textShadow("Hold Space to reel! Keep fish in green.", sceneX + 30, sceneY + sceneH - 20, app.fonts.small, P.cream)

        -- Behavior label (hidden if not discovered)
        if mini.discovered then
            local behaviorLabel = mini.target.behavior or "?"
            Draw.textShadow("Behavior: " .. behaviorLabel, sceneX + 10, sceneY + 5, app.fonts.small, P.cream)
        else
            Draw.textShadow("Behavior: ???", sceneX + 10, sceneY + 5, app.fonts.small, P.cream)
        end

        -- Clickable reel zone
        local Fishing = require("src.fishing")
        Input.registerButton("fish_reel", colX - 40, colY, colW + 80, colH, function()
            Fishing.setReeling(app, true)
        end)

    elseif not mini.active then
        -- Result screen over the water scene
        local cx = sceneX + sceneW / 2
        local cy = sceneY + sceneH * 0.4

        if mini.result == "caught" then
            -- Large fish sprite centered (always revealed on catch)
            Draw.fishSprite(cx, cy, mini.target.id, 128, false)
            lg.setFont(app.fonts.title)
            Draw.textShadow("Caught!", cx - 60, cy + 80, app.fonts.title, P.green)
            lg.setFont(app.fonts.body)
            local sellPrice = app:getFishSellPrice(mini.target)
            local priceLabel = "$" .. sellPrice
            if sellPrice > mini.target.value then
                priceLabel = priceLabel .. " (premium!)"
            end
            Draw.textShadow(mini.target.name .. "  " .. priceLabel, cx - 100, cy + 115, app.fonts.body, P.ink)
        else
            -- Splash effect where fish escaped
            Draw.fishingSplash(cx, cy, (time % 2.0))
            lg.setFont(app.fonts.title)
            Draw.textShadow("Got Away!", cx - 70, cy + 40, app.fonts.title, P.red)
            lg.setFont(app.fonts.body)
            if mini.discovered then
                Draw.textShadow(mini.target.name .. " escaped.", cx - 80, cy + 75, app.fonts.body, P.inkLight)
            else
                Draw.textShadow("Something escaped.", cx - 80, cy + 75, app.fonts.body, P.inkLight)
            end
        end

        Draw.buttonClickable("fish_continue", cx - 60, cy + 150, 120, 30, "Continue", false, app.fonts.body, function()
            app.mode = "landmark"
            app.fishing = nil
        end)
    end
end

-- =============================================================================
-- Diary (scrollable log panel)
-- =============================================================================

local DIARY_X = 960
local DIARY_Y = 48
local DIARY_W = 310
local DIARY_H = 630
local DIARY_TAB_W = 28

-- Category colors for diary entries
local diaryCatColors = {
    event   = P.burgundy,
    action  = P.ink,
    system  = P.inkLight,
}

function UI.drawDiary(app)
    local diary = app.diary
    local hasEntries = diary and #diary > 0

    -- Toggle tab (always visible on right edge)
    local tabX = app.diaryOpen and DIARY_X - DIARY_TAB_W or (1280 - DIARY_TAB_W)
    local tabY = DIARY_Y + 20
    local tabH = 90
    local tabHovered = Input.isHovered("diary_tab")

    -- Tab background
    lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], tabHovered and 0.95 or 0.82)
    lg.rectangle("fill", tabX, tabY, DIARY_TAB_W, tabH, 4, 4)
    lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], 0.5)
    lg.setLineWidth(1.5)
    lg.rectangle("line", tabX, tabY, DIARY_TAB_W, tabH, 4, 4)

    -- Tab text (vertical)
    lg.setFont(app.fonts.small)
    local tabLabel = app.diaryOpen and ">" or "Log"
    if not app.diaryOpen and hasEntries then
        -- Show unread dot
        lg.setColor(P.gold)
        lg.circle("fill", tabX + DIARY_TAB_W / 2, tabY + 10, 4)
    end
    lg.setColor(tabHovered and P.goldBright or P.burgundy)
    for ci = 1, #tabLabel do
        local ch = tabLabel:sub(ci, ci)
        local chW = app.fonts.small:getWidth(ch)
        lg.print(ch, tabX + (DIARY_TAB_W - chW) / 2, tabY + 16 + (ci - 1) * 16)
    end

    Input.registerButton("diary_tab", tabX, tabY, DIARY_TAB_W, tabH, function()
        app.diaryOpen = not app.diaryOpen
    end)

    -- If closed, just draw the tab
    if not app.diaryOpen or not hasEntries then return end

    -- Panel background
    lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], 0.92)
    lg.rectangle("fill", DIARY_X, DIARY_Y, DIARY_W, DIARY_H, 6, 6)

    -- Border
    lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], 0.5)
    lg.setLineWidth(2)
    lg.rectangle("line", DIARY_X, DIARY_Y, DIARY_W, DIARY_H, 6, 6)

    -- Header
    lg.setFont(app.fonts.small)
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5)
    lg.line(DIARY_X + 10, DIARY_Y + 22, DIARY_X + DIARY_W - 10, DIARY_Y + 22)
    Draw.textShadow("Captain's Log", DIARY_X + 10, DIARY_Y + 5, app.fonts.small, P.burgundy)

    -- Scrollable content area
    local contentY = DIARY_Y + 28
    local contentH = DIARY_H - 36
    local lineH = 18
    local maxVisible = math.floor(contentH / lineH)

    -- Clamp scroll
    app.diaryScroll = math.max(0, math.min(app.diaryScroll, math.max(0, #diary - maxVisible)))

    -- Set scissor to clip text
    Scaler.setScissor(DIARY_X + 2, contentY, DIARY_W - 4, contentH)
    lg.setFont(app.fonts.small)

    -- Render entries from newest at the top (reverse order)
    local y = contentY + 2
    local startIdx = #diary - app.diaryScroll
    local rendered = 0

    for i = startIdx, 1, -1 do
        if rendered >= maxVisible then break end
        local entry = diary[i]
        local color = diaryCatColors[entry.category] or P.ink

        -- Day label
        local dayLabel = "Day " .. entry.day .. ": "
        local dayW = app.fonts.small:getWidth(dayLabel)

        -- Word-wrap
        local text = entry.text
        local font = app.fonts.small
        local lines = {}
        local remaining = text
        while #remaining > 0 do
            local fitLen = #remaining
            while font:getWidth(remaining:sub(1, fitLen)) > DIARY_W - 20 and fitLen > 1 do
                local spaceIdx = remaining:sub(1, fitLen):match(".*()%s")
                if spaceIdx and spaceIdx > 1 then
                    fitLen = spaceIdx - 1
                else
                    fitLen = fitLen - 1
                end
            end
            lines[#lines + 1] = remaining:sub(1, fitLen)
            remaining = remaining:sub(fitLen + 1):match("^%s*(.*)$") or ""
        end

        -- First line with day prefix
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.7)
        lg.print(dayLabel, DIARY_X + 8, y)
        lg.setColor(color)
        lg.print(lines[1] or "", DIARY_X + 8 + dayW, y)
        y = y + lineH
        rendered = rendered + 1

        -- Continuation lines
        for li = 2, #lines do
            if rendered >= maxVisible then break end
            lg.setColor(color)
            lg.print(lines[li], DIARY_X + 18, y)
            y = y + lineH
            rendered = rendered + 1
        end
    end

    Scaler.setScissor()

    -- Scroll indicator
    if #diary > maxVisible then
        local scrollRatio = app.diaryScroll / math.max(1, #diary - maxVisible)
        local trackH = contentH - 20
        local thumbH = math.max(20, trackH * (maxVisible / #diary))
        local thumbY = contentY + 6 + scrollRatio * (trackH - thumbH)

        lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.3)
        lg.rectangle("fill", DIARY_X + DIARY_W - 8, contentY + 4, 4, trackH, 2, 2)
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5)
        lg.rectangle("fill", DIARY_X + DIARY_W - 8, thumbY, 4, thumbH, 2, 2)
    end
end

-- =============================================================================
-- Overlay and Notifications
-- =============================================================================

function UI.drawOverlay(app)
    if not app.overlayMessage then return end

    lg.setColor(P.overlay)
    lg.rectangle("fill", 0, 0, 1280, 720)

    Draw.panel(280, 210, 720, 230)
    lg.setFont(app.fonts.title)
    Draw.textCentered(app.overlayMessage.title, 280, 240, 720, app.fonts.title, P.burgundy)
    lg.setFont(app.fonts.body)
    Draw.textCentered(app.overlayMessage.body, 340, 310, 600, app.fonts.body, P.ink)
    Draw.buttonClickable("overlay_dismiss", 440, 388, 200, 36, "Continue", false, app.fonts.body, function()
        app.overlayMessage = nil
    end)
end

function UI.drawDayFade(app)
    if not app.dayFade then return end
    local fade = app.dayFade
    local halfDur = fade.duration * 0.5
    local alpha
    if fade.phase == "out" then
        alpha = math.min(1, fade.timer / halfDur)
    else
        alpha = math.max(0, 1 - fade.timer / halfDur)
    end
    lg.setColor(0, 0, 0, alpha)
    lg.rectangle("fill", 0, 0, 1280, 720)

    -- Show "Resting..." text at peak darkness
    if alpha > 0.7 then
        local textAlpha = math.min(1, (alpha - 0.7) / 0.3)
        lg.setFont(app.fonts.title)
        lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], textAlpha)
        lg.printf("Resting...", 0, 330, 1280, "center")
    end
end

function UI.drawNotifications(notifications, font)
    local y = 50
    for _, item in ipairs(notifications) do
        Draw.notification(22, y, 380, item.text, item.timer, font)
        y = y + 34
    end
end

-- =============================================================================
-- Character Select
-- =============================================================================

function UI.drawCharacterSelect(app)
    -- Background
    lg.setColor(P.skyWash)
    lg.rectangle("fill", 0, 0, 1280, 720)
    Draw.mapBackground(0, 0, 1280, 720)

    -- Title
    Draw.panel(60, 30, 500, 50)
    lg.setFont(app.fonts.title)
    Draw.textShadow("Choose Your Character", 80, 38, app.fonts.title, P.burgundy)

    -- Character panels
    local panelW = 270
    local panelH = 540
    local startX = 40
    local panelY = 100
    local gap = 15

    for i, charId in ipairs(Data.characterOrder) do
        local char = Data.characters[charId]
        local px = startX + (i - 1) * (panelW + gap)
        local selected = (i == app.charSelectIndex)

        -- Highlight border for selected
        if selected then
            lg.setColor(P.burgundy)
            lg.rectangle("fill", px - 3, panelY - 3, panelW + 6, panelH + 6, 6, 6)
        end

        Draw.panel(px, panelY, panelW, panelH)

        local cx = px + 15
        local cy = panelY + 12

        -- Portrait
        local Assets = require("src.assets")
        local portrait = Assets.get("portraits", "char_" .. charId)
        if portrait then
            local pw, ph = portrait:getWidth(), portrait:getHeight()
            local pScale = 100 / math.max(pw, ph)
            local portraitX = px + panelW / 2
            local portraitY = cy + 50
            -- Portrait background circle
            lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.3)
            lg.circle("fill", portraitX, portraitY, 54)
            if selected then
                lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.6)
                lg.setLineWidth(2)
                lg.circle("line", portraitX, portraitY, 55)
            end
            lg.setColor(1, 1, 1)
            lg.draw(portrait, portraitX, portraitY, 0, pScale, pScale, pw / 2, ph / 2)
            cy = cy + 110
        end

        -- Name
        lg.setFont(app.fonts.title)
        local nameColor = selected and P.burgundy or P.ink
        Draw.textCentered(char.name, px, cy, panelW, app.fonts.title, nameColor)
        cy = cy + 38

        -- Description
        lg.setFont(app.fonts.body)
        lg.setColor(P.ink)
        lg.printf(char.description, cx, cy, panelW - 30)
        cy = cy + 56

        -- Starting conditions
        lg.setFont(app.fonts.small)
        local textW = panelW - 30

        lg.setColor(P.inkLight)
        lg.printf("-- Starting Conditions --", cx, cy, textW, "left")
        cy = cy + 22

        -- Cash
        lg.setColor(P.ink)
        lg.printf("Cash: $" .. char.startingCash, cx, cy, textW, "left")
        cy = cy + 20

        -- Location
        local landmark = nil
        for _, lm in ipairs(Data.landmarks) do
            if lm.id == char.startingLandmarkId then landmark = lm break end
        end
        lg.printf("Location: " .. (landmark and landmark.name or char.startingLandmarkId), cx, cy, textW, "left")
        cy = cy + 20

        -- Fleet
        if #char.startingFleet > 0 then
            for _, shipId in ipairs(char.startingFleet) do
                local t = Fleet.getVehicleTemplate(shipId)
                lg.printf("Ship: " .. (t and t.name or shipId), cx, cy, textW, "left")
                cy = cy + 20
            end
        end

        -- Garage
        if #char.startingGarage > 0 then
            for _, carId in ipairs(char.startingGarage) do
                local t = Fleet.getVehicleTemplate(carId)
                lg.printf("Car: " .. (t and t.name or carId), cx, cy, textW, "left")
                cy = cy + 20
            end
        else
            lg.printf("Car: None (barefoot)", cx, cy, textW, "left")
            cy = cy + 20
        end

        -- Items
        local hasItems = false
        for itemId, qty in pairs(char.startingItems) do
            hasItems = true
            local itemName = itemId
            for _, item in ipairs(Data.items) do
                if item.id == itemId then itemName = item.name break end
            end
            lg.printf("Item: " .. itemName .. " x" .. qty, cx, cy, textW, "left")
            cy = cy + 20
        end

        -- Fleet/garage max
        if char.maxFleetSize ~= 10 or char.maxGarageSize ~= 10 then
            lg.printf("Max Fleet/Garage: " .. char.maxFleetSize .. "/" .. char.maxGarageSize, cx, cy, textW, "left")
            cy = cy + 20
        end

        cy = cy + 10

        -- Passive
        lg.setColor(P.inkLight)
        lg.printf("-- Passive --", cx, cy, textW, "left")
        cy = cy + 22
        lg.setColor(P.burgundy)
        lg.printf(char.passive, cx, cy, panelW - 30)

        -- Clickable region for the entire panel (select on click)
        local idx = i
        local cId = charId
        Input.registerButton("char_panel_" .. i, px, panelY, panelW, panelH, function()
            if app.charSelectIndex == idx then
                -- Double-click / click on already selected = confirm
                app:newGame(cId)
                app:centerMapOnPlayer()
                app.mode = "map"
            else
                app.charSelectIndex = idx
            end
        end)
    end

    -- Confirm button
    local confirmY = panelY + panelH + 15
    local selectedChar = Data.characterOrder[app.charSelectIndex]
    local selectedName = Data.characters[selectedChar] and Data.characters[selectedChar].name or "?"
    Draw.buttonClickable("char_confirm", 60, confirmY, 300, 40,
        "Play as " .. selectedName, false, app.fonts.body, function()
            app:newGame(selectedChar)
            app:centerMapOnPlayer()
            app.mode = "map"
        end)

    -- Back button
    Draw.buttonClickable("char_back", 380, confirmY, 120, 40,
        "Back", false, app.fonts.body, function()
            app.mode = "menu"
        end)

    -- Controls hint
    lg.setFont(app.fonts.small)
    Draw.textShadow("Click a character or use arrow keys + Enter.", 520, confirmY + 12, app.fonts.small, P.inkLight)
end

-- =============================================================================
-- Town Hall
-- =============================================================================


-- =============================================================================
-- Location View (full-screen when docked at a landmark)
-- =============================================================================

-- Hotspot regions: per-landmark mapping of services to pixel rects {x, y, w, h}
-- Coordinates are relative to the 1280x680 background image
local locationHotspots = {
    wauregan_pizza = {
        shop      = { 40, 200, 300, 360 },
        shipyard  = { 360, 200, 300, 180 },
        warehouse = { 360, 400, 300, 180 },
    },
    halfway_house = {
        shop           = { 30, 200, 380, 360 },
        shipyard       = { 460, 200, 380, 360 },
        warehouse      = { 680, 420, 220, 160 },
        moneylender    = { 30, 420, 200, 160 },
        general_store  = { 250, 400, 200, 180 },
    },
    dunkin = {
        shop = { 250, 200, 430, 380 },
        bank = { 900, 200, 380, 380 },
    },
    colonial_woods = {
        shop          = { 380, 220, 280, 250 },
        fishing       = { 40, 260, 300, 240 },
        warehouse     = { 700, 220, 300, 280 },
        general_store = { 700, 200, 300, 120 },
    },
    provi_park = {
        shop      = { 30, 220, 300, 340 },
        fishing   = { 350, 350, 500, 280 },
    },
    providence = {
        shop           = { 140, 340, 200, 200 },
        shipyard       = { 700, 400, 250, 180 },
        fishing        = { 30, 400, 130, 180 },
        bank           = { 370, 280, 200, 200 },
        warehouse      = { 600, 280, 180, 180 },
        moneylender    = { 820, 280, 180, 200 },
        general_store  = { 950, 340, 200, 200 },
    },
    new_london = {
        shop     = { 400, 260, 280, 240 },
        shipyard = { 30, 220, 350, 280 },
        bank     = { 700, 260, 280, 240 },
        fishing  = { 950, 300, 280, 250 },
    },
    vagrant_camp = {
        shop        = { 350, 240, 250, 240 },
        fishing     = { 750, 200, 350, 350 },
        moneylender = { 50, 240, 280, 260 },
    },
}

-- Service labels for display
local serviceLabels = {
    shop = "Market", shipyard = "Shipyard", fishing = "Fishing",
    bank = "Bank", warehouse = "Warehouse", moneylender = "Moneylender",
    general_store = "General Store",
}

-- Click callback for a service
local function serviceCallback(app, svc, landmark)
    if svc == "shop" then
        app.mode = "shop"; app.shopIndex = 1
    elseif svc == "shipyard" then
        app.mode = "shipyard"; app.shipyardFleetIndex = 1; app.shipyardBuyIndex = 1
        if landmark.access == "land" then
            app.shipyardCategory = "cars"
        else
            app.shipyardCategory = "boats"
        end
    elseif svc == "fishing" then
        app:startFishing()
    elseif svc == "bank" then
        app.mode = "bank"
    elseif svc == "warehouse" then
        app.mode = "warehouse"
    elseif svc == "moneylender" then
        app.mode = "moneylender"
    elseif svc == "general_store" then
        app.mode = "general_store"
    end
end

function UI.drawLocationView(app)
    local landmark = findLandmarkById(app.player.currentLandmarkId)
    if not landmark then return end

    local time = love.timer.getTime()
    local viewX, viewY, viewW, viewH = 0, 42, 1280, 678
    local Assets = require("src.assets")

    -- Location background (sprite or procedural fallback)
    local bgSprite = Assets.get("locations", landmark.id)
    if bgSprite then
        lg.setColor(1, 1, 1)
        lg.draw(bgSprite, viewX, viewY, 0, viewW / bgSprite:getWidth(), viewH / bgSprite:getHeight())
    else
        Draw.zoneBackground(landmark.zone, viewX, viewY, viewW, viewH, time)
    end

    -- Location name banner
    Draw.panel(viewX + 340, viewY + 10, 600, 60)
    lg.setFont(app.fonts.title)
    Draw.textCentered(landmark.name, viewX + 340, viewY + 22, 600, app.fonts.title, P.burgundy)

    -- Description
    lg.setFont(app.fonts.small)
    lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], 0.8)
    lg.rectangle("fill", viewX + 340, viewY + 74, 600, 30, 4, 4)
    lg.setColor(P.ink)
    lg.printf(landmark.description, viewX + 360, viewY + 78, 560, "center")

    -- Build ordered service list
    local serviceKeys = { "shop", "shipyard", "fishing", "bank", "warehouse", "moneylender", "general_store" }
    local services = {}
    for _, sKey in ipairs(serviceKeys) do
        if landmark.services[sKey] then
            services[#services + 1] = sKey
        end
    end
    local N = #services

    -- Get hotspot map for this location
    local hotspots = locationHotspots[landmark.id]

    -- Draw hotspot regions
    if hotspots and N > 0 then
        -- Scale factors (background is 1280x680, displayed at viewW x viewH)
        local sx = viewW / 1280
        local sy = viewH / 680

        for i, sKey in ipairs(services) do
            local hs = hotspots[sKey]
            if hs then
                local hx = viewX + hs[1] * sx
                local hy = viewY + hs[2] * sy
                local hw = hs[3] * sx
                local hh = hs[4] * sy

                local btnId = "loc_svc_" .. sKey
                local hovered = Input.isHovered(btnId)

                if hovered then
                    -- Glow fill
                    local alpha = 0.18 + math.sin(time * 3) * 0.06
                    lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], alpha)
                    lg.rectangle("fill", hx, hy, hw, hh, 8, 8)
                    -- Gold border
                    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.8)
                    lg.setLineWidth(3)
                    lg.rectangle("line", hx, hy, hw, hh, 8, 8)
                end

                -- Label badge (always visible, positioned at top-center of hotspot)
                lg.setFont(app.fonts.body)
                local label = i .. "  " .. serviceLabels[sKey]
                local labelW = app.fonts.body:getWidth(label)
                local labelH = app.fonts.body:getHeight()
                local lx = hx + (hw - labelW) / 2 - 8
                local ly = hy - labelH - 8

                -- Clamp label to screen
                lx = math.max(4, math.min(lx, 1280 - labelW - 20))
                ly = math.max(viewY + 4, ly)

                -- Badge background
                local badgeAlpha = hovered and 0.95 or 0.75
                lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], badgeAlpha)
                lg.rectangle("fill", lx, ly, labelW + 16, labelH + 6, 4, 4)
                if hovered then
                    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.8)
                    lg.setLineWidth(1.5)
                    lg.rectangle("line", lx, ly, labelW + 16, labelH + 6, 4, 4)
                end

                -- Label text
                local labelColor = hovered and P.goldBright or P.ink
                Draw.textShadow(label, lx + 8, ly + 3, app.fonts.body, labelColor)

                -- Click handler
                local sv = sKey
                Input.registerButton(btnId, hx, hy, hw, hh, function()
                    serviceCallback(app, sv, landmark)
                end)
            end
        end
    end

    -- Bottom action bar (opaque panel for readability)
    local barY = viewY + viewH - 56
    lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], 0.92)
    lg.rectangle("fill", 0, barY - 6, 1280, 62, 0, 0)
    lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], 0.4)
    lg.setLineWidth(1)
    lg.line(0, barY - 6, 1280, barY - 6)

    local btnW, btnH = 170, 38
    local btnGap = 14
    local btnStartX = 30

    -- Travel button
    local travelLabel = "Travel"
    local access = landmark.access or "both"
    if access == "water" then
        travelLabel = "Set Sail"
    elseif access == "land" then
        travelLabel = "Hit the Road"
    end
    Draw.buttonClickable("loc_sail", btnStartX, barY, btnW, btnH, travelLabel, false, app.fonts.body, function()
        app.mode = "travel_select"
    end)

    -- Sell fish
    Draw.buttonClickable("loc_sell_fish", btnStartX + btnW + btnGap, barY, btnW, btnH, "Sell Fish", false, app.fonts.body, function()
        app:trySellFish()
    end)

    -- Repair (if shipyard and damaged)
    local nextBtnX = btnStartX + (btnW + btnGap) * 2
    if landmark.services.shipyard then
        local fleetCost = Fleet.getRepairCost(app.player.fleet)
        local garageCost = Fleet.getRepairCost(app.player.garage or {})
        local repairCost = fleetCost + garageCost
        if repairCost > 0 then
            Draw.buttonClickable("loc_repair", nextBtnX, barY, btnW + 50, btnH, "Repair ($" .. repairCost .. ")", false, app.fonts.body, function()
                local fc = Fleet.getRepairCost(app.player.fleet)
                local gc = Fleet.getRepairCost(app.player.garage or {})
                local cost = fc + gc
                if cost > 0 and app.player.cash >= cost then
                    app.player.cash = app.player.cash - cost
                    Fleet.repairAll(app.player.fleet)
                    if app.player.garage then Fleet.repairAll(app.player.garage) end
                    app:addNotification("All vehicles repaired for $" .. cost)
                elseif cost == 0 then
                    app:addNotification("Everything is at full health.")
                else
                    app:addNotification("Not enough cash for repairs.")
                end
            end)
        end
    end

    -- Rest button (right side of bar)
    local restX = 1280 - btnW - 30
    local hoursLeft = app:getHoursLeft()
    local restLabel = hoursLeft > 0 and ("Rest (" .. hoursLeft .. "h left)") or "Rest (new day)"
    Draw.buttonClickable("loc_rest", restX, barY, btnW, btnH, restLabel, false, app.fonts.body, function()
        app:endDay()
    end)

    -- Map button
    Draw.buttonClickable("loc_map", restX - btnW - btnGap, barY, btnW, btnH, "Map", false, app.fonts.body, function()
        app.mode = "map"
    end)
end

return UI
