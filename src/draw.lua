local P = require("src.palette")
local Input = require("src.input")
local Assets = require("src.assets")

local Draw = {}

local lg = love.graphics

-- =============================================================================
-- Text
-- =============================================================================

function Draw.textShadow(text, x, y, font, color, shadowColor)
    font = font or lg.getFont()
    color = color or P.ink
    shadowColor = shadowColor or P.shadow
    lg.setFont(font)
    lg.setColor(shadowColor)
    lg.print(text, x + 1, y + 1)
    lg.setColor(color)
    lg.print(text, x, y)
end

function Draw.textCentered(text, x, y, w, font, color)
    font = font or lg.getFont()
    color = color or P.ink
    lg.setFont(font)
    lg.setColor(P.shadow)
    lg.printf(text, x + 1, y + 1, w, "center")
    lg.setColor(color)
    lg.printf(text, x, y, w, "center")
end

function Draw.sectionHeader(text, x, y, w, font)
    font = font or lg.getFont()
    lg.setFont(font)
    Draw.textShadow(text, x, y, font, P.ink)
    local tw = font:getWidth(text)
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5)
    lg.setLineWidth(1)
    lg.line(x + tw + 10, y + font:getHeight() / 2, x + w, y + font:getHeight() / 2)
end

-- =============================================================================
-- Panels
-- =============================================================================

function Draw.panel(x, y, w, h, opts)
    opts = opts or {}
    local dark = opts.dark

    -- Background fill
    if dark then
        lg.setColor(0.14, 0.10, 0.07, 0.96)
    else
        lg.setColor(P.parchment)
    end
    lg.rectangle("fill", x, y, w, h, 8, 8)

    -- Parchment texture spots (deterministic from position)
    if not dark then
        local seed = math.floor(x * 7 + y * 13)
        for i = 1, 16 do
            local px = x + 8 + ((seed * i * 37) % (w - 16))
            local py = y + 8 + ((seed * i * 53) % (h - 16))
            local r = 3 + (seed * i * 17) % 8
            lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.06)
            lg.circle("fill", px, py, r)
        end
    end

    -- Edge vignette
    local vigAlpha = dark and 0.15 or 0.08
    for i = 1, 3 do
        local inset = i * 4
        lg.setColor(0, 0, 0, vigAlpha / i)
        lg.rectangle("line", x + inset, y + inset, w - inset * 2, h - inset * 2, 6, 6)
    end

    -- Outer border (burgundy)
    lg.setColor(P.burgundy)
    lg.setLineWidth(3)
    lg.rectangle("line", x, y, w, h, 8, 8)

    -- Inner border (gold)
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.7)
    lg.setLineWidth(1.5)
    lg.rectangle("line", x + 4, y + 4, w - 8, h - 8, 5, 5)

    -- Corner diamonds
    local cs = 5
    local corners = {
        { x + 4, y + 4 },
        { x + w - 4, y + 4 },
        { x + 4, y + h - 4 },
        { x + w - 4, y + h - 4 },
    }
    lg.setColor(P.gold)
    for _, c in ipairs(corners) do
        lg.polygon("fill",
            c[1], c[2] - cs,
            c[1] + cs, c[2],
            c[1], c[2] + cs,
            c[1] - cs, c[2]
        )
    end
end

function Draw.button(x, y, w, h, text, selected, font, hovered)
    font = font or lg.getFont()
    if selected then
        lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.25)
        lg.rectangle("fill", x, y, w, h, 4, 4)
        lg.setColor(P.gold)
        lg.setLineWidth(1.5)
        lg.rectangle("line", x, y, w, h, 4, 4)
        Draw.textShadow(text, x + 10, y + (h - font:getHeight()) / 2, font, P.goldBright)
    elseif hovered then
        lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.15)
        lg.rectangle("fill", x, y, w, h, 4, 4)
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.6)
        lg.setLineWidth(1)
        lg.rectangle("line", x, y, w, h, 4, 4)
        Draw.textShadow(text, x + 10, y + (h - font:getHeight()) / 2, font, P.gold)
    else
        lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.15)
        lg.rectangle("fill", x, y, w, h, 4, 4)
        Draw.textShadow(text, x + 10, y + (h - font:getHeight()) / 2, font, P.inkLight)
    end
end

function Draw.buttonClickable(id, x, y, w, h, text, selected, font, callback)
    local hovered = Input.isHovered(id)
    Draw.button(x, y, w, h, text, selected, font, hovered)
    Input.registerButton(id, x, y, w, h, callback)
end

-- =============================================================================
-- Map Terrain
-- =============================================================================

function Draw.mapBackground(x, y, w, h)
    -- Base parchment
    lg.setColor(P.parchment)
    lg.rectangle("fill", x, y, w, h, 12, 12)

    -- Paper grain lines
    lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.04)
    lg.setLineWidth(1)
    for i = 0, 30 do
        local lx = x + (i * 41) % w
        local ly = y
        lg.line(lx, ly, lx + 20, ly + h)
    end
end

function Draw.mapBorder(x, y, w, h)
    -- Outer burgundy frame
    lg.setColor(P.burgundy)
    lg.setLineWidth(4)
    lg.rectangle("line", x, y, w, h, 12, 12)

    -- Inner gold frame
    lg.setColor(P.gold)
    lg.setLineWidth(2)
    lg.rectangle("line", x + 5, y + 5, w - 10, h - 10, 8, 8)

    -- Tick marks along edges
    lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], 0.5)
    lg.setLineWidth(1)
    for i = 1, math.floor(w / 40) - 1 do
        local tx = x + i * 40
        lg.line(tx, y + 1, tx, y + 6)
        lg.line(tx, y + h - 6, tx, y + h - 1)
    end
    for i = 1, math.floor(h / 40) - 1 do
        local ty = y + i * 40
        lg.line(x + 1, ty, x + 6, ty)
        lg.line(x + w - 6, ty, x + w - 1, ty)
    end
end

