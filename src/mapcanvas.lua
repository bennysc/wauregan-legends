local P = require("src.palette")
local Draw = require("src.draw")
local Data = require("src.data")

local MapCanvas = {}

local lg = love.graphics

MapCanvas.landCanvas = nil
MapCanvas.mapX = 0
MapCanvas.mapY = 0
MapCanvas.mapW = 0
MapCanvas.mapH = 0

-- =============================================================================
-- Region definitions (pixel coords relative to map origin)
-- =============================================================================

-- Long Island Sound coastline (x, y pairs relative to map origin)
MapCanvas.soundCoast = {
    0, 500,
    60, 505,
    140, 510,
    220, 518,
    320, 528,
    440, 545,
    560, 562,
    680, 575,
    780, 590,
    860, 602,
    940, 615,
    1000, 625,
    1060, 630,
}

-- Narragansett Bay coastline (x, y pairs relative to map origin)
MapCanvas.bayCoast = {
    1120, 220,
    1105, 260,
    1085, 300,
    1060, 340,
    1040, 380,
    1020, 420,
    1005, 460,
    990, 500,
    975, 540,
    960, 580,
    950, 620,
    940, 630,
}

-- Quinebaug River control points (relative to map origin)
MapCanvas.quinebaug = {
    110, 0,
    115, 60,
    120, 120,
    125, 180,
    128, 240,
    125, 300,
    128, 360,
    132, 420,
    138, 480,
    145, 540,
    150, 600,
    155, 630,
}

-- Moosup River (tributary)
MapCanvas.moosup = {
    310, 160,
    280, 190,
    250, 220,
    220, 250,
    190, 275,
    160, 300,
    140, 325,
    130, 340,
}

-- Forest region (Pachaug State Forest) - polygon outline
MapCanvas.forestPoly = {
    360, 50,
    440, 35,
    560, 40,
    640, 55,
    660, 100,
    650, 170,
    620, 210,
    540, 225,
    420, 220,
    360, 190,
    340, 130,
    350, 70,
}

-- Road connections (landmark pairs with pixel coords)
MapCanvas.roads = {}

-- Lake
MapCanvas.lakeX = 860
MapCanvas.lakeY = 230
MapCanvas.lakeRX = 55
MapCanvas.lakeRY = 32

-- Water route connections (for display)
MapCanvas.waterRoutes = {
    { 920, 320, 1100, 420 },   -- Provi Park -> Providence
    { 1100, 420, 200, 550 },   -- Providence -> New London
    { 160, 340, 120, 240 },    -- Wauregan -> Vagrant Camp
    { 160, 340, 200, 550 },    -- Wauregan -> New London
}

-- =============================================================================
-- Build road list from Data
-- =============================================================================

local function buildRoads(mapX, mapY)
    local lmById = {}
    for _, lm in ipairs(Data.landmarks) do lmById[lm.id] = lm end

    local roadPairs = {
        { "wauregan_pizza", "halfway_house" },
        { "wauregan_pizza", "dunkin" },
        { "halfway_house", "dunkin" },
        { "halfway_house", "colonial_woods" },
        { "dunkin", "provi_park" },
        { "colonial_woods", "provi_park" },
    }

    MapCanvas.roads = {}
    for _, pair in ipairs(roadPairs) do
        local a, b = lmById[pair[1]], lmById[pair[2]]
        if a and b then
            MapCanvas.roads[#MapCanvas.roads + 1] = {
                a.x - mapX, a.y - mapY,
                b.x - mapX, b.y - mapY,
            }
        end
    end
end

-- =============================================================================
-- Painting helpers
-- =============================================================================

