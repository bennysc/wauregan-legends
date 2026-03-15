local Assets = {}

Assets.images = {}
Assets.loaded = false

function Assets.load()
    local categories = {
        { name = "ships", path = "assets/ships/", ids = nil },
        { name = "cars", path = "assets/cars/", ids = nil },
        { name = "landmarks", path = "assets/landmarks/", ids = nil },
        { name = "icons", path = "assets/icons/", ids = {
            "coin", "cargo", "cannon", "anchor", "compass", "skull", "storm", "fish"
        }},
        { name = "items", path = "assets/items/", ids = nil },
        { name = "goods", path = "assets/goods/", ids = nil },
        { name = "combat", path = "assets/combat/", ids = {
            "cannonball", "smoke", "splash", "explosion"
        }},
        { name = "portraits", path = "assets/portraits/", ids = nil },
        { name = "fish", path = "assets/fish/", ids = nil },
    }

    -- Load Data to get IDs
    local ok, Data = pcall(require, "src.data")
    if ok then
        -- Ships (+ special vehicles)
        local shipIds = {}
        for _, id in ipairs(Data.shipOrder) do shipIds[#shipIds + 1] = id end
        shipIds[#shipIds + 1] = "cat_tank"
        categories[1].ids = shipIds
        -- Cars (+ special vehicles)
        local carIds = {}
        for _, id in ipairs(Data.carOrder) do carIds[#carIds + 1] = id end
        carIds[#carIds + 1] = "cat_tank"
        categories[2].ids = carIds
        -- Landmarks
        local lmIds = {}
        for _, lm in ipairs(Data.landmarks) do
            lmIds[#lmIds + 1] = lm.id
        end
        categories[3].ids = lmIds
        -- Items
        local itemIds = {}
        for _, item in ipairs(Data.items) do
            itemIds[#itemIds + 1] = item.id
        end
        categories[5].ids = itemIds
        -- Goods
        local goodIds = {}
        for _, good in ipairs(Data.goods) do
            goodIds[#goodIds + 1] = good.id
        end
        categories[6].ids = goodIds
        -- Portraits (characters + pirates + bandits)
        local portraitIds = {}
        for _, id in ipairs(Data.characterOrder) do
            portraitIds[#portraitIds + 1] = "char_" .. id
        end
        for _, p in ipairs(Data.pirates) do
            portraitIds[#portraitIds + 1] = "pirate_" .. p.id
        end
        for _, b in ipairs(Data.bandits) do
            portraitIds[#portraitIds + 1] = "bandit_" .. b.id
        end
        -- NPCs
        for id, _ in pairs(Data.npcs) do
            portraitIds[#portraitIds + 1] = "npc_" .. id
        end
        categories[8].ids = portraitIds
        -- Fish
        local fishIds = {}
        for _, fish in ipairs(Data.fish) do
            fishIds[#fishIds + 1] = fish.id
        end
        categories[9].ids = fishIds
    end

    for _, cat in ipairs(categories) do
        Assets.images[cat.name] = {}
        if cat.ids then
            for _, id in ipairs(cat.ids) do
                Assets.tryLoad(cat.name, id, cat.path .. id .. ".png")
            end
        end
    end

    -- Map assets (single files)
    Assets.images.map = {}
    Assets.tryLoad("map", "background", "assets/map/background.png")
    Assets.tryLoad("map", "water_overlay", "assets/map/water_overlay.png")
    Assets.tryLoad("map", "trees_overlay", "assets/map/trees_overlay.png")

    -- UI assets
    Assets.images.ui = {}
    local uiFiles = {
        "panel_bg", "panel_border_h", "panel_border_v", "panel_corner",
        "button_normal", "button_hover", "button_selected", "hud_bar"
    }
    for _, id in ipairs(uiFiles) do
        Assets.tryLoad("ui", id, "assets/ui/" .. id .. ".png")
    end

    -- Location backgrounds (full-screen scenes for each landmark)
    Assets.images.locations = {}
    if ok then
        for _, lm in ipairs(Data.landmarks) do
            Assets.tryLoad("locations", lm.id, "assets/locations/" .. lm.id .. ".png")
        end
    end

    -- Service icons (facility buildings)
    Assets.images.services = {}
    local serviceIds = { "shop", "shipyard", "fishing", "bank", "warehouse", "moneylender", "general_store" }
    for _, id in ipairs(serviceIds) do
        Assets.tryLoad("services", id, "assets/services/" .. id .. ".png")
    end

    Assets.loaded = true
end

function Assets.tryLoad(category, id, path)
    if love.filesystem.getInfo(path) then
        Assets.images[category] = Assets.images[category] or {}
        Assets.images[category][id] = love.graphics.newImage(path)
    end
end

function Assets.get(category, id)
    return Assets.images[category] and Assets.images[category][id]
end

return Assets