function Draw.water(x, y, w, h, time)
    time = time or 0
    -- Base fill
    lg.setColor(P.teal)
    lg.rectangle("fill", x, y, w, h, 8, 8)

    -- Animated wave lines
    lg.setLineWidth(1)
    for row = 0, 6 do
        local baseY = y + 12 + row * (h / 7)
        local points = {}
        lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.35)
        for px = 0, w, 6 do
            points[#points + 1] = x + px
            points[#points + 1] = baseY + math.sin((x + px) * 0.04 + time * 1.8 + row * 1.2) * 3
        end
        if #points >= 4 then
            lg.line(points)
        end
    end
end

function Draw.trees(x, y, w, h, seed)
    seed = seed or 42
    local rng = love.math.newRandomGenerator(seed)
    local treeList = {}
    for _ = 1, 18 do
        treeList[#treeList + 1] = {
            tx = x + 6 + rng:random() * (w - 12),
            ty = y + 6 + rng:random() * (h - 12),
            size = 7 + rng:random() * 6,
        }
    end
    -- Sort by y for depth
    table.sort(treeList, function(a, b) return a.ty < b.ty end)

    for _, t in ipairs(treeList) do
        local s = t.size
        -- Trunk
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", t.tx - 1, t.ty, 2, s * 0.5)
        -- Canopy (two triangles)
        lg.setColor(P.forestDark)
        lg.polygon("fill", t.tx, t.ty - s, t.tx - s * 0.5, t.ty, t.tx + s * 0.5, t.ty)
        lg.setColor(P.forestGreen)
        lg.polygon("fill", t.tx, t.ty - s * 0.7, t.tx - s * 0.4, t.ty - s * 0.1, t.tx + s * 0.4, t.ty - s * 0.1)
    end
end

function Draw.hills(x, y, w, h, count, seed)
    seed = seed or 99
    count = count or 5
    local rng = love.math.newRandomGenerator(seed)
    for _ = 1, count do
        local hx = x + rng:random() * w
        local hy = y + h * 0.4 + rng:random() * (h * 0.5)
        local hw = 30 + rng:random() * 40
        local hh = 12 + rng:random() * 18
        lg.setColor(P.hillTan[1], P.hillTan[2], P.hillTan[3], 0.6)
        lg.ellipse("fill", hx, hy, hw, hh)
        lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], 0.3)
        lg.ellipse("line", hx, hy, hw, hh)
    end
end

function Draw.road(points, width)
    width = width or 7
    if #points < 4 then return end

    -- Road base
    lg.setColor(P.earthBrown)
    lg.setLineWidth(width)
    lg.setLineJoin("bevel")
    lg.line(points)

    -- Center dashes
    lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.5)
    lg.setLineWidth(1)
    for i = 1, #points - 2, 2 do
        local x1, y1 = points[i], points[i + 1]
        local x2, y2 = points[i + 2], points[i + 3]
        local dx, dy = x2 - x1, y2 - y1
        local len = math.sqrt(dx * dx + dy * dy)
        local dashLen = 8
        local gap = 6
        local traveled = 0
        while traveled < len do
            local t1 = traveled / len
            local t2 = math.min((traveled + dashLen) / len, 1)
            lg.line(
                x1 + dx * t1, y1 + dy * t1,
                x1 + dx * t2, y1 + dy * t2
            )
            traveled = traveled + dashLen + gap
        end
    end
end

function Draw.compassRose(cx, cy, size)
    local s = size
    -- Main points (N, S, E, W)
    -- North
    lg.setColor(P.burgundy)
    lg.polygon("fill", cx, cy - s, cx - s * 0.15, cy, cx + s * 0.15, cy)
    -- South
    lg.setColor(P.gold)
    lg.polygon("fill", cx, cy + s, cx - s * 0.15, cy, cx + s * 0.15, cy)
    -- East
    lg.setColor(P.burgundy)
    lg.polygon("fill", cx + s, cy, cx, cy - s * 0.15, cx, cy + s * 0.15)
    -- West
    lg.setColor(P.gold)
    lg.polygon("fill", cx - s, cy, cx, cy - s * 0.15, cx, cy + s * 0.15)

    -- Center dot
    lg.setColor(P.ink)
    lg.circle("fill", cx, cy, 3)
    lg.setColor(P.gold)
    lg.circle("fill", cx, cy, 1.5)

    -- Labels
    local font = lg.getFont()
    lg.setColor(P.ink)
    lg.print("N", cx - font:getWidth("N") / 2, cy - s - 14)
end

-- =============================================================================
-- Landmark Icons
-- =============================================================================

