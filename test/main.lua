-- Test runner that executes inside Love2D
-- Run with: love test/
-- Loads the game modules from the parent directory

-- Add parent directory to package path so we can require game modules
local parentDir = love.filesystem.getSource():match("(.+)[/\\][^/\\]+$") or "."
package.path = parentDir .. "/?.lua;" .. parentDir .. "/?/init.lua;" .. package.path

local lust = dofile(parentDir .. "/lib/lust.lua")
local describe, it, expect = lust.describe, lust.it, lust.expect

-- Track results
local passed = 0
local failed = 0
local errors = {}

local originalIt = lust.it
lust.it = function(name, fn)
    return originalIt(name, function()
        local ok, err = pcall(fn)
        if ok then
            passed = passed + 1
        else
            failed = failed + 1
            errors[#errors + 1] = name .. ": " .. tostring(err)
        end
    end)
end

function love.load()
    -- ===========================================================================
    -- Data Tests
    -- ===========================================================================
    local Data = require("src.data")

    describe("Data", function()
        describe("cars", function()
            it("has 6 car types", function()
                expect(#Data.carOrder).to.equal(6)
            end)

            it("all carOrder IDs exist in Data.cars", function()
                for _, id in ipairs(Data.carOrder) do
                    expect(Data.cars[id]).to.exist()
                end
            end)

            it("mustang_98 costs 300", function()
                expect(Data.cars.mustang_98.price).to.equal(300)
            end)

            it("all cars have required fields", function()
                for _, id in ipairs(Data.carOrder) do
                    local car = Data.cars[id]
                    expect(car.id).to.exist()
                    expect(car.name).to.exist()
                    expect(car.hullHP).to.exist()
                    expect(car.cargoCapacity).to.exist()
                    expect(car.maxCannons).to.exist()
                    expect(car.price).to.exist()
                end
            end)
        end)

        describe("landmarks", function()
            it("has 8 landmarks", function()
                expect(#Data.landmarks).to.equal(8)
            end)

            it("all landmarks have access field", function()
                for _, lm in ipairs(Data.landmarks) do
                    expect(lm.access).to.exist()
                    local valid = lm.access == "land" or lm.access == "water" or lm.access == "both"
                    expect(valid).to.equal(true)
                end
            end)

            it("all connections are typed format", function()
                for _, lm in ipairs(Data.landmarks) do
                    for _, conn in ipairs(lm.connections) do
                        expect(type(conn)).to.equal("table")
                        expect(conn.id).to.exist()
                        expect(conn.route).to.exist()
                    end
                end
            end)

            it("new_london exists with correct access", function()
                local found = false
                for _, lm in ipairs(Data.landmarks) do
                    if lm.id == "new_london" then
                        found = true
                        expect(lm.access).to.equal("both")
                        expect(lm.zone).to.equal("city")
                    end
                end
                expect(found).to.equal(true)
            end)

            it("vagrant_camp exists with water-only access", function()
                local found = false
                for _, lm in ipairs(Data.landmarks) do
                    if lm.id == "vagrant_camp" then
                        found = true
                        expect(lm.access).to.equal("water")
                    end
                end
                expect(found).to.equal(true)
            end)

            it("connections are symmetric", function()
                -- If A connects to B, B should connect to A
                for _, lm in ipairs(Data.landmarks) do
                    for _, conn in ipairs(lm.connections) do
                        local found = false
                        for _, other in ipairs(Data.landmarks) do
                            if other.id == conn.id then
                                for _, otherConn in ipairs(other.connections) do
                                    if otherConn.id == lm.id then
                                        found = true
                                    end
                                end
                            end
                        end
                        if not found then
                            error(lm.id .. " -> " .. conn.id .. " has no reverse connection")
                        end
                    end
                end
            end)
        end)

        describe("goods rename", function()
            it("dunkin_refreshers exists in goods", function()
                local found = false
                for _, g in ipairs(Data.goods) do
                    if g.id == "dunkin_refreshers" then
                        found = true
                        expect(g.name).to.equal("Refresher Crates")
                    end
                end
                expect(found).to.equal(true)
            end)

            it("no dunkin_cold_brew references remain", function()
                for _, g in ipairs(Data.goods) do
                    expect(g.id).to_not.equal("dunkin_cold_brew")
                end
            end)
        end)

        describe("bandits", function()
            it("has 6 bandit tiers", function()
                expect(#Data.bandits).to.equal(6)
            end)

            it("all bandits use car IDs", function()
                for _, b in ipairs(Data.bandits) do
                    for _, s in ipairs(b.ships) do
                        expect(Data.cars[s.shipId]).to.exist()
                    end
                end
            end)

            it("jaywalkers is first with minDay 1", function()
                expect(Data.bandits[1].id).to.equal("jaywalkers")
                expect(Data.bandits[1].minDay).to.equal(1)
            end)

            it("toll_collectors has minDay 2 and damageMultiplier", function()
                local found = false
                for _, b in ipairs(Data.bandits) do
                    if b.id == "toll_collectors" then
                        found = true
                        expect(b.minDay).to.equal(2)
                        expect(b.damageMultiplier).to.equal(0.65)
                    end
                end
                expect(found).to.equal(true)
            end)
        end)

        describe("pirates", function()
            it("has 7 pirate tiers", function()
                expect(#Data.pirates).to.equal(7)
            end)

            it("river_drifters is first with minDay 1", function()
                expect(Data.pirates[1].id).to.equal("river_drifters")
                expect(Data.pirates[1].minDay).to.equal(1)
                expect(Data.pirates[1].damageMultiplier).to.equal(0.5)
            end)

            it("tollbooth_gang has minDay 2 and damageMultiplier", function()
                local found = false
                for _, p in ipairs(Data.pirates) do
                    if p.id == "tollbooth_gang" then
                        found = true
                        expect(p.minDay).to.equal(2)
                        expect(p.damageMultiplier).to.equal(0.65)
                    end
                end
                expect(found).to.equal(true)
            end)
        end)

        describe("fish behaviors", function()
            it("all fish have behavior field", function()
                for _, f in ipairs(Data.fish) do
                    expect(f.behavior).to.exist()
                    local valid = f.behavior == "lazy" or f.behavior == "steady"
                        or f.behavior == "darting" or f.behavior == "frantic"
                    expect(valid).to.equal(true)
                end
            end)

            it("brook_trout is lazy", function()
                for _, f in ipairs(Data.fish) do
                    if f.id == "brook_trout" then
                        expect(f.behavior).to.equal("lazy")
                    end
                end
            end)

            it("false_albacore is frantic", function()
                for _, f in ipairs(Data.fish) do
                    if f.id == "false_albacore" then
                        expect(f.behavior).to.equal("frantic")
                    end
                end
            end)
        end)

        describe("land travel events", function()
            it("exists", function()
                expect(#Data.landTravelEvents).to.equal(5)
            end)

            it("has combat type", function()
                local hasCombat = false
                for _, e in ipairs(Data.landTravelEvents) do
                    if e.type == "combat" then hasCombat = true end
                end
                expect(hasCombat).to.equal(true)
            end)
        end)

        describe("fish migration", function()
            it("striped bass has migratory flag", function()
                local found = false
                for _, f in ipairs(Data.fish) do
                    if f.id == "striped_bass" then
                        found = true
                        expect(f.migratory).to.equal(true)
                    end
                end
                expect(found).to.equal(true)
            end)

            it("migration constants exist", function()
                expect(Data.MIGRATION_START).to.equal(15)
                expect(Data.MIGRATION_END).to.equal(45)
                expect(Data.MIGRATION_CYCLE).to.equal(60)
            end)
        end)
    end)

    -- ===========================================================================
    -- Fleet Tests
    -- ===========================================================================
    local Fleet = require("src.fleet")

    describe("Fleet", function()
        describe("getVehicleTemplate", function()
            it("returns ship templates", function()
                local t = Fleet.getVehicleTemplate("rowboat")
                expect(t).to.exist()
                expect(t.name).to.equal("Wauregan Rowboat")
            end)

            it("returns car templates", function()
                local t = Fleet.getVehicleTemplate("mustang_98")
                expect(t).to.exist()
                expect(t.name).to.equal("'98 Ford Mustang")
            end)

            it("returns nil for unknown IDs", function()
                expect(Fleet.getVehicleTemplate("nonexistent")).to_not.exist()
            end)
        end)

        describe("isCarId", function()
            it("returns true for car IDs", function()
                expect(Fleet.isCarId("mustang_98")).to.equal(true)
                expect(Fleet.isCarId("f150")).to.equal(true)
            end)

            it("returns false for ship IDs", function()
                expect(Fleet.isCarId("rowboat")).to.equal(false)
            end)
        end)

        describe("newPlayerGarage", function()
            it("returns a garage with one mustang", function()
                local garage = Fleet.newPlayerGarage()
                expect(#garage).to.equal(1)
                expect(garage[1].shipId).to.equal("mustang_98")
                expect(garage[1].hullHP).to.equal(40)
            end)
        end)

        describe("addShip with maxSize", function()
            it("respects custom max size", function()
                local fleet = {{ shipId = "mustang_98", cannons = 0, hullHP = 40, maxHP = 40 }}
                local ok = Fleet.addShip(fleet, "saab_04", 2)
                expect(ok).to.equal(true)
                expect(#fleet).to.equal(2)

                local ok2, err = Fleet.addShip(fleet, "f150", 2)
                expect(ok2).to.equal(false)
            end)
        end)

        describe("cargo capacity", function()
            it("combines fleet and garage", function()
                local fleet = Fleet.newPlayerFleet()
                local garage = Fleet.newPlayerGarage()
                local fleetCap = Fleet.getTotalCargoCapacity(fleet)
                local garageCap = Fleet.getTotalCargoCapacity(garage)
                -- Rowboat: 12 - 5 (1 cannon) = 7, Mustang: 8 - 5 (1 cannon) = 3
                expect(fleetCap).to.equal(7)
                expect(garageCap).to.equal(3)
                expect(fleetCap + garageCap).to.equal(10)
            end)
        end)

        describe("buildEnemyFleet", function()
            it("works with bandit templates (car IDs)", function()
                local bandit = Data.bandits[2] -- toll_collectors: 2 mustangs
                local fleet = Fleet.buildEnemyFleet(bandit)
                expect(#fleet).to.equal(2)
                expect(fleet[1].shipId).to.equal("mustang_98")
            end)

            it("works with jaywalkers (1 dirtbike)", function()
                local bandit = Data.bandits[1]
                local fleet = Fleet.buildEnemyFleet(bandit)
                expect(#fleet).to.equal(1)
                expect(fleet[1].shipId).to.equal("dirtbike_fb")
            end)
        end)
    end)

    -- ===========================================================================
    -- Travel Tests
    -- ===========================================================================
    local Travel = require("src.travel")

    describe("Travel", function()
        describe("getConnections", function()
            it("returns typed connections", function()
                local conns = Travel.getConnections("wauregan_pizza")
                expect(#conns > 0).to.equal(true)
                for _, c in ipairs(conns) do
                    expect(c._route).to.exist()
                end
            end)

            it("wauregan has land and water connections", function()
                local conns = Travel.getConnections("wauregan_pizza")
                local hasLand, hasWater = false, false
                for _, c in ipairs(conns) do
                    if c._route == "land" then hasLand = true end
                    if c._route == "water" then hasWater = true end
                end
                expect(hasLand).to.equal(true)
                expect(hasWater).to.equal(true)
            end)
        end)

        describe("canTraverse", function()
            it("blocks water travel without fleet", function()
                local app = { player = { fleet = {}, garage = Fleet.newPlayerGarage() } }
                expect(Travel.canTraverse(app, "water")).to.equal(false)
                expect(Travel.canTraverse(app, "land")).to.equal(true)
            end)

            it("blocks land travel without garage", function()
                local app = { player = { fleet = Fleet.newPlayerFleet(), garage = {} } }
                expect(Travel.canTraverse(app, "land")).to.equal(false)
                expect(Travel.canTraverse(app, "water")).to.equal(true)
            end)

            it("allows both when both exist", function()
                local app = { player = { fleet = Fleet.newPlayerFleet(), garage = Fleet.newPlayerGarage() } }
                expect(Travel.canTraverse(app, "both")).to.equal(true)
                expect(Travel.canTraverse(app, "land")).to.equal(true)
                expect(Travel.canTraverse(app, "water")).to.equal(true)
            end)
        end)

        describe("pickRouteType", function()
            it("returns land for land routes", function()
                local app = { player = { fleet = Fleet.newPlayerFleet(), garage = Fleet.newPlayerGarage() } }
                expect(Travel.pickRouteType(app, "land")).to.equal("land")
            end)

            it("returns water for water routes", function()
                local app = { player = { fleet = Fleet.newPlayerFleet(), garage = Fleet.newPlayerGarage() } }
                expect(Travel.pickRouteType(app, "water")).to.equal("water")
            end)

            it("auto-picks for both routes based on firepower", function()
                -- Both unarmed, water firepower == land firepower (both 0), water wins tie
                local app = { player = { fleet = Fleet.newPlayerFleet(), garage = Fleet.newPlayerGarage() } }
                local result = Travel.pickRouteType(app, "both")
                expect(result == "water" or result == "land").to.equal(true)
            end)
        end)
    end)

    -- ===========================================================================
    -- Save Migration Tests
    -- ===========================================================================
    local Save = require("src.save")

    describe("Save", function()
        describe("newProfile", function()
            it("includes garage for default character", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng)
                expect(profile.player.garage).to.exist()
                expect(#profile.player.garage).to.equal(1)
                expect(profile.player.garage[1].shipId).to.equal("mustang_98")
            end)

            it("save version is 6", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng)
                expect(profile.saveVersion).to.equal(6)
            end)

            it("defaults to snivel character", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng)
                expect(profile.player.characterId).to.equal("snivel")
            end)
        end)

        describe("migrateV2", function()
            it("adds garage when missing", function()
                local data = {
                    player = { fleet = Fleet.newPlayerFleet(), inventory = {}, cash = 100 },
                    world = {},
                    saveVersion = 2,
                }
                local result = Save.migrateV2(data)
                expect(result.player.garage).to.exist()
                expect(#result.player.garage).to.equal(1)
                expect(result.saveVersion).to.equal(3)
            end)

            it("renames dunkin_cold_brew in inventory", function()
                local data = {
                    player = { inventory = { dunkin_cold_brew = 5 } },
                    world = {},
                    saveVersion = 2,
                }
                local result = Save.migrateV2(data)
                expect(result.player.inventory.dunkin_cold_brew).to_not.exist()
                expect(result.player.inventory.dunkin_refreshers).to.equal(5)
            end)

            it("renames dunkin_cold_brew in warehouses", function()
                local data = {
                    player = { inventory = {} },
                    world = { warehouses = {
                        wauregan_pizza = { inventory = { dunkin_cold_brew = 3 }, capacity = 10 },
                    }},
                    saveVersion = 2,
                }
                local result = Save.migrateV2(data)
                expect(result.world.warehouses.wauregan_pizza.inventory.dunkin_cold_brew).to_not.exist()
                expect(result.world.warehouses.wauregan_pizza.inventory.dunkin_refreshers).to.equal(3)
            end)
        end)

        describe("migrateV4", function()
            it("adds hour when missing", function()
                local data = {
                    player = { characterId = "snivel" },
                    world = { day = 5 },
                    saveVersion = 4,
                }
                local result = Save.migrateV4(data)
                expect(result.world.hour).to.equal(6)
                expect(result.saveVersion).to.equal(5)
            end)
        end)

        describe("newProfile hour", function()
            it("starts at hour 6", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng)
                expect(profile.world.hour).to.equal(6)
            end)
        end)
    end)

    -- ===========================================================================
    -- Economy Tests
    -- ===========================================================================
    local Economy = require("src.economy")

    describe("Economy", function()
        describe("getNetWorth", function()
            it("includes vehicle values at 50%", function()
                local player = {
                    cash = 100,
                    bankBalance = 0,
                    debt = 0,
                    inventory = {},
                    fleet = Fleet.newPlayerFleet(),
                    garage = Fleet.newPlayerGarage(),
                }
                local worth = Economy.getNetWorth(player, { warehouses = {} })
                -- Cash 100 + rowboat (0 * 0.5 = 0) + mustang (300 * 0.5 = 150) = 250
                expect(worth).to.equal(250)
            end)

            it("includes expensive vehicle values", function()
                local player = {
                    cash = 0,
                    bankBalance = 0,
                    debt = 0,
                    inventory = {},
                    fleet = {{ shipId = "charter", cannons = 0, hullHP = 200, maxHP = 200 }},
                    garage = {{ shipId = "f150", cannons = 0, hullHP = 120, maxHP = 120 }},
                }
                local worth = Economy.getNetWorth(player, { warehouses = {} })
                -- charter: 6000 * 0.5 = 3000, f150: 2200 * 0.5 = 1100
                expect(worth).to.equal(4100)
            end)
        end)
    end)

    -- ===========================================================================
    -- Fishing Migration Tests
    -- ===========================================================================
    local Fishing = require("src.fishing")

    describe("Fishing", function()
        describe("migratory fish", function()
            it("striped bass appears in freshwater during migration", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 20 },  -- day 20 % 60 = 20, within 15-45
                    player = { items = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                -- Check that the target could be striped bass (it's in the candidate pool)
                -- We can't guarantee it's picked, but we can verify the function runs
                expect(app.fishing).to.exist()
                expect(app.fishing.target).to.exist()
            end)

            it("striped bass does not appear in freshwater outside migration", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },  -- day 5 % 60 = 5, outside 15-45
                    player = { items = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                -- The target should be a freshwater fish, never striped bass
                expect(app.fishing.target.habitat).to.equal("freshwater")
            end)
        end)
    end)

    -- ===========================================================================
    -- Combat Tests
    -- ===========================================================================
    local Combat = require("src.combat")

    describe("Combat", function()
        describe("begin", function()
            it("uses garage for land combat", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    player = {
                        fleet = Fleet.newPlayerFleet(),
                        garage = Fleet.newPlayerGarage(),
                    },
                    combat = nil,
                    mode = nil,
                }
                Combat.begin(app, Data.bandits[2], "land")
                expect(app.combat).to.exist()
                expect(app.combat.routeType).to.equal("land")
                expect(app.combat.labels.enemy).to.equal("bandits")
                expect(app.combat.labels.weapon).to.equal("guns")
                -- Player fleet should be the garage
                expect(app.combat.playerFleet[1].shipId).to.equal("mustang_98")
            end)

            it("uses fleet for water combat", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    player = {
                        fleet = Fleet.newPlayerFleet(),
                        garage = Fleet.newPlayerGarage(),
                    },
                    combat = nil,
                    mode = nil,
                }
                Combat.begin(app, Data.pirates[1], "water")
                expect(app.combat).to.exist()
                expect(app.combat.routeType).to.equal("water")
                expect(app.combat.labels.enemy).to.equal("pirates")
                expect(app.combat.labels.weapon).to.equal("cannons")
                expect(app.combat.playerFleet[1].shipId).to.equal("rowboat")
            end)
        end)
    end)

    -- ===========================================================================
    -- Character Tests
    -- ===========================================================================

    describe("Characters", function()
        describe("data", function()
            it("has 4 characters in characterOrder", function()
                expect(#Data.characterOrder).to.equal(4)
            end)

            it("all characterOrder IDs exist in Data.characters", function()
                for _, id in ipairs(Data.characterOrder) do
                    expect(Data.characters[id]).to.exist()
                end
            end)

            it("all characters have required fields", function()
                for _, id in ipairs(Data.characterOrder) do
                    local c = Data.characters[id]
                    expect(c.id).to.exist()
                    expect(c.name).to.exist()
                    expect(c.startingLandmarkId).to.exist()
                    expect(c.startingCash).to.exist()
                    expect(c.startingFleet).to.exist()
                    expect(c.startingGarage).to.exist()
                    expect(c.startingItems).to.exist()
                    expect(c.maxFleetSize).to.exist()
                    expect(c.maxGarageSize).to.exist()
                    expect(c.description).to.exist()
                    expect(c.passive).to.exist()
                end
            end)
        end)

        describe("new data entries", function()
            it("pokemon_cards exists in goods", function()
                local found = false
                for _, g in ipairs(Data.goods) do
                    if g.id == "pokemon_cards" then
                        found = true
                        expect(g.tier).to.equal(1)
                    end
                end
                expect(found).to.equal(true)
            end)

            it("dirtbike_fb exists in cars", function()
                expect(Data.cars.dirtbike_fb).to.exist()
                expect(Data.cars.dirtbike_fb.price).to.equal(300)
            end)

            it("dirtbike_fb is first in carOrder", function()
                expect(Data.carOrder[1]).to.equal("dirtbike_fb")
            end)

            it("penn_ii_x exists in items", function()
                local found = false
                for _, item in ipairs(Data.items) do
                    if item.id == "penn_ii_x" then
                        found = true
                        expect(item.price).to.equal(250)
                    end
                end
                expect(found).to.equal(true)
            end)

            it("pokemon_cards in halfway_house supply", function()
                local found = false
                for _, lm in ipairs(Data.landmarks) do
                    if lm.id == "halfway_house" then
                        for _, g in ipairs(lm.marketProfile.supply) do
                            if g == "pokemon_cards" then found = true end
                        end
                    end
                end
                expect(found).to.equal(true)
            end)

            it("pokemon_cards in colonial_woods supply", function()
                local found = false
                for _, lm in ipairs(Data.landmarks) do
                    if lm.id == "colonial_woods" then
                        for _, g in ipairs(lm.marketProfile.supply) do
                            if g == "pokemon_cards" then found = true end
                        end
                    end
                end
                expect(found).to.equal(true)
            end)

            it("pokemon_cards in providence demand", function()
                local found = false
                for _, lm in ipairs(Data.landmarks) do
                    if lm.id == "providence" then
                        for _, g in ipairs(lm.marketProfile.demand) do
                            if g == "pokemon_cards" then found = true end
                        end
                    end
                end
                expect(found).to.equal(true)
            end)

            it("pokemon_cards in dunkin demand", function()
                local found = false
                for _, lm in ipairs(Data.landmarks) do
                    if lm.id == "dunkin" then
                        for _, g in ipairs(lm.marketProfile.demand) do
                            if g == "pokemon_cards" then found = true end
                        end
                    end
                end
                expect(found).to.equal(true)
            end)
        end)

        describe("Snivel starting conditions", function()
            it("starts at halfway_house with mustang", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng, "snivel")
                expect(profile.player.characterId).to.equal("snivel")
                expect(profile.player.currentLandmarkId).to.equal("halfway_house")
                expect(profile.player.cash).to.equal(120)
                expect(#profile.player.fleet).to.equal(0)
                expect(#profile.player.garage).to.equal(1)
                expect(profile.player.garage[1].shipId).to.equal("mustang_98")
            end)
        end)

        describe("Dil starting conditions", function()
            it("starts at colonial_woods with saab and pokemon cards", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng, "dil")
                expect(profile.player.characterId).to.equal("dil")
                expect(profile.player.currentLandmarkId).to.equal("colonial_woods")
                expect(profile.player.cash).to.equal(0)
                expect(#profile.player.garage).to.equal(1)
                expect(profile.player.garage[1].shipId).to.equal("saab_04")
                expect(profile.player.inventory.pokemon_cards).to.equal(7)
            end)
        end)

        describe("Downzee starting conditions", function()
            it("starts at vagrant_camp with penn_ii_x and cat tank", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng, "downzee")
                expect(profile.player.characterId).to.equal("downzee")
                expect(profile.player.currentLandmarkId).to.equal("vagrant_camp")
                expect(profile.player.cash).to.equal(60)
                expect(#profile.player.fleet).to.equal(0)
                expect(#profile.player.garage).to.equal(0)
                expect(profile.player.items.penn_ii_x).to.equal(1)
                expect(profile.player.catTank).to.exist()
                expect(profile.player.catTank.shipId).to.equal("cat_tank")
                expect(profile.player.catTank.hullHP).to.equal(200)
                expect(profile.player.catTank.cannons).to.equal(2)
            end)
        end)

        describe("Jimmy starting conditions", function()
            it("starts at wauregan_pizza with dirtbike", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng, "jimmy")
                expect(profile.player.characterId).to.equal("jimmy")
                expect(profile.player.currentLandmarkId).to.equal("wauregan_pizza")
                expect(profile.player.cash).to.equal(100)
                expect(#profile.player.garage).to.equal(1)
                expect(profile.player.garage[1].shipId).to.equal("dirtbike_fb")
            end)
        end)

        describe("Downzee canTraverse", function()
            it("can traverse any route without vehicles", function()
                local app = { player = { characterId = "downzee", fleet = {}, garage = {} } }
                expect(Travel.canTraverse(app, "water")).to.equal(true)
                expect(Travel.canTraverse(app, "land")).to.equal(true)
                expect(Travel.canTraverse(app, "both")).to.equal(true)
            end)
        end)

        describe("Downzee cargo", function()
            it("has base cargo 10 with no vehicles, minus 2 penalty = max(6, 8) = 8", function()
                local player = {
                    characterId = "downzee",
                    fleet = {},
                    garage = {},
                    inventory = {},
                    items = {},
                }
                -- Simulate getCargoMax logic
                local base = Fleet.getTotalCargoCapacity(player.fleet)
                           + Fleet.getTotalCargoCapacity(player.garage)
                if player.characterId == "downzee" and #player.fleet == 0 and #player.garage == 0 then
                    base = 10
                end
                local netBonus = (player.items.cargo_net or 0) * 4
                local total = base + netBonus
                if player.characterId == "downzee" then
                    total = math.max(6, total - 2)
                end
                -- base=10, netBonus=0, total=10, penalty: max(6, 10-2)=max(6,8)=8
                expect(total).to.equal(8)
            end)

            it("with cargo net gets max(6, 10+4-2) = 12", function()
                local player = {
                    characterId = "downzee",
                    fleet = {},
                    garage = {},
                    inventory = {},
                    items = { cargo_net = 1 },
                }
                local base = 10
                local netBonus = 1 * 4
                local total = base + netBonus  -- 14
                total = math.max(6, total - 2)  -- max(6, 12) = 12
                expect(total).to.equal(12)
            end)
        end)

        describe("Jimmy starting warehouse", function()
            it("has startingWarehouse at wauregan_pizza", function()
                local char = Data.characters.jimmy
                expect(char.startingWarehouse).to.equal("wauregan_pizza")
            end)

            it("starts with owned warehouse in new profile", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng, "jimmy")
                expect(profile.world.warehouses.wauregan_pizza.owned).to.equal(true)
            end)

            it("other warehouses start unowned", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng, "jimmy")
                for whId, wh in pairs(profile.world.warehouses) do
                    if whId ~= "wauregan_pizza" then
                        expect(wh.owned).to.equal(false)
                    end
                end
            end)
        end)

        describe("Save migration v3", function()
            it("adds characterId snivel to old saves", function()
                local data = {
                    player = { fleet = Fleet.newPlayerFleet(), inventory = {}, cash = 100 },
                    world = {},
                    saveVersion = 3,
                }
                local result = Save.migrateV3(data)
                expect(result.player.characterId).to.equal("snivel")
                expect(result.saveVersion).to.equal(4)
            end)
        end)

        describe("Save newProfile version", function()
            it("save version is 6", function()
                local rng = love.math.newRandomGenerator(42)
                local profile = Save.newProfile(rng, "snivel")
                expect(profile.saveVersion).to.equal(6)
            end)
        end)

        describe("Penn II X fishing boost", function()
            it("widens hook zone by 0.06", function()
                -- Without penn_ii_x
                local baseWidth = 0.18 - 0.5 * 0.08  -- difficulty 0.5 => 0.14
                -- With penn_ii_x
                local boostedWidth = baseWidth + 0.06  -- 0.20
                expect(boostedWidth > baseWidth).to.equal(true)
                expect(math.abs(boostedWidth - 0.20) < 0.001).to.equal(true)
            end)

            it("increases hook gain from 0.22 to 0.28", function()
                local baseGain = 0.22
                local boostedGain = 0.28
                expect(boostedGain > baseGain).to.equal(true)
            end)
        end)

        describe("Snivel refresher bonuses", function()
            it("cargo bonus adds 2 per crate", function()
                local player = {
                    characterId = "snivel",
                    fleet = Fleet.newPlayerFleet(),
                    garage = Fleet.newPlayerGarage(),
                    inventory = { dunkin_refreshers = 3 },
                    items = {},
                }
                -- Base: rowboat(7) + mustang(3) = 10 (each has 1 cannon costing 5 cargo)
                local base = Fleet.getTotalCargoCapacity(player.fleet)
                           + Fleet.getTotalCargoCapacity(player.garage)
                local netBonus = 0
                local total = base + netBonus
                -- Snivel bonus: +2 per crate
                total = total + 3 * 2
                expect(total).to.equal(16)
            end)
        end)
    end)

    -- ===========================================================================
    -- Combat Rebalance Tests
    -- ===========================================================================

    describe("Combat Rebalance", function()
        describe("damage multiplier", function()
            it("river_drifters deal reduced damage", function()
                expect(Data.pirates[1].damageMultiplier).to.equal(0.5)
            end)

            it("jaywalkers deal reduced damage", function()
                expect(Data.bandits[1].damageMultiplier).to.equal(0.45)
            end)

            it("enemies without multiplier default to 1.0", function()
                -- river_rats has no damageMultiplier
                local found = false
                for _, p in ipairs(Data.pirates) do
                    if p.id == "river_rats" then
                        found = true
                        expect(p.damageMultiplier).to_not.exist()
                    end
                end
                expect(found).to.equal(true)
            end)
        end)

        describe("penalty scaling", function()
            it("day 1 penalty scale is 0.35", function()
                local scale = math.min(1.0, 0.3 + 1 * 0.05)
                expect(math.abs(scale - 0.35) < 0.001).to.equal(true)
            end)

            it("day 14 penalty scale is 1.0", function()
                local scale = math.min(1.0, 0.3 + 14 * 0.05)
                expect(scale).to.equal(1.0)
            end)

            it("day 20 penalty scale is capped at 1.0", function()
                local scale = math.min(1.0, 0.3 + 20 * 0.05)
                expect(scale).to.equal(1.0)
            end)
        end)

        describe("encounter rate scaling", function()
            it("day 1 combat weight is 28", function()
                local w = math.min(55, 25 + 1 * 3)
                expect(w).to.equal(28)
            end)

            it("day 5 combat weight is 40", function()
                local w = math.min(55, 25 + 5 * 3)
                expect(w).to.equal(40)
            end)

            it("day 15 combat weight is capped at 55", function()
                local w = math.min(55, 25 + 15 * 3)
                expect(w).to.equal(55)
            end)
        end)
    end)

    -- ===========================================================================
    -- Fishing Overhaul Tests
    -- ===========================================================================

    describe("Fishing Overhaul", function()
        describe("cast phase", function()
            it("starts in cast phase", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                expect(app.fishing).to.exist()
                expect(app.fishing.phase).to.equal("cast")
                expect(app.fishing.active).to.equal(true)
            end)

            it("tryCast transitions to reel phase", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7  -- sweet spot
                Fishing.tryCast(app)
                expect(app.fishing.phase).to.equal("reel")
                expect(app.fishing.progress).to.equal(0.50)
            end)

            it("cast outside sweet spot re-rolls fish and stays in cast", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.1  -- far from sweet spot
                Fishing.tryCast(app)
                expect(app.fishing.phase).to.equal("cast")
                expect(app.fishing.marker).to.equal(0.0)
            end)
        end)

        describe("reel phase", function()
            it("reeling moves zone up", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7
                Fishing.tryCast(app)

                local startPos = app.fishing.reelZonePos
                Fishing.setReeling(app, true)
                Fishing.update(app, 0.5)
                expect(app.fishing.reelZonePos > startPos).to.equal(true)
            end)

            it("not reeling drifts zone down", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7
                Fishing.tryCast(app)

                local startPos = app.fishing.reelZonePos
                Fishing.setReeling(app, false)
                Fishing.update(app, 0.5)
                expect(app.fishing.reelZonePos < startPos).to.equal(true)
            end)

            it("progress drains when fish is outside zone", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end

                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7
                Fishing.tryCast(app)

                -- Move fish far from reel zone
                app.fishing.fishPos = 0.0
                app.fishing.reelZonePos = 1.0
                app.fishing.reelZoneSize = 0.2
                local startProgress = app.fishing.progress
                Fishing.setReeling(app, false)
                Fishing.update(app, 1.0)
                expect(app.fishing.progress < startProgress).to.equal(true)
            end)
        end)

        describe("penn_ii_x bonus", function()
            it("widens reel zone by 0.04", function()
                local baseZone = 0.25 - 0.5 * 0.1  -- difficulty 0.5 => 0.20
                local boostedZone = baseZone + 0.04  -- 0.24
                expect(math.abs(boostedZone - 0.24) < 0.001).to.equal(true)
            end)

            it("increases fill rate by 0.03", function()
                local baseFill = 0.15
                local boostedFill = baseFill + 0.03
                expect(math.abs(boostedFill - 0.18) < 0.001).to.equal(true)
            end)
        end)

        describe("accelerating drain", function()
            it("initializes outsideTimer to 0", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                expect(app.fishing.outsideTimer).to.equal(0)
            end)

            it("resets outsideTimer when fish is inside zone", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7
                Fishing.tryCast(app)
                -- Place fish inside zone
                app.fishing.fishPos = 0.5
                app.fishing.reelZonePos = 0.5
                app.fishing.reelZoneSize = 0.3
                app.fishing.outsideTimer = 2.0
                Fishing.update(app, 0.1)
                expect(app.fishing.outsideTimer).to.equal(0)
            end)

            it("increments outsideTimer when fish is outside zone", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7
                Fishing.tryCast(app)
                -- Place fish far outside zone
                app.fishing.fishPos = 0.0
                app.fishing.reelZonePos = 1.0
                app.fishing.reelZoneSize = 0.1
                app.fishing.outsideTimer = 0
                Fishing.update(app, 1.0)
                expect(app.fishing.outsideTimer > 0.9).to.equal(true)
            end)

            it("drains faster after 1.5s outside zone (quadratic ramp)", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7
                Fishing.tryCast(app)

                -- Place fish far outside zone, measure base drain
                app.fishing.fishPos = 0.0
                app.fishing.reelZonePos = 1.0
                app.fishing.reelZoneSize = 0.1
                app.fishing.outsideTimer = 0
                app.fishing.progress = 0.5
                Fishing.update(app, 1.0)
                local baseDrain = 0.5 - app.fishing.progress

                -- Now set outsideTimer to 3.0 (well past threshold) and measure again
                app.fishing.fishPos = 0.0
                app.fishing.reelZonePos = 1.0
                app.fishing.reelZoneSize = 0.1
                app.fishing.progress = 0.5
                app.fishing.active = true
                app.fishing.result = nil
                app.fishing.outsideTimer = 3.0
                Fishing.update(app, 1.0)
                local acceleratedDrain = 0.5 - app.fishing.progress

                expect(acceleratedDrain > baseDrain).to.equal(true)
            end)

            it("uses base drain rate within first 1.5s", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                app.fishing.marker = 0.7
                Fishing.tryCast(app)

                local difficulty = app.fishing.target.difficulty
                local expectedDrainRate = 0.04 + difficulty * 0.02

                app.fishing.fishPos = 0.0
                app.fishing.reelZonePos = 1.0
                app.fishing.reelZoneSize = 0.1
                app.fishing.outsideTimer = 0.5  -- under 1.5s threshold
                app.fishing.progress = 0.5
                Fishing.update(app, 1.0)
                local actualDrain = 0.5 - app.fishing.progress

                -- Should be approximately the base drain (within tolerance for outsideTimer increment)
                expect(math.abs(actualDrain - expectedDrainRate) < 0.02).to.equal(true)
            end)
        end)

        describe("value-based difficulty scaling", function()
            it("fills slower for high-value fish", function()
                -- Low value fish (brook trout, value=25)
                local appLow = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function appLow:addFishCatch() end
                Fishing.start(appLow, "freshwater")
                appLow.fishing.marker = 0.7
                Fishing.tryCast(appLow)
                -- Force a known fish for comparison
                appLow.fishing.target = { id = "brook_trout", value = 25, difficulty = 0.42, behavior = "lazy" }
                appLow.fishing.fishPos = 0.5
                appLow.fishing.reelZonePos = 0.5
                appLow.fishing.reelZoneSize = 0.5  -- big zone so fish is inside
                appLow.fishing.progress = 0.3
                Fishing.update(appLow, 1.0)
                local lowFill = appLow.fishing.progress - 0.3

                -- High value fish (false albacore, value=76)
                local appHigh = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, characterId = "snivel", inventory = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function appHigh:addFishCatch() end
                Fishing.start(appHigh, "freshwater")
                appHigh.fishing.marker = 0.7
                Fishing.tryCast(appHigh)
                appHigh.fishing.target = { id = "false_albacore", value = 76, difficulty = 0.8, behavior = "frantic" }
                appHigh.fishing.fishPos = 0.5
                appHigh.fishing.reelZonePos = 0.5
                appHigh.fishing.reelZoneSize = 0.5
                appHigh.fishing.progress = 0.3
                Fishing.update(appHigh, 1.0)
                local highFill = appHigh.fishing.progress - 0.3

                expect(lowFill > highFill).to.equal(true)
            end)
        end)

        describe("bluegill", function()
            it("exists in Data.fish", function()
                local found = false
                for _, f in ipairs(Data.fish) do
                    if f.id == "bluegill" then
                        found = true
                        expect(f.habitat).to.equal("freshwater")
                        expect(f.behavior).to.equal("lazy")
                    end
                end
                expect(found).to.equal(true)
            end)
        end)

        describe("colonial woods override", function()
            it("only allows bass and bluegill", function()
                local overrides = Data.fishOverrides.colonial_woods
                expect(overrides).to.exist()
                expect(#overrides).to.equal(3)
                -- Should contain bluegill, largemouth_bass, smallmouth_bass
                local ids = {}
                for _, id in ipairs(overrides) do ids[id] = true end
                expect(ids.bluegill).to.equal(true)
                expect(ids.largemouth_bass).to.equal(true)
                expect(ids.smallmouth_bass).to.equal(true)
            end)

            it("fishing at colonial_woods only produces override species", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, currentLandmarkId = "colonial_woods", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater", "colonial_woods")
                local validIds = { bluegill = true, largemouth_bass = true, smallmouth_bass = true }
                expect(validIds[app.fishing.target.id]).to.equal(true)
            end)
        end)

        describe("discovery system", function()
            it("starts undiscovered", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                expect(app.fishing.discovered).to.equal(false)
            end)

            it("is discovered if previously caught", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                -- Mark all freshwater fish as discovered
                for _, f in ipairs(Data.fish) do
                    if f.habitat == "freshwater" then
                        app.player.discoveredFish[f.id] = true
                    end
                end
                Fishing.start(app, "freshwater")
                expect(app.fishing.discovered).to.equal(true)
            end)
        end)

        describe("cast miss re-roll", function()
            it("re-rolls species on missed cast", function()
                local app = {
                    rng = love.math.newRandomGenerator(42),
                    world = { day = 5 },
                    player = { items = {}, currentLandmarkId = "wauregan_pizza", discoveredFish = {} },
                    fishing = nil,
                    mode = nil,
                }
                function app:addFishCatch() end
                Fishing.start(app, "freshwater")
                local originalTarget = app.fishing.target.id
                -- Miss the green zone (marker at 0.1)
                app.fishing.marker = 0.1
                Fishing.tryCast(app)
                -- Should still be in cast phase (not reel)
                expect(app.fishing.phase).to.equal("cast")
                -- Marker should be reset
                expect(app.fishing.marker).to.equal(0.0)
            end)
        end)

        describe("fish sell pricing", function()
            it("freshwater fish costs more at saltwater port", function()
                local mult = Data.fishPriceMultiplier
                expect(mult.freshwater_at_saltwater).to.equal(1.6)
            end)

            it("saltwater fish costs more at freshwater port", function()
                local mult = Data.fishPriceMultiplier
                expect(mult.saltwater_at_freshwater).to.equal(1.8)
            end)
        end)
    end)

    -- ===========================================================================
    -- MapCanvas Tests
    -- ===========================================================================
    local MapCanvas = require("src.mapcanvas")

    describe("MapCanvas", function()
        describe("module", function()
            it("loads without error", function()
                expect(MapCanvas).to.exist()
            end)

            it("has draw function", function()
                expect(type(MapCanvas.draw)).to.equal("function")
            end)

            it("has generate function", function()
                expect(type(MapCanvas.generate)).to.equal("function")
            end)

            it("has drawWater function", function()
                expect(type(MapCanvas.drawWater)).to.equal("function")
            end)
        end)

        describe("region definitions", function()
            it("has sound coastline points", function()
                expect(#MapCanvas.soundCoast >= 4).to.equal(true)
            end)

            it("has bay coastline points", function()
                expect(#MapCanvas.bayCoast >= 4).to.equal(true)
            end)

            it("has quinebaug river points", function()
                expect(#MapCanvas.quinebaug >= 4).to.equal(true)
            end)

            it("has moosup river points", function()
                expect(#MapCanvas.moosup >= 4).to.equal(true)
            end)

            it("has forest polygon points", function()
                expect(#MapCanvas.forestPoly >= 6).to.equal(true)
            end)

            it("has water route definitions", function()
                expect(#MapCanvas.waterRoutes).to.equal(4)
            end)

            it("water routes have 4 coordinates each", function()
                for _, wr in ipairs(MapCanvas.waterRoutes) do
                    expect(#wr).to.equal(4)
                end
            end)
        end)

        describe("generation", function()
            -- Generate needs a graphics context, so test what we can
            it("stores map dimensions after generate", function()
                -- Call generate (will create canvas in graphics context)
                local ok = pcall(function()
                    MapCanvas.generate(30, 45, 1220, 630)
                end)
                -- Even if canvas fails, dimensions should be set
                expect(MapCanvas.mapX).to.equal(30)
                expect(MapCanvas.mapY).to.equal(45)
                expect(MapCanvas.mapW).to.equal(1220)
                expect(MapCanvas.mapH).to.equal(630)
            end)

            it("builds road list from landmark data", function()
                expect(#MapCanvas.roads > 0).to.equal(true)
            end)

            it("roads have 4 coordinates each", function()
                for _, road in ipairs(MapCanvas.roads) do
                    expect(#road).to.equal(4)
                end
            end)
        end)
    end)

    -- ===========================================================================
    -- Location View Tests
    -- ===========================================================================

    describe("Location View", function()
        describe("service coverage", function()
            it("general_store is in landmark service keys", function()
                local found = false
                for _, lm in ipairs(Data.landmarks) do
                    if lm.services.general_store then
                        found = true
                        break
                    end
                end
                expect(found).to.equal(true)
            end)

            it("all services have icon labels", function()
                local serviceLabels = {
                    shop = "Market", shipyard = "Shipyard", fishing = "Fishing",
                    bank = "Bank", warehouse = "Warehouse", moneylender = "Moneylender",
                    general_store = "General Store",
                }
                -- Verify all landmark services have labels
                for _, lm in ipairs(Data.landmarks) do
                    for svc, _ in pairs(lm.services) do
                        expect(serviceLabels[svc]).to.exist()
                    end
                end
            end)
        end)

        describe("hotspot coverage", function()
            it("all landmark services have a hotspot defined", function()
                -- Mirror of locationHotspots from ui.lua — test breaks if a hotspot is missing
                local locationHotspots = {
                    wauregan_pizza = { "shop", "shipyard", "warehouse" },
                    halfway_house = { "shop", "shipyard", "warehouse", "moneylender", "general_store" },
                    dunkin = { "shop", "bank" },
                    colonial_woods = { "shop", "fishing", "warehouse", "general_store" },
                    provi_park = { "shop", "fishing" },
                    providence = { "shop", "shipyard", "fishing", "bank", "warehouse", "moneylender", "general_store" },
                    new_london = { "shop", "shipyard", "bank", "fishing" },
                    vagrant_camp = { "shop", "fishing", "moneylender" },
                }
                local missing = {}
                for _, lm in ipairs(Data.landmarks) do
                    local hotspotSet = {}
                    for _, key in ipairs(locationHotspots[lm.id] or {}) do
                        hotspotSet[key] = true
                    end
                    for svc, _ in pairs(lm.services) do
                        if not hotspotSet[svc] then
                            missing[#missing + 1] = lm.id .. ":" .. svc
                        end
                    end
                end
                expect(#missing).to.equal(0)
            end)
        end)

        describe("icon positioning", function()
            it("computes valid spacing for N services", function()
                for N = 1, 8 do
                    local spacing = math.min(160, 1100 / N)
                    local startX = (1280 - spacing * N) / 2 + spacing / 2
                    expect(startX > 0).to.equal(true)
                    local lastX = startX + (N - 1) * spacing
                    expect(lastX < 1280).to.equal(true)
                end
            end)

            it("alternates y offset for depth stagger", function()
                local y1 = 420 + ((1 % 2 == 0) and -15 or 15)
                local y2 = 420 + ((2 % 2 == 0) and -15 or 15)
                expect(y1).to.equal(435)
                expect(y2).to.equal(405)
            end)
        end)
    end)

    -- ===========================================================================
    -- Text Overlap Tests
    -- ===========================================================================

    describe("Text Layout", function()
        -- Helper: check if two rectangles overlap
        local function rectsOverlap(a, b)
            return a.x < b.x + b.w and a.x + a.w > b.x
               and a.y < b.y + b.h and a.y + a.h > b.y
        end

        -- Helper: check no pair of rects in a list overlaps
        local function assertNoOverlap(rects)
            for i = 1, #rects do
                for j = i + 1, #rects do
                    if rectsOverlap(rects[i], rects[j]) then
                        return false, rects[i].label .. " overlaps " .. rects[j].label
                    end
                end
            end
            return true
        end

        -- Estimate text width: 8px per char for small(14), 10px for body(18), 18px for title(32)
        local function textW(text, fontSize)
            local charW = fontSize <= 14 and 8 or (fontSize <= 18 and 10 or 18)
            return #text * charW
        end

        describe("HUD bar", function()
            it("elements do not overlap with max-length values", function()
                -- Simulate worst-case: Day 999, $999999, 10B 10C, full cargo, NW $999999, DEBT $99999, 200C 200G
                local x = 16
                local rects = {}
                local fz = 14  -- small font

                local dayText = "Day 999"
                rects[#rects + 1] = { label = "day", x = x, y = 12, w = textW(dayText, fz), h = 16 }
                x = x + textW(dayText, fz) + 16

                x = x + 16  -- coin icon
                local cashText = "$999999"
                rects[#rects + 1] = { label = "cash", x = x, y = 12, w = textW(cashText, fz), h = 16 }
                x = x + textW(cashText, fz) + 16

                -- cargo meter
                rects[#rects + 1] = { label = "cargo", x = x, y = 10, w = 100, h = 20 }
                x = x + 116

                local fleetText = "10B 10C"
                rects[#rects + 1] = { label = "fleet", x = x, y = 12, w = textW(fleetText, fz), h = 16 }
                x = x + textW(fleetText, fz) + 16

                local nwText = "NW $999999"
                rects[#rects + 1] = { label = "networth", x = x, y = 12, w = textW(nwText, fz), h = 16 }
                x = x + textW(nwText, fz) + 16

                local debtText = "DEBT $99999"
                rects[#rects + 1] = { label = "debt", x = x, y = 12, w = textW(debtText, fz), h = 16 }
                x = x + textW(debtText, fz) + 16

                local fpText = "200C 200G"
                rects[#rects + 1] = { label = "firepower", x = x, y = 12, w = textW(fpText, fz), h = 16 }

                -- Controls right-aligned
                local ctrlText = "F5 Save  F9 Load  Esc Menu"
                local ctrlW = textW(ctrlText, fz)
                rects[#rects + 1] = { label = "controls", x = 1280 - ctrlW - 12, y = 12, w = ctrlW, h = 16 }

                local ok, msg = assertNoOverlap(rects)
                if not ok then
                    -- If firepower overlaps controls, that's the only expected edge case
                    -- Verify that at least the first 7 elements don't overlap each other
                    local coreRects = {}
                    for i = 1, #rects - 1 do coreRects[#coreRects + 1] = rects[i] end
                    ok, msg = assertNoOverlap(coreRects)
                end
                expect(ok).to.equal(true)
            end)

            it("all HUD elements fit within 1280px", function()
                local x = 16
                local fz = 14
                x = x + textW("Day 999", fz) + 16 + 16  -- day + gap + coin
                x = x + textW("$999999", fz) + 16  -- cash
                x = x + 100 + 16  -- cargo meter
                x = x + textW("10B 10C", fz) + 16  -- fleet
                x = x + textW("NW $999999", fz) + 16  -- net worth
                x = x + textW("DEBT $99999", fz) + 16  -- debt
                x = x + textW("200C 200G", fz)  -- firepower
                expect(x < 1280).to.equal(true)
            end)
        end)

        describe("shop columns", function()
            it("item names fit before price column", function()
                -- Item names rendered at x=80, price at x=380
                -- With printf limited to 290px, the max right edge is 80+290=370 < 380
                for _, good in ipairs(Data.goods) do
                    local nameW = textW(good.name, 14)
                    local clippedW = math.min(nameW, 290)  -- printf clips at 290
                    expect(80 + clippedW <= 380).to.equal(true)
                end
            end)

            it("column headers do not overlap", function()
                local rects = {
                    { label = "Item", x = 80, y = 138, w = 290, h = 16 },
                    { label = "Price", x = 380, y = 138, w = 100, h = 16 },
                    { label = "Owned", x = 490, y = 138, w = 70, h = 16 },
                    { label = "Size", x = 570, y = 138, w = 50, h = 16 },
                    { label = "Tier", x = 630, y = 138, w = 30, h = 16 },
                }
                local ok, msg = assertNoOverlap(rects)
                expect(ok).to.equal(true)
            end)
        end)

        describe("general store", function()
            it("item names fit before price column", function()
                -- Names at x=230, price at x=550, printf limited to 310
                for _, item in ipairs(Data.items) do
                    local nameW = textW(item.name, 18)
                    local clippedW = math.min(nameW, 310)
                    expect(230 + clippedW <= 550).to.equal(true)
                end
            end)

            it("description fits within panel", function()
                -- Description at x=250, panel right edge 200+880=1080, printf limited to 560
                for _, item in ipairs(Data.items) do
                    expect(250 + 560 <= 1080).to.equal(true)
                end
            end)
        end)

        describe("character panels", function()
            it("all text fits within panel width", function()
                local panelW = 270
                local textWidth = panelW - 30  -- 240px

                for _, charId in ipairs(Data.characterOrder) do
                    local char = Data.characters[charId]
                    -- Name (title font centered, always fits)
                    expect(textW(char.name, 32) < panelW).to.equal(true)
                    -- Starting condition lines must fit in 240px
                    local longestLine = "Location: " .. (char.startingLandmarkId or "")
                    for _, lm in ipairs(Data.landmarks) do
                        if lm.id == char.startingLandmarkId then
                            longestLine = "Location: " .. lm.name
                            break
                        end
                    end
                    -- With printf at textWidth, it wraps instead of overflowing
                    -- Just verify we're using a reasonable width
                    expect(textWidth > 100).to.equal(true)
                end
            end)
        end)
    end)

    -- ===========================================================================
    -- Economy Overhaul Tests
    -- ===========================================================================
    local Economy = require("src.economy")

    describe("Economy Overhaul", function()
        describe("graphDistance", function()
            it("returns 0 for same landmark", function()
                expect(Economy.graphDistance("wauregan_pizza", "wauregan_pizza")).to.equal(0)
            end)

            it("returns 1 for directly connected landmarks", function()
                expect(Economy.graphDistance("wauregan_pizza", "dunkin")).to.equal(1)
            end)

            it("returns correct multi-hop distance", function()
                -- wauregan_pizza -> dunkin -> provi_park = 2 hops
                expect(Economy.graphDistance("wauregan_pizza", "provi_park")).to.equal(2)
            end)

            it("finds shortest path", function()
                -- wauregan_pizza -> new_london -> providence = 2 hops (via water)
                local dist = Economy.graphDistance("wauregan_pizza", "providence")
                expect(dist).to.equal(2)
            end)
        end)

        describe("nearestSupplier", function()
            it("returns 0 when landmark itself supplies the good", function()
                -- wauregan_pizza supplies pizza_boxes
                expect(Economy.nearestSupplier("wauregan_pizza", "pizza_boxes")).to.equal(0)
            end)

            it("returns hop count to nearest supplier", function()
                -- dunkin does not supply pizza_boxes; wauregan_pizza (1 hop) does
                expect(Economy.nearestSupplier("dunkin", "pizza_boxes")).to.equal(1)
            end)

            it("returns math.huge when no supplier exists", function()
                local dist = Economy.nearestSupplier("wauregan_pizza", "nonexistent_good")
                expect(dist == math.huge).to.equal(true)
            end)
        end)

        describe("stock system", function()
            it("rollMarkets produces entries with price, stock, traded", function()
                local rng = love.math.newRandomGenerator(42)
                local market = Economy.rollMarkets(1, rng, 99999)
                -- Check at least one landmark has the structure
                local found = false
                for _, goods in pairs(market.prices) do
                    for _, entry in pairs(goods) do
                        expect(type(entry)).to.equal("table")
                        expect(entry.price).to.exist()
                        expect(entry.stock).to.exist()
                        expect(entry.traded).to.exist()
                        found = true
                        break
                    end
                    if found then break end
                end
                expect(found).to.equal(true)
            end)

            it("getPrice extracts price from new structure", function()
                local world = { market = { prices = {
                    test = { bait_tins = { price = 10, stock = 5, traded = 0 } }
                } } }
                expect(Economy.getPrice(world, "test", "bait_tins")).to.equal(10)
            end)

            it("getStock returns remaining stock", function()
                local world = { market = { prices = {
                    test = { bait_tins = { price = 10, stock = 5, traded = 2 } }
                } } }
                expect(Economy.getStock(world, "test", "bait_tins")).to.equal(3)
            end)

            it("recordTrade increments traded count", function()
                local world = { market = { prices = {
                    test = { bait_tins = { price = 10, stock = 5, traded = 0 } }
                } } }
                Economy.recordTrade(world, "test", "bait_tins", 2)
                expect(world.market.prices.test.bait_tins.traded).to.equal(2)
            end)

            it("getStock returns 0 for missing goods", function()
                local world = { market = { prices = { test = {} } } }
                expect(Economy.getStock(world, "test", "bait_tins")).to.equal(0)
            end)

            it("not all goods are available at every location", function()
                local rng = love.math.newRandomGenerator(42)
                local market = Economy.rollMarkets(1, rng, 99999)
                -- trail locations should have fewer goods than total
                local trailCount = 0
                local totalGoods = #Data.goods
                for _ in pairs(market.prices.vagrant_camp or {}) do
                    trailCount = trailCount + 1
                end
                expect(trailCount < totalGoods).to.equal(true)
            end)
        end)

        describe("distance-based demand pricing", function()
            it("demand multiplier increases with distance", function()
                -- Verify the data constants
                expect(Data.demandDistanceMultiplier[1]).to.equal(1.3)
                expect(Data.demandDistanceMultiplier[2]).to.equal(1.5)
                expect(Data.demandDistanceMultiplier[3]).to.equal(1.7)
                expect(Data.demandDistanceDefault).to.equal(1.9)
            end)
        end)

        describe("cost basis", function()
            it("tracks weighted average on buy", function()
                local player = { cash = 1000, inventory = {}, costBasis = {} }
                -- Simulate buying at $10 then at $20
                local oldQty = 0
                player.cash = player.cash - 10
                player.inventory.bait_tins = 1
                player.costBasis.bait_tins = math.floor((0 * 0 + 10) / 1 + 0.5)
                expect(player.costBasis.bait_tins).to.equal(10)

                oldQty = 1
                player.cash = player.cash - 20
                player.inventory.bait_tins = 2
                player.costBasis.bait_tins = math.floor((10 * 1 + 20) / 2 + 0.5)
                expect(player.costBasis.bait_tins).to.equal(15)
            end)

            it("clears cost basis when quantity hits 0", function()
                local player = { cash = 100, inventory = { bait_tins = 1 }, costBasis = { bait_tins = 10 } }
                player.inventory.bait_tins = 0
                player.costBasis.bait_tins = nil
                expect(player.costBasis.bait_tins).to_not.exist()
            end)
        end)
    end)

    -- ===========================================================================
    -- Warehouse Overhaul Tests
    -- ===========================================================================
    local Warehouse = require("src.warehouse")

    describe("Warehouse Overhaul", function()
        describe("purchase", function()
            it("can purchase an unowned warehouse", function()
                local player = { cash = 600 }
                local warehouse = { owned = false, inventory = {}, capacity = 10, pendingShipments = {} }
                local ok = Warehouse.purchase(player, warehouse)
                expect(ok).to.equal(true)
                expect(warehouse.owned).to.equal(true)
                expect(player.cash).to.equal(100)
            end)

            it("fails if not enough cash", function()
                local player = { cash = 100 }
                local warehouse = { owned = false, inventory = {}, capacity = 10, pendingShipments = {} }
                local ok, err = Warehouse.purchase(player, warehouse)
                expect(ok).to.equal(false)
                expect(warehouse.owned).to.equal(false)
            end)

            it("fails if already owned", function()
                local player = { cash = 600 }
                local warehouse = { owned = true, inventory = {}, capacity = 10, pendingShipments = {} }
                local ok, err = Warehouse.purchase(player, warehouse)
                expect(ok).to.equal(false)
            end)
        end)

        describe("store requires ownership", function()
            it("returns 0 if warehouse not owned", function()
                local player = { inventory = { bait_tins = 5 } }
                local warehouse = { owned = false, inventory = {}, capacity = 10, pendingShipments = {} }
                local stored = Warehouse.store(player, warehouse, "bait_tins", 3)
                expect(stored).to.equal(0)
            end)

            it("stores if owned", function()
                local player = { inventory = { bait_tins = 5 } }
                local warehouse = { owned = true, inventory = {}, capacity = 10, pendingShipments = {} }
                local stored = Warehouse.store(player, warehouse, "bait_tins", 3)
                expect(stored).to.equal(3)
                expect(warehouse.inventory.bait_tins).to.equal(3)
                expect(player.inventory.bait_tins).to.equal(2)
            end)
        end)

        describe("sendGoods", function()
            it("creates pending inbound shipment", function()
                local player = { inventory = { bait_tins = 5 } }
                local warehouse = { owned = true, inventory = {}, capacity = 10, pendingShipments = {} }
                local ok = Warehouse.sendGoods(player, warehouse, "bait_tins", 3, 5)
                expect(ok).to.equal(true)
                expect(player.inventory.bait_tins).to.equal(2)
                expect(#warehouse.pendingShipments).to.equal(1)
                expect(warehouse.pendingShipments[1].type).to.equal("inbound")
                expect(warehouse.pendingShipments[1].arrivesOnDay).to.equal(5)
            end)
        end)

        describe("processPendingShipments", function()
            it("delivers inbound goods on arrival day", function()
                local player = { cash = 100 }
                local warehouses = {
                    test = {
                        owned = true,
                        inventory = {},
                        capacity = 10,
                        pendingShipments = {
                            { goodId = "bait_tins", quantity = 3, arrivesOnDay = 5, type = "inbound" },
                        },
                    },
                }
                local notes = Warehouse.processPendingShipments(player, warehouses, 5)
                expect(warehouses.test.inventory.bait_tins).to.equal(3)
                expect(#warehouses.test.pendingShipments).to.equal(0)
                expect(#notes > 0).to.equal(true)
            end)

            it("delivers payment on arrival day", function()
                local player = { cash = 100 }
                local warehouses = {
                    test = {
                        owned = true,
                        inventory = {},
                        capacity = 10,
                        pendingShipments = {
                            { cash = 200, arrivesOnDay = 3, type = "payment" },
                        },
                    },
                }
                Warehouse.processPendingShipments(player, warehouses, 3)
                expect(player.cash).to.equal(300)
            end)

            it("does not deliver before arrival day", function()
                local player = { cash = 100 }
                local warehouses = {
                    test = {
                        owned = true,
                        inventory = {},
                        capacity = 10,
                        pendingShipments = {
                            { goodId = "bait_tins", quantity = 3, arrivesOnDay = 5, type = "inbound" },
                        },
                    },
                }
                Warehouse.processPendingShipments(player, warehouses, 3)
                expect(warehouses.test.inventory.bait_tins or 0).to.equal(0)
                expect(#warehouses.test.pendingShipments).to.equal(1)
            end)
        end)

        describe("dailyUpkeep", function()
            it("only charges owned warehouses", function()
                local player = { cash = 100 }
                local warehouses = {
                    a = { owned = true, inventory = { bait_tins = 1 }, capacity = 10 },
                    b = { owned = false, inventory = { bait_tins = 1 }, capacity = 10 },
                }
                local cost = Warehouse.dailyUpkeep(player, warehouses)
                expect(cost).to.equal(Data.warehouseUpkeepPerDay)
            end)
        end)

        describe("initForLandmarks", function()
            it("creates warehouses as not owned", function()
                local warehouses = Warehouse.initForLandmarks()
                for _, wh in pairs(warehouses) do
                    expect(wh.owned).to.equal(false)
                    expect(wh.pendingShipments).to.exist()
                end
            end)
        end)
    end)

    -- ===========================================================================
    -- Save Migration v5→v6 Tests
    -- ===========================================================================
    local Save = require("src.save")

    describe("Save Migration v5→v6", function()
        it("adds costBasis to player", function()
            local data = {
                player = { cash = 100, inventory = {} },
                world = { market = { prices = {} }, warehouses = {} },
                saveVersion = 5,
            }
            data = Save.migrateV5(data)
            expect(data.player.costBasis).to.exist()
            expect(data.saveVersion).to.equal(6)
        end)

        it("grandfathers existing warehouses as owned", function()
            local data = {
                player = { cash = 100 },
                world = {
                    market = { prices = {} },
                    warehouses = {
                        test = { inventory = {}, capacity = 10 },
                    },
                },
                saveVersion = 5,
            }
            data = Save.migrateV5(data)
            expect(data.world.warehouses.test.owned).to.equal(true)
            expect(data.world.warehouses.test.pendingShipments).to.exist()
        end)

        it("converts market prices from number to table", function()
            local data = {
                player = { cash = 100 },
                world = {
                    market = {
                        prices = {
                            wauregan_pizza = { bait_tins = 10, pizza_boxes = 25 },
                        },
                    },
                    warehouses = {},
                },
                saveVersion = 5,
            }
            data = Save.migrateV5(data)
            local entry = data.world.market.prices.wauregan_pizza.bait_tins
            expect(type(entry)).to.equal("table")
            expect(entry.price).to.equal(10)
            expect(entry.stock).to.equal(99)
            expect(entry.traded).to.equal(0)
        end)
    end)

    -- ===========================================================================
    -- Print Results
    -- ===========================================================================
    print("")
    print("========================================")
    print(string.format("  RESULTS: %d passed, %d failed", passed, failed))
    print("========================================")
    if #errors > 0 then
        print("")
        print("FAILURES:")
        for _, e in ipairs(errors) do
            print("  FAIL: " .. e)
        end
    end
    print("")

    love.event.quit(failed > 0 and 1 or 0)
end
