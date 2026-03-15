-- Quick smoke test: boot the game, verify it initializes without crashing
-- Run with: love test_boot/

local parentDir = love.filesystem.getSource():match("(.+)[/\\][^/\\]+$") or "."
package.path = parentDir .. "/?.lua;" .. parentDir .. "/?/init.lua;" .. package.path

function love.load()
    -- Load assets (may fail gracefully for missing PNGs)
    local Assets = require("src.assets")
    Assets.load()
    print("Assets loaded OK")

    -- Create the app (this initializes everything)
    local ok, err = pcall(function()
        local App = require("src.app")
        local app = App.new()

        -- Verify initial state (default character is Snivel: 0 boats, 1 mustang)
        assert(app.player, "player exists")
        assert(app.player.fleet, "fleet exists")
        assert(app.player.garage, "garage exists")
        assert(app.player.characterId == "snivel", "default character is snivel")
        assert(#app.player.fleet == 0, "snivel starts with 0 boats")
        assert(#app.player.garage == 1, "starts with 1 car")
        assert(app.player.garage[1].shipId == "mustang_98", "car is mustang")

        -- Verify cargo capacity (mustang: 8 base - 1 cannon * 5 = 3)
        local cargoMax = app:getCargoMax()
        assert(cargoMax == 3, "cargo = 3 (mustang with 1 cannon), got " .. cargoMax)

        print("App initialized OK")
        print("  Character: " .. app.player.characterId)
        print("  Fleet: " .. #app.player.fleet .. " boat(s)")
        print("  Garage: " .. #app.player.garage .. " car(s)")
        print("  Cargo capacity: " .. cargoMax)
        print("  Cash: $" .. app.player.cash)
        print("  Day: " .. app.world.day)
        print("  Landmarks: " .. #require("src.data").landmarks)
    end)

    if ok then
        print("\nSMOKE TEST PASSED")
    else
        print("\nSMOKE TEST FAILED: " .. tostring(err))
    end

    love.event.quit(ok and 0 or 1)
end