function Draw.landmarkIcon(x, y, zone, selected, accessible, time, landmarkId)
    time = time or 0

    -- Selection pulse (larger radius for 72px icons)
    if selected then
        local pulse = 36 + math.sin(time * 3) * 6
        lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], 0.25)
        lg.circle("fill", x, y, pulse)
        lg.setColor(P.gold)
        lg.setLineWidth(2)
        lg.circle("line", x, y, pulse)
    end

    local alpha = accessible and 1.0 or 0.45

    -- Sprite path (72px icons)
    if landmarkId then
        local sprite = Assets.get("landmarks", landmarkId)
        if sprite then
            local sw, sh = sprite:getWidth(), sprite:getHeight()
            local scale = 72 / math.max(sw, sh)
            lg.setColor(1, 1, 1, alpha)
            lg.draw(sprite, x, y, 0, scale, scale, sw / 2, sh / 2)
            if not accessible then
                lg.setColor(P.red[1], P.red[2], P.red[3], 0.7)
                lg.rectangle("fill", x + 14, y - 4, 14, 12, 2, 2)
                lg.setColor(P.red)
                lg.arc("line", "open", x + 21, y - 4, 5, math.pi, 0)
            end
            return
        end
    end

    -- Procedural fallback icons (scaled 2x for 72px)
    if zone == "town" then
        -- Building: rect body + triangle roof + door
        lg.setColor(P.cream[1], P.cream[2], P.cream[3], alpha)
        lg.rectangle("fill", x - 16, y - 8, 32, 24)
        lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], alpha)
        lg.polygon("fill", x - 20, y - 8, x, y - 28, x + 20, y - 8)
        lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], alpha)
        lg.rectangle("fill", x - 4, y + 4, 8, 12)
        -- Windows
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], alpha * 0.6)
        lg.rectangle("fill", x - 12, y - 4, 6, 6)
        lg.rectangle("fill", x + 6, y - 4, 6, 6)
    elseif zone == "trail" then
        -- Tent: triangle + base
        lg.setColor(P.forestGreen[1], P.forestGreen[2], P.forestGreen[3], alpha)
        lg.polygon("fill", x, y - 28, x - 20, y + 12, x + 20, y + 12)
        lg.setColor(P.forestDark[1], P.forestDark[2], P.forestDark[3], alpha * 0.5)
        lg.polygon("fill", x, y - 28, x, y + 12, x + 20, y + 12)
        lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], alpha)
        lg.rectangle("fill", x - 24, y + 12, 48, 5)
    elseif zone == "coast" then
        -- Dock: planks over water
        lg.setColor(P.teal[1], P.teal[2], P.teal[3], alpha * 0.5)
        lg.rectangle("fill", x - 20, y + 4, 40, 12)
        lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], alpha)
        lg.rectangle("fill", x - 24, y - 4, 48, 8)
        -- Posts
        lg.rectangle("fill", x - 20, y - 12, 5, 28)
        lg.rectangle("fill", x + 15, y - 12, 5, 28)
        -- Bollard tops
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], alpha * 0.6)
        lg.circle("fill", x - 17, y - 14, 4)
        lg.circle("fill", x + 17, y - 14, 4)
    elseif zone == "city" then
        -- Tall building cluster
        -- Back building
        lg.setColor(P.parchmentDark[1] - 0.05, P.parchmentDark[2] - 0.05, P.parchmentDark[3] - 0.05, alpha)
        lg.rectangle("fill", x - 6, y - 32, 24, 46)
        -- Front building
        lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], alpha)
        lg.rectangle("fill", x - 16, y - 24, 24, 38)
        -- Roof edges
        lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], alpha)
        lg.rectangle("fill", x - 18, y - 26, 28, 4)
        lg.rectangle("fill", x - 8, y - 34, 28, 4)
        -- Windows
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], alpha * 0.7)
        for wy = -18, 4, 10 do
            lg.rectangle("fill", x - 12, y + wy, 5, 5)
            lg.rectangle("fill", x - 3, y + wy, 5, 5)
            lg.rectangle("fill", x + 4, y + wy, 5, 5)
            lg.rectangle("fill", x + 11, y + wy, 5, 5)
        end
    end

    -- Lock overlay for inaccessible (scaled up)
    if not accessible then
        lg.setColor(P.red[1], P.red[2], P.red[3], 0.7)
        lg.rectangle("fill", x + 14, y - 4, 14, 12, 2, 2)
        lg.setColor(P.red)
        lg.arc("line", "open", x + 21, y - 4, 5, math.pi, 0)
    end
end

-- =============================================================================
-- Ships
-- =============================================================================

function Draw.ship(x, y, size, mirrored, damage, shipId)
    damage = damage or 0
    size = size or 1.0

    -- Sprite path: try to render from asset first
    if shipId then
        local sprite = Assets.get("ships", shipId)
        if sprite then
            local sw, sh = sprite:getWidth(), sprite:getHeight()
            local scale = (size * 40) / sw
            local sx = mirrored and -scale or scale
            lg.setColor(1, 1, 1)
            lg.draw(sprite, x, y, 0, sx, scale, sw / 2, sh / 2)
            -- Still draw damage smoke on top
            if damage and damage > 0.2 then
                local s = size
                local smokeCount = math.floor(damage * 5)
                for i = 1, smokeCount do
                    local smx = x + (i * 7 - 14) * s
                    local smy = y - 8 * s - i * 4
                    local sr = 3 + i * 1.5
                    lg.setColor(0.3, 0.3, 0.3, 0.3 * damage)
                    lg.circle("fill", smx, smy, sr)
                end
            end
            return
        end
    end

    -- Procedural fallback
    local s = size
    local dir = mirrored and -1 or 1

    -- Hull polygon (curved-ish)
    lg.setColor(P.earthBrown)
    local hull = {
        x - 18 * s * dir, y + 2 * s,
        x - 14 * s * dir, y + 8 * s,
        x + 14 * s * dir, y + 8 * s,
        x + 20 * s * dir, y + 2 * s,
        x + 22 * s * dir, y - 2 * s,
    }
    lg.polygon("fill", hull)

    -- Deck
    lg.setColor(P.parchmentDark)
    lg.rectangle("fill", x - 12 * s * dir, y - 1 * s, 24 * s * dir, 3 * s)

    -- Mast
    lg.setColor(P.ink)
    lg.setLineWidth(2)
    lg.line(x, y + 2 * s, x, y - 16 * s)

    -- Sail
    lg.setColor(P.cream)
    lg.polygon("fill",
        x, y - 14 * s,
        x + 12 * s * dir, y - 8 * s,
        x, y - 4 * s
    )
    lg.setColor(P.ink[1], P.ink[2], P.ink[3], 0.3)
    lg.setLineWidth(1)
    lg.polygon("line",
        x, y - 14 * s,
        x + 12 * s * dir, y - 8 * s,
        x, y - 4 * s
    )

    -- Damage smoke
    if damage > 0.2 then
        local smokeCount = math.floor(damage * 5)
        for i = 1, smokeCount do
            local smx = x + (i * 7 - 14) * s
            local smy = y - 8 * s - i * 4
            local sr = 3 + i * 1.5
            lg.setColor(0.3, 0.3, 0.3, 0.3 * damage)
            lg.circle("fill", smx, smy, sr)
        end
    end
end

-- =============================================================================
-- Cars
-- =============================================================================

