local App = require("src.app")
local Assets = require("src.assets")
local Scaler = require("src.scaler")

local app

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    love.window.setMode(1280, 720, { resizable = true, vsync = 1, minwidth = 640, minheight = 360 })
    Scaler.init()
    Assets.load()
    app = App.new()
end

function love.update(dt)
    app:update(dt)
end

function love.draw()
    Scaler.beginDraw()
    app:draw()
    Scaler.endDraw()
end

function love.keypressed(key)
    app:keypressed(key)
end

function love.mousepressed(x, y, button)
    local vx, vy = Scaler.toVirtual(x, y)
    app:mousepressed(vx, vy, button)
end

function love.mousereleased(x, y, button)
    local vx, vy = Scaler.toVirtual(x, y)
    app:mousereleased(vx, vy, button)
end

function love.mousemoved(x, y)
    local vx, vy = Scaler.toVirtual(x, y)
    app:mousemoved(vx, vy)
end

function love.keyreleased(key)
    app:keyreleased(key)
end

function love.textinput(text)
    app:textinput(text)
end

function love.wheelmoved(x, y)
    app:wheelmoved(x, y)
end

function love.resize(w, h)
    Scaler.resize(w, h)
end