-- Build a closed polygon for the ocean region south of the sound coastline
local function buildSoundPolygon(coast, mapW, mapH)
    local poly = {}
    -- Coastline points (left to right)
    for i = 1, #coast do
        poly[#poly + 1] = coast[i]
    end
    -- Close along bottom and left edges
    poly[#poly + 1] = mapW  -- bottom-right x
    poly[#poly + 1] = mapH  -- bottom-right y
    poly[#poly + 1] = 0     -- bottom-left x
    poly[#poly + 1] = mapH  -- bottom-left y
    return poly
end

-- Build a closed polygon for the bay (east side)
local function buildBayPolygon(coast, mapW, mapH)
    local poly = {}
    -- Coastline points (top to bottom)
    for i = 1, #coast do
        poly[#poly + 1] = coast[i]
    end
    -- Close along bottom-right and top-right edges
    poly[#poly + 1] = mapW  -- bottom-right x
    poly[#poly + 1] = mapH  -- bottom-right y
    poly[#poly + 1] = mapW  -- top-right x
    poly[#poly + 1] = 0     -- top-right y
    -- Close back to start via top edge
    poly[#poly + 1] = coast[1]  -- back to first x
    poly[#poly + 1] = 0         -- top edge y
    return poly
end

-- Draw soft gradient along a polyline (sandy transition)
local function drawCoastGradient(points, mapX, mapY)
    for i = 1, 6 do
        local alpha = 0.25 - i * 0.038
        if alpha > 0 then
            lg.setColor(P.sand[1], P.sand[2], P.sand[3], alpha)
            lg.setLineWidth(28 - i * 4)
            lg.setLineJoin("bevel")
            local shifted = {}
            for j = 1, #points, 2 do
                shifted[#shifted + 1] = mapX + points[j]
                shifted[#shifted + 1] = mapY + points[j + 1]
            end
            if #shifted >= 4 then
                lg.line(shifted)
            end
        end
    end
end

-- =============================================================================
-- Generate (build static canvas)
-- =============================================================================

function MapCanvas.generate(mapX, mapY, mapW, mapH)
    MapCanvas.mapX = mapX
    MapCanvas.mapY = mapY
    MapCanvas.mapW = mapW
    MapCanvas.mapH = mapH

    buildRoads(mapX, mapY)

    MapCanvas.landCanvas = lg.newCanvas(mapW, mapH)
    lg.setCanvas(MapCanvas.landCanvas)
    lg.clear(0, 0, 0, 0)

    -- 1. Parchment base
    lg.setColor(P.parchment)
    lg.rectangle("fill", 0, 0, mapW, mapH)

    -- Paper grain texture
    lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.03)
    lg.setLineWidth(1)
    for i = 0, 40 do
        local lx = (i * 31) % mapW
        lg.line(lx, 0, lx + 15, mapH)
    end

    -- Age spots
    local rng = love.math.newRandomGenerator(12345)
    for _ = 1, 60 do
        local sx = rng:random() * mapW
        local sy = rng:random() * mapH
        local sr = 8 + rng:random() * 20
        lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.025 + rng:random() * 0.025)
        lg.circle("fill", sx, sy, sr)
    end

    -- 2. Hill regions (soft ellipses, under everything)
    rng = love.math.newRandomGenerator(77)
    for _ = 1, 8 do
        local hx = 80 + rng:random() * 280
        local hy = 80 + rng:random() * 180
        local hw = 35 + rng:random() * 50
        local hh = 18 + rng:random() * 25
        lg.setColor(P.hillTan[1], P.hillTan[2], P.hillTan[3], 0.4)
        lg.ellipse("fill", hx, hy, hw, hh)
        lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], 0.15)
        lg.ellipse("line", hx, hy, hw, hh)
    end
    rng = love.math.newRandomGenerator(88)
    for _ = 1, 5 do
        local hx = 480 + rng:random() * 220
        local hy = 30 + rng:random() * 130
        local hw = 30 + rng:random() * 40
        local hh = 14 + rng:random() * 20
        lg.setColor(P.hillTan[1], P.hillTan[2], P.hillTan[3], 0.35)
        lg.ellipse("fill", hx, hy, hw, hh)
    end

    -- 3. Forest region (soft filled polygon with trees)
    -- Soft green fill
    local fp = {}
    for i = 1, #MapCanvas.forestPoly do
        fp[#fp + 1] = MapCanvas.forestPoly[i]
    end
    lg.setColor(P.forestGreen[1], P.forestGreen[2], P.forestGreen[3], 0.35)
    if #fp >= 6 then
        lg.polygon("fill", fp)
    end
    -- Softer edge glow
    lg.setColor(P.forestGreen[1], P.forestGreen[2], P.forestGreen[3], 0.12)
    lg.setLineWidth(20)
    if #fp >= 6 then
        -- Close the polygon for the line
        local closed = {}
        for i = 1, #fp do closed[i] = fp[i] end
        closed[#closed + 1] = fp[1]
        closed[#closed + 1] = fp[2]
        lg.setLineJoin("bevel")
        lg.line(closed)
    end
    -- Scatter trees
    Draw.trees(370, 50, 280, 180, 42)
    Draw.trees(400, 80, 200, 130, 43)

    -- 4. Ocean regions (filled polygons)
    -- Long Island Sound
    local soundPoly = buildSoundPolygon(MapCanvas.soundCoast, mapW, mapH)
    lg.setColor(P.teal)
    lg.polygon("fill", soundPoly)

    -- Narragansett Bay
    local bayPoly = buildBayPolygon(MapCanvas.bayCoast, mapW, mapH)
    lg.setColor(P.teal)
    lg.polygon("fill", bayPoly)

    -- Coastline gradient transitions (sandy blending)
    drawCoastGradient(MapCanvas.soundCoast, 0, 0)
    drawCoastGradient(MapCanvas.bayCoast, 0, 0)

    -- 5. Lake (Scituate Reservoir)
    -- Sandy ring around lake
    for i = 1, 4 do
        lg.setColor(P.sand[1], P.sand[2], P.sand[3], 0.2 - i * 0.04)
        lg.ellipse("fill", MapCanvas.lakeX, MapCanvas.lakeY, MapCanvas.lakeRX + i * 6, MapCanvas.lakeRY + i * 4)
    end
    lg.setColor(P.teal)
    lg.ellipse("fill", MapCanvas.lakeX, MapCanvas.lakeY, MapCanvas.lakeRX, MapCanvas.lakeRY)

    -- 6. Rivers (painted as thick lines)
    -- Quinebaug River
    local rPoints = {}
    for i = 1, #MapCanvas.quinebaug do
        rPoints[#rPoints + 1] = MapCanvas.quinebaug[i]
    end
    if #rPoints >= 4 then
        -- River bed (wider, darker)
        lg.setColor(P.riverDark)
        lg.setLineWidth(14)
        lg.setLineJoin("bevel")
        lg.line(rPoints)
        -- Main flow
        lg.setColor(P.teal)
        lg.setLineWidth(10)
        lg.line(rPoints)
    end

    -- Moosup River
    local mPoints = {}
    for i = 1, #MapCanvas.moosup do
        mPoints[#mPoints + 1] = MapCanvas.moosup[i]
    end
    if #mPoints >= 4 then
        lg.setColor(P.riverDark)
        lg.setLineWidth(8)
        lg.setLineJoin("bevel")
        lg.line(mPoints)
        lg.setColor(P.teal)
        lg.setLineWidth(5)
        lg.line(mPoints)
    end

    -- 7. Roads (baked in, no more double render)
    for _, road in ipairs(MapCanvas.roads) do
        Draw.road(road, 7)
    end

    -- 8. Edge vignette (darken borders for depth)
    for i = 1, 5 do
        local a = 0.04 - i * 0.007
        if a > 0 then
            lg.setColor(0, 0, 0, a)
            lg.setLineWidth(i * 6)
            lg.rectangle("line", 0, 0, mapW, mapH)
        end
    end

    lg.setCanvas()
end

-- =============================================================================
-- Draw animated water overlays
-- =============================================================================

local function drawWaterWaves(points, mapX, mapY, time, rowCount, amplitude)
    rowCount = rowCount or 5
    amplitude = amplitude or 3
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.3)
    lg.setLineWidth(1)

    -- Get bounding box of points
    local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
    for i = 1, #points, 2 do
        minX = math.min(minX, points[i])
        maxX = math.max(maxX, points[i])
        minY = math.min(minY, points[i + 1])
        maxY = math.max(maxY, points[i + 1])
    end

    for row = 0, rowCount do
        local baseY = mapY + minY + row * ((maxY - minY) / rowCount)
        local wave = {}
        for px = minX, maxX, 8 do
            wave[#wave + 1] = mapX + px
            wave[#wave + 1] = baseY + math.sin(px * 0.03 + time * 1.8 + row * 1.5) * amplitude
        end
        if #wave >= 4 then
            lg.line(wave)
        end
    end
end

local function drawRiverWaves(points, mapX, mapY, time)
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.35)
    lg.setLineWidth(1)
    local wave = {}
    for i = 1, #points, 2 do
        local px, py = points[i], points[i + 1]
        wave[#wave + 1] = mapX + px + math.sin(py * 0.03 + time * 2) * 3
        wave[#wave + 1] = mapY + py
    end
    if #wave >= 4 then
        lg.line(wave)
    end
end

function MapCanvas.drawWater(time)
    local mx, my = MapCanvas.mapX, MapCanvas.mapY

    -- Sound waves
    local soundBounds = {
        0, 510, 300, 540, 600, 570, 900, 610, 1100, 630,
    }
    drawWaterWaves(soundBounds, mx, my, time, 4, 3)

    -- Bay waves
    local bayBounds = {
        1000, 280, 1100, 350, 1150, 450, 1180, 550, 1200, 630,
    }
    drawWaterWaves(bayBounds, mx, my, time, 6, 3)

    -- River wave highlights
    drawRiverWaves(MapCanvas.quinebaug, mx, my, time)
    drawRiverWaves(MapCanvas.moosup, mx, my, time)

    -- Lake waves
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.3)
    lg.setLineWidth(1)
    local lx, ly = mx + MapCanvas.lakeX, my + MapCanvas.lakeY
    for row = -1, 1 do
        local pts = {}
        local baseY = ly + row * (MapCanvas.lakeRY / 2)
        for px = -MapCanvas.lakeRX, MapCanvas.lakeRX, 6 do
            pts[#pts + 1] = lx + px
            pts[#pts + 1] = baseY + math.sin(px * 0.06 + time * 1.5 + row) * 2
        end
        if #pts >= 4 then lg.line(pts) end
    end
end

-- =============================================================================
-- Main draw
-- =============================================================================

function MapCanvas.draw(mapX, mapY, time)
    if MapCanvas.landCanvas then
        lg.setColor(1, 1, 1)
        lg.draw(MapCanvas.landCanvas, mapX, mapY)
    end

    MapCanvas.drawWater(time)
end

return MapCanvas