function Draw.car(x, y, size, mirrored, damage, carId)
    damage = damage or 0
    size = size or 1.0

    -- Sprite path: try to render from asset first
    if carId then
        local sprite = Assets.get("cars", carId)
        if sprite then
            local sw, sh = sprite:getWidth(), sprite:getHeight()
            local scale = (size * 40) / sw
            local sx = mirrored and -scale or scale
            lg.setColor(1, 1, 1)
            lg.draw(sprite, x, y, 0, sx, scale, sw / 2, sh / 2)
            if damage and damage > 0.2 then
                local smokeCount = math.floor(damage * 4)
                for i = 1, smokeCount do
                    local smx = x + (i * 6 - 10) * size
                    local smy = y - 10 * size - i * 3
                    lg.setColor(0.3, 0.3, 0.3, 0.3 * damage)
                    lg.circle("fill", smx, smy, 3 + i)
                end
            end
            return
        end
    end

    -- Procedural fallback
    local s = size
    local dir = mirrored and -1 or 1

    -- Body (rectangle)
    lg.setColor(P.burgundy)
    lg.rectangle("fill", x - 20 * s * dir, y - 6 * s, 40 * s * dir, 12 * s, 3, 3)

    -- Roof / windshield
    lg.setColor(P.cream)
    lg.polygon("fill",
        x - 6 * s * dir, y - 6 * s,
        x - 2 * s * dir, y - 14 * s,
        x + 10 * s * dir, y - 14 * s,
        x + 14 * s * dir, y - 6 * s
    )

    -- Windshield line
    lg.setColor(P.teal[1], P.teal[2], P.teal[3], 0.6)
    lg.setLineWidth(1)
    lg.line(x - 4 * s * dir, y - 6 * s, x, y - 12 * s)

    -- Wheels
    lg.setColor(P.ink)
    lg.circle("fill", x - 12 * s * dir, y + 6 * s, 5 * s)
    lg.circle("fill", x + 12 * s * dir, y + 6 * s, 5 * s)
    lg.setColor(P.parchmentDark)
    lg.circle("fill", x - 12 * s * dir, y + 6 * s, 2.5 * s)
    lg.circle("fill", x + 12 * s * dir, y + 6 * s, 2.5 * s)

    -- Damage smoke
    if damage > 0.2 then
        local smokeCount = math.floor(damage * 4)
        for i = 1, smokeCount do
            local smx = x + (i * 6 - 10) * s
            local smy = y - 10 * s - i * 3
            lg.setColor(0.3, 0.3, 0.3, 0.3 * damage)
            lg.circle("fill", smx, smy, 3 + i)
        end
    end
end

-- =============================================================================
-- Geographic Terrain
-- =============================================================================

function Draw.river(points, width, time)
    if #points < 4 then return end
    time = time or 0
    width = width or 12

    -- River base
    lg.setColor(P.teal)
    lg.setLineWidth(width)
    lg.setLineJoin("bevel")
    lg.line(points)

    -- Wave animation on top
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.35)
    lg.setLineWidth(1)
    local wavePoints = {}
    for i = 1, #points, 2 do
        local px, py = points[i], points[i + 1]
        wavePoints[#wavePoints + 1] = px + math.sin(py * 0.03 + time * 2) * 3
        wavePoints[#wavePoints + 1] = py
    end
    if #wavePoints >= 4 then
        lg.line(wavePoints)
    end
end

function Draw.lake(x, y, w, h, time)
    time = time or 0
    lg.setColor(P.teal)
    lg.ellipse("fill", x, y, w, h)

    -- Wave lines
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.3)
    lg.setLineWidth(1)
    for row = -2, 2 do
        local points = {}
        local baseY = y + row * (h / 3)
        for px = -w, w, 6 do
            local angle = px * 0.06 + time * 1.5 + row
            points[#points + 1] = x + px
            points[#points + 1] = baseY + math.sin(angle) * 2
        end
        if #points >= 4 then
            lg.line(points)
        end
    end
end

function Draw.coastline(points, time)
    if #points < 4 then return end
    time = time or 0

    -- Fill water area east/south of coastline (simple: draw thick line)
    lg.setColor(P.teal[1], P.teal[2], P.teal[3], 0.4)
    lg.setLineWidth(60)
    lg.setLineJoin("bevel")
    lg.line(points)

    -- Coastline itself
    lg.setColor(P.teal)
    lg.setLineWidth(3)
    lg.line(points)

    -- Foam/wave along coast
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.5)
    lg.setLineWidth(1)
    local wavePoints = {}
    for i = 1, #points, 2 do
        local px, py = points[i], points[i + 1]
        wavePoints[#wavePoints + 1] = px + 4 + math.sin(py * 0.05 + time * 2) * 3
        wavePoints[#wavePoints + 1] = py + 2
    end
    if #wavePoints >= 4 then
        lg.line(wavePoints)
    end
end

function Draw.stateBorder(points)
    if #points < 4 then return end

    lg.setColor(P.inkLight[1], P.inkLight[2], P.inkLight[3], 0.4)
    lg.setLineWidth(2)

    -- Dashed line
    for i = 1, #points - 2, 2 do
        local x1, y1 = points[i], points[i + 1]
        local x2, y2 = points[i + 2], points[i + 3]
        local dx, dy = x2 - x1, y2 - y1
        local len = math.sqrt(dx * dx + dy * dy)
        local dashLen = 10
        local gap = 6
        local traveled = 0
        while traveled < len do
            local t1 = traveled / len
            local t2 = math.min((traveled + dashLen) / len, 1)
            lg.line(
                x1 + dx * t1, y1 + dy * t1,
                x1 + dx * t2, y1 + dy * t2
            )
            traveled = traveled + dashLen + gap
        end
    end
end

function Draw.combatRoad(x, y, w, time)
    time = time or 0
    -- Road surface
    lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.8)
    lg.rectangle("fill", x, y, w, 40)
    -- Road lines
    lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], 0.5)
    lg.setLineWidth(2)
    lg.line(x, y, x + w, y)
    lg.line(x, y + 40, x + w, y + 40)
    -- Center dashes
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.4)
    lg.setLineWidth(2)
    local dashLen = 20
    local gap = 12
    local px = x
    while px < x + w do
        lg.line(px, y + 20, math.min(px + dashLen, x + w), y + 20)
        px = px + dashLen + gap
    end
end

function Draw.cannonball(x, y, radius)
    radius = radius or 3
    lg.setColor(P.ink)
    lg.circle("fill", x, y, radius)
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.6)
    lg.circle("fill", x - radius * 0.3, y - radius * 0.3, radius * 0.4)
end

