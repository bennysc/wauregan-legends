-- Virtual resolution scaler using coordinate transforms.
-- All game code works in 1280x720 logical coordinates.
-- Rendering happens at native resolution for crisp text and lines.

local Scaler = {}

Scaler.VIRTUAL_W = 1280
Scaler.VIRTUAL_H = 720

Scaler.scale = 1
Scaler.offsetX = 0
Scaler.offsetY = 0
Scaler.windowW = 1280
Scaler.windowH = 720

function Scaler.init()
    Scaler.resize(love.graphics.getDimensions())
end

function Scaler.resize(windowW, windowH)
    Scaler.windowW = windowW
    Scaler.windowH = windowH
    local scaleX = windowW / Scaler.VIRTUAL_W
    local scaleY = windowH / Scaler.VIRTUAL_H
    Scaler.scale = math.min(scaleX, scaleY)
    Scaler.offsetX = math.floor((windowW - Scaler.VIRTUAL_W * Scaler.scale) / 2)
    Scaler.offsetY = math.floor((windowH - Scaler.VIRTUAL_H * Scaler.scale) / 2)
end

function Scaler.beginDraw()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.push()
    love.graphics.translate(Scaler.offsetX, Scaler.offsetY)
    love.graphics.scale(Scaler.scale, Scaler.scale)
end

function Scaler.endDraw()
    love.graphics.pop()
    -- Draw black letterbox bars over any overflow
    love.graphics.setColor(0, 0, 0, 1)
    if Scaler.offsetX > 0 then
        love.graphics.rectangle("fill", 0, 0, Scaler.offsetX, Scaler.windowH)
        love.graphics.rectangle("fill", Scaler.windowW - Scaler.offsetX, 0, Scaler.offsetX, Scaler.windowH)
    end
    if Scaler.offsetY > 0 then
        love.graphics.rectangle("fill", 0, 0, Scaler.windowW, Scaler.offsetY)
        love.graphics.rectangle("fill", 0, Scaler.windowH - Scaler.offsetY, Scaler.windowW, Scaler.offsetY)
    end
end

-- Set scissor in virtual coordinates (accounts for transform)
function Scaler.setScissor(x, y, w, h)
    if x then
        local sx = x * Scaler.scale + Scaler.offsetX
        local sy = y * Scaler.scale + Scaler.offsetY
        local sw = w * Scaler.scale
        local sh = h * Scaler.scale
        love.graphics.setScissor(sx, sy, sw, sh)
    else
        love.graphics.setScissor()
    end
end

-- Convert screen (window) coordinates to virtual coordinates
function Scaler.toVirtual(screenX, screenY)
    local vx = (screenX - Scaler.offsetX) / Scaler.scale
    local vy = (screenY - Scaler.offsetY) / Scaler.scale
    return vx, vy
end

-- Convert virtual coordinates to screen (window) coordinates
function Scaler.toScreen(virtualX, virtualY)
    local sx = virtualX * Scaler.scale + Scaler.offsetX
    local sy = virtualY * Scaler.scale + Scaler.offsetY
    return sx, sy
end

return Scaler