function Draw.combatWater(x, y, w, time)
    time = time or 0
    lg.setColor(P.teal[1], P.teal[2], P.teal[3], 0.6)
    lg.rectangle("fill", x, y, w, 40)
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.3)
    lg.setLineWidth(1)
    for row = 0, 3 do
        local points = {}
        local baseY = y + 5 + row * 10
        for px = 0, w, 8 do
            points[#points + 1] = x + px
            points[#points + 1] = baseY + math.sin(px * 0.05 + time * 2 + row) * 2
        end
        if #points >= 4 then
            lg.line(points)
        end
    end
end

-- =============================================================================
-- HUD Elements
-- =============================================================================

function Draw.coinIcon(x, y, size)
    size = size or 10
    lg.setColor(P.gold)
    lg.circle("fill", x, y, size)
    lg.setColor(P.amber)
    lg.circle("line", x, y, size)
    lg.setColor(P.ink)
    local font = lg.getFont()
    lg.print("$", x - font:getWidth("$") / 2, y - font:getHeight() / 2)
end

function Draw.cargoMeter(x, y, w, h, used, max)
    -- Background
    lg.setColor(P.parchmentDark)
    lg.rectangle("fill", x, y, w, h, 3, 3)

    -- Fill
    local ratio = max > 0 and (used / max) or 0
    local fillW = w * math.min(1, ratio)
    if ratio > 1 then
        lg.setColor(P.red)
        fillW = w
    elseif ratio > 0.8 then
        lg.setColor(P.burgundy)
    else
        lg.setColor(P.amber)
    end
    lg.rectangle("fill", x, y, fillW, h, 3, 3)

    -- Border
    local borderColor = ratio > 1 and P.red or P.gold
    lg.setColor(borderColor[1], borderColor[2], borderColor[3], ratio > 1 and 1 or 0.6)
    lg.setLineWidth(1)
    lg.rectangle("line", x, y, w, h, 3, 3)

    -- Text
    lg.setColor(ratio > 1 and P.cream or P.ink)
    local text = used .. "/" .. max
    local font = lg.getFont()
    lg.print(text, x + (w - font:getWidth(text)) / 2, y + (h - font:getHeight()) / 2)
end

function Draw.priceTag(x, y, price, basePrice, font)
    font = font or lg.getFont()
    lg.setFont(font)
    local color
    if basePrice then
        local mid = (basePrice.min + basePrice.max) / 2
        if price < mid * 0.85 then
            color = P.green
        elseif price > mid * 1.15 then
            color = P.red
        else
            color = P.ink
        end
    else
        color = P.ink
    end
    Draw.textShadow("$" .. price, x, y, font, color)
end

function Draw.notification(x, y, w, text, timer, font)
    local alpha = math.min(1, timer)
    lg.setColor(P.parchment[1], P.parchment[2], P.parchment[3], 0.92 * alpha)
    lg.rectangle("fill", x, y, w, 28, 6, 6)
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5 * alpha)
    lg.setLineWidth(1)
    lg.rectangle("line", x, y, w, 28, 6, 6)
    lg.setColor(P.ink[1], P.ink[2], P.ink[3], alpha)
    lg.setFont(font)
    lg.print(text, x + 10, y + 6)
end

-- =============================================================================
-- HP Bar
-- =============================================================================

function Draw.hpBar(x, y, w, h, current, max)
    lg.setColor(0.2, 0.15, 0.1)
    lg.rectangle("fill", x, y, w, h, 2, 2)
    local ratio = max > 0 and (current / max) or 0
    if ratio > 0.5 then
        lg.setColor(P.green)
    elseif ratio > 0.25 then
        lg.setColor(P.amber)
    else
        lg.setColor(P.red)
    end
    lg.rectangle("fill", x, y, w * ratio, h, 2, 2)
    lg.setColor(P.ink[1], P.ink[2], P.ink[3], 0.4)
    lg.setLineWidth(1)
    lg.rectangle("line", x, y, w, h, 2, 2)
end

-- =============================================================================
-- Zone Backgrounds (for location close-up views)
-- =============================================================================

function Draw.zoneTown(x, y, w, h, time)
    -- Parchment base
    lg.setColor(P.parchment)
    lg.rectangle("fill", x, y, w, h)

    -- Sky gradient at top
    lg.setColor(P.skyWash)
    lg.rectangle("fill", x, y, w, h * 0.3)

    -- Background buildings (skyline)
    local rng = love.math.newRandomGenerator(101)
    for i = 1, 12 do
        local bx = x + (i - 1) * (w / 12) + rng:random() * 20
        local bw = 60 + rng:random() * 40
        local bh = 80 + rng:random() * 60
        local by = y + h * 0.35 - bh

        -- Building body
        lg.setColor(P.cream[1] - 0.05 * (i % 3), P.cream[2] - 0.03 * (i % 2), P.cream[3])
        lg.rectangle("fill", bx, by, bw, bh)

        -- Roof (triangle)
        lg.setColor(P.burgundy[1], P.burgundy[2], P.burgundy[3], 0.7)
        lg.polygon("fill", bx, by, bx + bw / 2, by - 20, bx + bw, by)

        -- Windows
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.5)
        for wy = by + 10, by + bh - 15, 18 do
            for wx = bx + 8, bx + bw - 12, 16 do
                lg.rectangle("fill", wx, wy, 8, 8)
            end
        end

        -- Door
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", bx + bw / 2 - 6, by + bh - 18, 12, 18)
    end

    -- Dirt road along bottom
    lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], 0.6)
    lg.rectangle("fill", x, y + h * 0.78, w, h * 0.22)

    -- Road dashes
    lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.4)
    lg.setLineWidth(2)
    local dashY = y + h * 0.88
    local px = x
    while px < x + w do
        lg.line(px, dashY, math.min(px + 20, x + w), dashY)
        px = px + 32
    end
end

function Draw.zoneTrail(x, y, w, h, time)
    -- Forest green gradient
    lg.setColor(P.forestDark[1], P.forestDark[2], P.forestDark[3], 0.7)
    lg.rectangle("fill", x, y, w, h * 0.4)

    -- Clearing ground
    lg.setColor(P.grassLight)
    lg.rectangle("fill", x, y + h * 0.35, w, h * 0.65)

    -- Trees filling upper portion
    Draw.trees(x, y, w, h * 0.45, 200)
    -- More trees on sides
    Draw.trees(x, y + h * 0.2, w * 0.2, h * 0.5, 201)
    Draw.trees(x + w * 0.8, y + h * 0.2, w * 0.2, h * 0.5, 202)

    -- Trail path at bottom
    lg.setColor(P.earthBrown[1], P.earthBrown[2], P.earthBrown[3], 0.5)
    lg.rectangle("fill", x, y + h * 0.82, w, h * 0.18)

    -- Path texture
    lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.3)
    local rng = love.math.newRandomGenerator(303)
    for _ = 1, 20 do
        local rx = x + rng:random() * w
        local ry = y + h * 0.83 + rng:random() * (h * 0.14)
        lg.circle("fill", rx, ry, 2 + rng:random() * 3)
    end
end

function Draw.zoneCoast(x, y, w, h, time)
    -- Sky wash at top
    lg.setColor(P.skyWash)
    lg.rectangle("fill", x, y, w, h * 0.35)

    -- Sandy beach strip
    lg.setColor(P.sand)
    lg.rectangle("fill", x, y + h * 0.35, w, h * 0.3)

    -- Animated water at bottom third
    Draw.water(x, y + h * 0.65, w, h * 0.35, time)

    -- Dock/pier
    local pierX = x + w * 0.4
    local pierY = y + h * 0.5
    local pierW = w * 0.2
    local pierH = h * 0.25

    -- Pier posts
    lg.setColor(P.earthBrown)
    lg.rectangle("fill", pierX, pierY, 4, pierH)
    lg.rectangle("fill", pierX + pierW, pierY, 4, pierH)
    lg.rectangle("fill", pierX + pierW / 2, pierY, 4, pierH)

    -- Pier planks
    lg.setColor(P.parchmentDark)
    lg.rectangle("fill", pierX - 4, pierY, pierW + 12, 6)
    lg.rectangle("fill", pierX - 4, pierY + pierH * 0.5, pierW + 12, 6)

    -- Shore foam
    lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.5)
    lg.setLineWidth(2)
    local pts = {}
    for px = 0, w, 8 do
        pts[#pts + 1] = x + px
        pts[#pts + 1] = y + h * 0.65 + math.sin(px * 0.03 + time * 2) * 3
    end
    if #pts >= 4 then lg.line(pts) end
end

function Draw.zoneCity(x, y, w, h, time)
    -- Dark sky
    lg.setColor(P.skyWash[1] - 0.1, P.skyWash[2] - 0.1, P.skyWash[3] - 0.1)
    lg.rectangle("fill", x, y, w, h)

    -- Tall buildings in background
    local rng = love.math.newRandomGenerator(555)
    for i = 1, 16 do
        local bx = x + (i - 1) * (w / 16) + rng:random() * 10
        local bw = 50 + rng:random() * 50
        local bh = 140 + rng:random() * 120
        local by = y + h * 0.45 - bh

        -- Building body
        local shade = 0.3 + (i % 3) * 0.08
        lg.setColor(shade, shade - 0.02, shade + 0.02)
        lg.rectangle("fill", bx, by, bw, bh)

        -- Roof edge
        lg.setColor(P.parchmentDark[1], P.parchmentDark[2], P.parchmentDark[3], 0.5)
        lg.rectangle("fill", bx - 2, by, bw + 4, 4)

        -- Lit windows
        for wy = by + 10, by + bh - 10, 14 do
            for wx = bx + 6, bx + bw - 10, 12 do
                local lit = rng:random() > 0.3
                if lit then
                    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.4 + rng:random() * 0.3)
                else
                    lg.setColor(0.15, 0.15, 0.18, 0.5)
                end
                lg.rectangle("fill", wx, wy, 6, 8)
            end
        end
    end

    -- Street
    lg.setColor(P.parchmentDark[1] - 0.2, P.parchmentDark[2] - 0.2, P.parchmentDark[3] - 0.2)
    lg.rectangle("fill", x, y + h * 0.75, w, h * 0.25)

    -- Street lamps
    lg.setColor(P.ink)
    for i = 1, 6 do
        local lx = x + i * (w / 7)
        lg.rectangle("fill", lx, y + h * 0.65, 3, h * 0.12)
        lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.6)
        lg.circle("fill", lx + 1, y + h * 0.65, 5)
        lg.setColor(P.ink)
    end

    -- Water visible in distance
    lg.setColor(P.teal[1], P.teal[2], P.teal[3], 0.3)
    lg.rectangle("fill", x, y + h * 0.38, w, h * 0.08)
end

-- Zone background dispatcher
function Draw.zoneBackground(zone, x, y, w, h, time)
    if zone == "town" then
        Draw.zoneTown(x, y, w, h, time)
    elseif zone == "trail" then
        Draw.zoneTrail(x, y, w, h, time)
    elseif zone == "coast" then
        Draw.zoneCoast(x, y, w, h, time)
    elseif zone == "city" then
        Draw.zoneCity(x, y, w, h, time)
    else
        Draw.zoneTown(x, y, w, h, time)
    end
end

-- =============================================================================
-- Facility Icons (for location close-up views)
-- =============================================================================

function Draw.facilityIcon(service, x, y, w, h)
    local cx = x + w / 2
    local cy = y + h * 0.4

    if service == "shop" then
        -- Canvas awning on two poles + counter with goods
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", cx - 25, cy - 10, 4, 50)
        lg.rectangle("fill", cx + 21, cy - 10, 4, 50)
        -- Awning (trapezoid)
        lg.setColor(P.burgundy)
        lg.polygon("fill", cx - 30, cy - 10, cx + 30, cy - 10, cx + 25, cy + 5, cx - 25, cy + 5)
        -- Stripes
        lg.setColor(P.cream[1], P.cream[2], P.cream[3], 0.4)
        for sx = cx - 25, cx + 20, 10 do
            lg.rectangle("fill", sx, cy - 8, 5, 13)
        end
        -- Counter
        lg.setColor(P.parchmentDark)
        lg.rectangle("fill", cx - 22, cy + 20, 44, 8)
        -- Goods on counter
        lg.setColor(P.gold)
        lg.rectangle("fill", cx - 15, cy + 14, 8, 6)
        lg.setColor(P.green)
        lg.rectangle("fill", cx - 3, cy + 14, 8, 6)
        lg.setColor(P.amber)
        lg.rectangle("fill", cx + 9, cy + 14, 8, 6)

    elseif service == "shipyard" then
        -- Dock planks + boat hull on stilts + crane
        lg.setColor(P.parchmentDark)
        lg.rectangle("fill", cx - 30, cy + 20, 60, 6)
        -- Stilts
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", cx - 25, cy + 10, 3, 20)
        lg.rectangle("fill", cx + 22, cy + 10, 3, 20)
        -- Boat hull
        lg.setColor(P.earthBrown)
        lg.polygon("fill", cx - 18, cy + 8, cx + 18, cy + 8, cx + 22, cy + 18, cx - 22, cy + 18)
        -- Crane arm
        lg.setColor(P.ink)
        lg.setLineWidth(2)
        lg.line(cx + 20, cy + 10, cx + 20, cy - 20)
        lg.line(cx + 20, cy - 20, cx + 5, cy - 20)
        lg.setLineWidth(1)
        lg.line(cx + 5, cy - 20, cx + 5, cy)

    elseif service == "fishing" then
        -- Short pier + fishing rod + wave
        lg.setColor(P.parchmentDark)
        lg.rectangle("fill", cx - 20, cy + 15, 40, 6)
        -- Pier posts
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", cx - 18, cy + 15, 3, 15)
        lg.rectangle("fill", cx + 15, cy + 15, 3, 15)
        -- Fishing rod (angled)
        lg.setColor(P.ink)
        lg.setLineWidth(2)
        lg.line(cx + 10, cy + 14, cx + 25, cy - 15)
        -- Line
        lg.setColor(P.inkLight[1], P.inkLight[2], P.inkLight[3], 0.5)
        lg.setLineWidth(1)
        lg.line(cx + 25, cy - 15, cx + 30, cy + 25)
        -- Wave below
        lg.setColor(P.teal[1], P.teal[2], P.teal[3], 0.5)
        lg.rectangle("fill", cx - 25, cy + 28, 50, 8)
        lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.4)
        lg.setLineWidth(1)
        local pts = {}
        for px = cx - 25, cx + 25, 4 do
            pts[#pts + 1] = px
            pts[#pts + 1] = cy + 30 + math.sin(px * 0.1) * 2
        end
        if #pts >= 4 then lg.line(pts) end

    elseif service == "bank" then
        -- Building facade + columns + coin
        lg.setColor(P.cream)
        lg.rectangle("fill", cx - 25, cy - 10, 50, 45)
        -- Pediment (triangle)
        lg.setColor(P.parchmentDark)
        lg.polygon("fill", cx - 28, cy - 10, cx, cy - 30, cx + 28, cy - 10)
        -- Columns
        lg.setColor(P.cream[1] - 0.05, P.cream[2] - 0.05, P.cream[3] - 0.05)
        lg.rectangle("fill", cx - 18, cy - 8, 5, 40)
        lg.rectangle("fill", cx - 3, cy - 8, 5, 40)
        lg.rectangle("fill", cx + 12, cy - 8, 5, 40)
        -- Steps
        lg.setColor(P.parchmentDark)
        lg.rectangle("fill", cx - 28, cy + 32, 56, 4)
        -- "$" coin
        lg.setColor(P.gold)
        lg.circle("fill", cx, cy + 10, 10)
        lg.setColor(P.ink)
        local font = lg.getFont()
        lg.print("$", cx - font:getWidth("$") / 2, cy + 10 - font:getHeight() / 2)

    elseif service == "warehouse" then
        -- Wide low rectangle + double doors + crates
        lg.setColor(P.parchmentDark)
        lg.rectangle("fill", cx - 30, cy, 60, 35)
        -- Roof line
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", cx - 32, cy - 3, 64, 5)
        -- Double doors
        lg.setColor(P.earthBrown[1] - 0.1, P.earthBrown[2] - 0.1, P.earthBrown[3] - 0.1)
        lg.rectangle("fill", cx - 8, cy + 10, 7, 22)
        lg.rectangle("fill", cx + 1, cy + 10, 7, 22)
        -- Crates
        lg.setColor(P.amber)
        lg.rectangle("fill", cx - 28, cy + 18, 12, 12)
        lg.rectangle("fill", cx + 16, cy + 18, 12, 12)
        lg.setColor(P.amber[1] + 0.1, P.amber[2] + 0.1, P.amber[3] + 0.1)
        lg.rectangle("fill", cx - 22, cy + 10, 10, 10)

    elseif service == "moneylender" then
        -- Desk + gold bags
        lg.setColor(P.parchmentDark)
        lg.rectangle("fill", cx - 25, cy + 10, 50, 16)
        -- Desk legs
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", cx - 23, cy + 24, 3, 12)
        lg.rectangle("fill", cx + 20, cy + 24, 3, 12)
        -- Money bags
        lg.setColor(P.gold)
        lg.circle("fill", cx - 10, cy + 6, 8)
        lg.circle("fill", cx + 5, cy + 6, 8)
        lg.circle("fill", cx - 2, cy, 6)
        -- "$" on bags
        lg.setColor(P.ink)
        lg.print("$", cx - 13, cy - 1)

    elseif service == "general_store" then
        -- Shop front + striped awning + door + windows
        lg.setColor(P.cream)
        lg.rectangle("fill", cx - 25, cy - 5, 50, 40)
        -- Awning
        lg.setColor(P.forestGreen)
        lg.polygon("fill", cx - 28, cy - 5, cx + 28, cy - 5, cx + 25, cy + 8, cx - 25, cy + 8)
        -- Awning stripes
        lg.setColor(P.cream[1], P.cream[2], P.cream[3], 0.3)
        for sx = cx - 24, cx + 20, 8 do
            lg.rectangle("fill", sx, cy - 3, 4, 11)
        end
        -- Door
        lg.setColor(P.earthBrown)
        lg.rectangle("fill", cx - 5, cy + 14, 10, 20)
        -- Windows
        lg.setColor(P.teal[1], P.teal[2], P.teal[3], 0.4)
        lg.rectangle("fill", cx - 22, cy + 14, 12, 10)
        lg.rectangle("fill", cx + 10, cy + 14, 12, 10)
    end
end

-- Hover glow effect for facility icons
function Draw.facilityGlow(x, y, w, h, time)
    -- Drop shadow
    lg.setColor(0, 0, 0, 0.2)
    lg.rectangle("fill", x + 3, y + 3, w, h, 8, 8)
    -- Golden glow (pulsing)
    local alpha = 0.15 + math.sin(time * 3) * 0.05
    lg.setColor(P.goldBright[1], P.goldBright[2], P.goldBright[3], alpha)
    lg.rectangle("fill", x, y, w, h, 8, 8)
    -- Gold border
    lg.setColor(P.gold)
    lg.setLineWidth(2)
    lg.rectangle("line", x, y, w, h, 8, 8)
end

-- =============================================================================
-- Fishing Scene
-- =============================================================================

function Draw.fishingScene(x, y, w, h, time)
    time = time or 0
    local waterLine = y + h * 0.45

    -- Sky gradient (light blue at top, warmer near horizon)
    lg.setColor(0.55, 0.72, 0.88)
    lg.rectangle("fill", x, y, w, waterLine - y)
    -- Horizon warmth
    lg.setColor(0.70, 0.78, 0.85, 0.6)
    lg.rectangle("fill", x, waterLine - 30, w, 30)

    -- Water
    lg.setColor(P.teal)
    lg.rectangle("fill", x, waterLine, w, y + h - waterLine)

    -- Animated wave lines
    lg.setLineWidth(1)
    for row = 0, 8 do
        local baseY = waterLine + 10 + row * ((y + h - waterLine) / 9)
        local points = {}
        lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], 0.3 - row * 0.02)
        for px = 0, w, 6 do
            points[#points + 1] = x + px
            points[#points + 1] = baseY + math.sin((x + px) * 0.04 + time * 1.5 + row * 1.1) * 3
        end
        if #points >= 4 then
            lg.line(points)
        end
    end

    -- Wooden dock on left
    local dockX = x + 20
    local dockW = 80
    local dockY = waterLine - 10

    -- Dock posts
    lg.setColor(P.earthBrown[1] - 0.08, P.earthBrown[2] - 0.08, P.earthBrown[3] - 0.08)
    lg.rectangle("fill", dockX + 10, dockY, 6, 40)
    lg.rectangle("fill", dockX + dockW - 16, dockY, 6, 40)

    -- Dock planks
    lg.setColor(P.parchmentDark)
    lg.rectangle("fill", dockX, dockY - 4, dockW, 8)
    lg.setColor(P.earthBrown)
    lg.rectangle("fill", dockX, dockY + 4, dockW, 4)

    -- Bollard tops
    lg.setColor(P.gold[1], P.gold[2], P.gold[3], 0.6)
    lg.circle("fill", dockX + 13, dockY - 6, 4)
    lg.circle("fill", dockX + dockW - 13, dockY - 6, 4)

    return waterLine
end

function Draw.fishingCastLine(rodX, rodY, landX, landY, time)
    time = time or 0
    -- Parabolic arc from rod tip to landing point
    local segments = 20
    local points = {}
    for i = 0, segments do
        local t = i / segments
        local px = rodX + (landX - rodX) * t
        -- Parabolic height: peaks at midpoint
        local arcHeight = -80 * (t * (1 - t)) * 4
        -- Slight sway with time
        arcHeight = arcHeight + math.sin(time * 2 + t * 3) * 2
        local py = rodY + (landY - rodY) * t + arcHeight
        points[#points + 1] = px
        points[#points + 1] = py
    end

    -- Line
    lg.setColor(P.inkLight[1], P.inkLight[2], P.inkLight[3], 0.7)
    lg.setLineWidth(1.5)
    if #points >= 4 then
        lg.line(points)
    end

    -- Rod (short diagonal from dock)
    lg.setColor(P.earthBrown)
    lg.setLineWidth(3)
    lg.line(rodX - 30, rodY + 15, rodX, rodY)
end

function Draw.fishingRipples(cx, cy, radius, time, alpha)
    time = time or 0
    alpha = alpha or 0.5
    -- 3 concentric expanding rings
    for i = 0, 2 do
        local phase = (time * 1.2 + i * 0.8) % 3.0
        local r = radius * (0.3 + phase * 0.5)
        local a = alpha * math.max(0, 1 - phase / 2.5)
        if a > 0 then
            lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], a)
            lg.setLineWidth(1.5)
            lg.ellipse("line", cx, cy, r, r * 0.4)
        end
    end
end

function Draw.fishingSplash(cx, cy, time)
    time = time or 0
    if time > 1.0 then return end
    local alpha = math.max(0, 1 - time)
    -- Droplet particles
    for i = 1, 8 do
        local angle = (i / 8) * math.pi * 2
        local dist = 10 + time * 40
        local px = cx + math.cos(angle) * dist
        local py = cy + math.sin(angle) * dist * 0.5 - time * 20
        local r = 3 * (1 - time)
        if r > 0 then
            lg.setColor(P.tealLight[1], P.tealLight[2], P.tealLight[3], alpha * 0.7)
            lg.circle("fill", px, py, r)
        end
    end
    -- Central splash
    lg.setColor(1, 1, 1, alpha * 0.5)
    lg.circle("fill", cx, cy, 6 * (1 - time * 0.5))
end

function Draw.fishSprite(x, y, fishId, size, mirrored)
    size = size or 32
    local sprite = Assets.get("fish", fishId)
    if sprite then
        local sw, sh = sprite:getWidth(), sprite:getHeight()
        local scale = size / math.max(sw, sh)
        local sx = mirrored and -scale or scale
        lg.setColor(1, 1, 1)
        lg.draw(sprite, x, y, 0, sx, scale, sw / 2, sh / 2)
    else
        -- Procedural fallback: oval + tail
        local hw = size * 0.5
        local hh = size * 0.25
        local dir = mirrored and -1 or 1

        -- Body
        lg.setColor(P.gold)
        lg.ellipse("fill", x, y, hw, hh)

        -- Tail
        lg.setColor(P.amber)
        lg.polygon("fill",
            x - hw * 0.7 * dir, y,
            x - hw * 1.3 * dir, y - hh * 0.8,
            x - hw * 1.3 * dir, y + hh * 0.8
        )

        -- Eye
        lg.setColor(P.ink)
        lg.circle("fill", x + hw * 0.4 * dir, y - hh * 0.2, 2)
    end
end

return Draw
