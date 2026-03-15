local Data = {}

-- =============================================================================
-- Ships (replace vehicles)
-- Each cannon equipped costs 5 cargo space
-- =============================================================================

Data.CANNON_CARGO_COST = 5
Data.MAX_FLEET_SIZE = 10

Data.ships = {
    rowboat = {
        id = "rowboat",
        name = "Wauregan Rowboat",
        hullHP = 30,
        cargoCapacity = 12,
        maxCannons = 2,
        price = 0,
        description = "Free, slow, and barely seaworthy.",
    },
    canoe = {
        id = "canoe",
        name = "Quinebaug Canoe",
        hullHP = 50,
        cargoCapacity = 20,
        maxCannons = 4,
        price = 200,
        description = "Sturdy enough for the river, if you don't ask too many questions.",
    },
    pontoon = {
        id = "pontoon",
        name = "Lake Pontoon",
        hullHP = 100,
        cargoCapacity = 40,
        maxCannons = 7,
        price = 800,
        description = "Slow but spacious. Party barge meets cargo hauler.",
    },
    lobster_boat = {
        id = "lobster_boat",
        name = "Stonington Lobster Boat",
        hullHP = 150,
        cargoCapacity = 60,
        maxCannons = 10,
        price = 2200,
        description = "Built for work. Smells like it, too.",
    },
    charter = {
        id = "charter",
        name = "Providence Charter Yacht",
        hullHP = 200,
        cargoCapacity = 80,
        maxCannons = 14,
        price = 6000,
        description = "For the trader who made it. Or borrowed heavily.",
    },
    trawler = {
        id = "trawler",
        name = "Block Island Trawler",
        hullHP = 250,
        cargoCapacity = 120,
        maxCannons = 17,
        price = 16000,
        description = "A floating warehouse with teeth.",
    },
    warship = {
        id = "warship",
        name = "Mystic River Warship",
        hullHP = 300,
        cargoCapacity = 150,
        maxCannons = 20,
        price = 40000,
        description = "Legend says it was built in a weekend. Nobody survived to confirm.",
    },
}

-- Special ships (not purchasable)
Data.ships.cat_tank = {
    id = "cat_tank", name = "Cat Tank",
    hullHP = 200, cargoCapacity = 0, maxCannons = 3,
    price = 0, description = "A giant housecat in makeshift armor. Loyal, fearless, enormous.",
    special = true,
}

Data.shipOrder = { "rowboat", "canoe", "pontoon", "lobster_boat", "charter", "trawler", "warship" }

-- =============================================================================
-- Cars (land vehicles)
-- =============================================================================

Data.MAX_GARAGE_SIZE = 10

Data.cars = {
    dirtbike_fb = {
        id = "dirtbike_fb", name = "FB Marketplace Dirtbike",
        hullHP = 25, cargoCapacity = 8, maxCannons = 1,
        price = 300,
        description = "Found on Marketplace. Runs. Probably. No title.",
    },
    mustang_98 = {
        id = "mustang_98", name = "'98 Ford Mustang",
        hullHP = 40, cargoCapacity = 8, maxCannons = 1,
        price = 300, description = "Cheap. Runs on hope and 87 octane.",
    },
    saab_04 = {
        id = "saab_04", name = "'04 Saab 9-3",
        hullHP = 60, cargoCapacity = 15, maxCannons = 2,
        price = 300, description = "Turbo four-banger. Swedish reliability, allegedly.",
    },
    subaru_outback = {
        id = "subaru_outback", name = "Subaru Outback",
        hullHP = 80, cargoCapacity = 25, maxCannons = 3,
        price = 800, description = "All-wheel drive, all-weather excuses.",
    },
    f150 = {
        id = "f150", name = "Ford F-150",
        hullHP = 120, cargoCapacity = 45, maxCannons = 4,
        price = 2200, description = "Bed fits cargo and regret in equal measure.",
    },
    sprinter_van = {
        id = "sprinter_van", name = "Sprinter Van",
        hullHP = 100, cargoCapacity = 80, maxCannons = 2,
        price = 6000, description = "Suspicious but spacious.",
    },
}
-- Special vehicles (not purchasable)
Data.cars.cat_tank = {
    id = "cat_tank", name = "Cat Tank",
    hullHP = 200, cargoCapacity = 0, maxCannons = 3,
    price = 0, description = "A giant housecat in makeshift armor. Loyal, fearless, enormous.",
    special = true,
}

Data.carOrder = { "dirtbike_fb", "mustang_98", "saab_04", "subaru_outback", "f150", "sprinter_van" }

-- =============================================================================
-- Goods (3 tiers, 15 total)
-- =============================================================================

Data.goods = {
    -- Tier 1: available immediately
    { id = "bait_tins", name = "Bait Tins", tier = 1, minPrice = 5, maxPrice = 14, size = 1, contraband = false },
    { id = "tour_brochures", name = "Tour Brochures", tier = 1, minPrice = 7, maxPrice = 20, size = 1, contraband = false },
    { id = "firewood", name = "Firewood Bundles", tier = 1, minPrice = 9, maxPrice = 26, size = 2, contraband = false },
    { id = "pizza_boxes", name = "Pizza Boxes", tier = 1, minPrice = 12, maxPrice = 34, size = 1, contraband = false },
    { id = "dunkin_refreshers", name = "Refresher Crates", tier = 1, minPrice = 16, maxPrice = 48, size = 1, contraband = false },
    { id = "pokemon_cards", name = "Pokemon Cards", tier = 1, minPrice = 8, maxPrice = 22, size = 1, contraband = false },
    -- Tier 2: net worth $500+
    { id = "camp_wood", name = "Camp Timber", tier = 2, minPrice = 32, maxPrice = 90, size = 2, contraband = false },
    { id = "park_merch", name = "Park Merch", tier = 2, minPrice = 40, maxPrice = 115, size = 1, contraband = false },
    { id = "clam_chowder", name = "Chowder Coolers", tier = 2, minPrice = 55, maxPrice = 155, size = 2, contraband = false },
    { id = "vinyls", name = "Yard Sale Vinyls", tier = 2, minPrice = 65, maxPrice = 200, size = 1, contraband = false },
    { id = "lobster_rolls", name = "Lobster Roll Kits", tier = 2, minPrice = 90, maxPrice = 270, size = 2, contraband = false },
    -- Tier 3: net worth $2000+
    { id = "antique_maps", name = "Antique Maps", tier = 3, minPrice = 150, maxPrice = 460, size = 1, contraband = false },
    { id = "craft_spirits", name = "Craft Spirits", tier = 3, minPrice = 220, maxPrice = 650, size = 2, contraband = true },
    { id = "whale_oil", name = "Whale Oil Canisters", tier = 3, minPrice = 300, maxPrice = 900, size = 2, contraband = true },
    { id = "black_powder", name = "Black Powder Kegs", tier = 3, minPrice = 380, maxPrice = 1150, size = 2, contraband = true },
    { id = "casino_chips", name = "Foxwoods Chips", tier = 3, minPrice = 250, maxPrice = 850, size = 1, contraband = true },
}

Data.tierThresholds = {
    [1] = 0,
    [2] = 500,
    [3] = 2000,
}

-- =============================================================================
-- Landmarks
-- =============================================================================

Data.landmarks = {
    {
        id = "wauregan_pizza",
        name = "Wauregan Pizza",
        x = 160, y = 340,
        zone = "town",
        access = "both",
        connections = {
            { id = "halfway_house", route = "land" },
            { id = "dunkin", route = "land" },
            { id = "vagrant_camp", route = "water" },
            { id = "new_london", route = "water" },
        },
        marketProfile = {
            supply = { "pizza_boxes", "firewood", "bait_tins" },
            demand = { "dunkin_refreshers", "tour_brochures", "lobster_rolls" },
        },
        services = { shop = true, shipyard = true, warehouse = true },
        fishTags = { freshwater = true },
        description = "A reliable place to unload things nobody expected to buy with a slice.",
    },
    {
        id = "halfway_house",
        name = "Halfway House",
        x = 370, y = 280,
        zone = "trail",
        access = "land",
        connections = {
            { id = "wauregan_pizza", route = "land" },
            { id = "dunkin", route = "land" },
            { id = "colonial_woods", route = "land" },
        },
        marketProfile = {
            supply = { "vinyls", "firewood", "camp_wood", "pokemon_cards" },
            demand = { "camp_wood", "clam_chowder", "craft_spirits" },
        },
        services = { shop = true, shipyard = true, warehouse = true, moneylender = true, general_store = true },
        fishTags = { freshwater = true },
        description = "Local rumor exchange, resale floor, and questionable logistics hub.",
    },
    {
        id = "dunkin",
        name = "Dunkin Donuts",
        x = 540, y = 380,
        zone = "town",
        access = "land",
        connections = {
            { id = "wauregan_pizza", route = "land" },
            { id = "halfway_house", route = "land" },
            { id = "provi_park", route = "land" },
        },
        marketProfile = {
            supply = { "dunkin_refreshers", "tour_brochures" },
            demand = { "pizza_boxes", "lobster_rolls", "park_merch", "pokemon_cards" },
        },
        services = { shop = true, bank = true },
        fishTags = {},
        description = "Fuel, caffeine, and enough foot traffic to distort any market.",
    },
    {
        id = "colonial_woods",
        name = "Colonial Woods",
        x = 650, y = 200,
        zone = "trail",
        access = "land",
        connections = {
            { id = "halfway_house", route = "land" },
            { id = "provi_park", route = "land" },
        },
        marketProfile = {
            supply = { "camp_wood", "bait_tins", "firewood", "pokemon_cards" },
            demand = { "dunkin_refreshers", "park_merch", "whale_oil" },
        },
        services = { shop = true, fishing = true, warehouse = true, general_store = true },
        fishTags = { freshwater = true },
        description = "A little farther out, a little quieter, and better for hauling timber.",
    },
    {
        id = "provi_park",
        name = "Provi Park",
        x = 920, y = 320,
        zone = "coast",
        access = "both",
        connections = {
            { id = "dunkin", route = "land" },
            { id = "colonial_woods", route = "land" },
            { id = "providence", route = "water" },
        },
        marketProfile = {
            supply = { "park_merch", "tour_brochures", "clam_chowder" },
            demand = { "vinyls", "clam_chowder", "antique_maps" },
        },
        services = { shop = true, fishing = true },
        fishTags = { saltwater = true },
        description = "A destination for merch, crowds, and fish that fight back.",
    },
    {
        id = "providence",
        name = "Providence RI",
        x = 1100, y = 420,
        zone = "city",
        access = "both",
        connections = {
            { id = "provi_park", route = "water" },
            { id = "new_london", route = "water" },
        },
        marketProfile = {
            supply = { "clam_chowder", "lobster_rolls", "antique_maps", "casino_chips" },
            demand = { "camp_wood", "pizza_boxes", "bait_tins", "black_powder", "craft_spirits", "pokemon_cards" },
        },
        services = { shop = true, shipyard = true, fishing = true, bank = true, warehouse = true, moneylender = true, general_store = true },
        fishTags = { saltwater = true },
        description = "The far run: more profit, more risk, more stories nobody will fully believe.",
    },
    {
        id = "new_london",
        name = "New London",
        x = 200, y = 550,
        zone = "city",
        access = "both",
        connections = {
            { id = "wauregan_pizza", route = "water" },
            { id = "providence", route = "water" },
        },
        marketProfile = {
            supply = { "clam_chowder", "lobster_rolls", "antique_maps" },
            demand = { "firewood", "bait_tins", "black_powder" },
        },
        services = { shop = true, shipyard = true, bank = true, fishing = true },
        fishTags = { saltwater = true },
        description = "A port city where the Thames meets the Sound. Navy town, trade hub.",
    },
    {
        id = "vagrant_camp",
        name = "Vagrant Camp",
        x = 120, y = 240,
        zone = "trail",
        access = "water",
        connections = {
            { id = "wauregan_pizza", route = "water" },
        },
        marketProfile = {
            supply = { "bait_tins", "firewood" },
            demand = { "pizza_boxes", "dunkin_refreshers", "vinyls" },
        },
        services = { shop = true, fishing = true, moneylender = true },
        fishTags = { freshwater = true },
        description = "A riverside encampment. They trade in what they find and what they catch.",
    },
}

-- =============================================================================
-- Rest flavor text (shown when ending the day at a location)
-- =============================================================================

Data.restFlavor = {
    wauregan_pizza = {
        "You cuddle up with your brother for warmth on the cold vinyl floors of Wauregan Pizza.",
        "The owner lets you sleep in the back booth if you promise not to touch the ovens.",
        "You doze off to the hum of the pizza cooler, dreaming of mozzarella futures.",
    },
    halfway_house = {
        "Someone lends you a sleeping bag that smells like campfire and regret.",
        "You crash on a couch in the common room. Nobody asks your name, which is how you like it.",
        "You fall asleep to an argument about whether a canoe counts as a vehicle. It does not resolve.",
    },
    dunkin = {
        "You nurse a large iced coffee until the night shift takes pity and lets you stay.",
        "You sleep sitting up in a booth, hat pulled low, looking like every other third-shift regular.",
        "The fluorescent lights never turn off. You've never slept worse. The muffin at dawn almost makes up for it.",
    },
    colonial_woods = {
        "You sleep by the pond at Colonial Woods hoping nobody recognizes you.",
        "The frogs keep you up for an hour, then become the most peaceful sound you've ever heard.",
        "You string a hammock between two oaks and pretend you chose this life on purpose.",
    },
    provi_park = {
        "You settle down for the night at Provi Park after turning down an offer from a lady of the night looking for business.",
        "A park ranger shines a flashlight on you at 2 AM, sighs, and walks away.",
        "You find a bench with a view of the bay and sleep better than you have in weeks.",
    },
    providence = {
        "You rent a room above a bar on Thayer Street. The music stops around 3 AM, which is generous.",
        "A college kid offers you their dorm futon. It smells like ramen and ambition.",
        "You sleep on the docks with one eye open. Providence doesn't sleep, and neither do the rats.",
    },
    new_london = {
        "You find an unlocked submarine museum exhibit and sleep inside a torpedo tube. Cozy.",
        "A Navy guy buys you a drink and lets you crash on his boat. It barely counts as a boat.",
        "You sleep under the boardwalk listening to the Thames lap against the pilings.",
    },
    vagrant_camp = {
        "A friendly vagrant offers to share their tent with you.",
        "You sleep by the river with the vagrants. Someone plays harmonica until midnight. It's not bad.",
        "A stray cat curls up against you. The vagrants say it means you're trustworthy. Or warm.",
    },
}

-- =============================================================================
-- Fish (unchanged)
-- =============================================================================

Data.fish = {
    -- Freshwater
    { id = "bluegill", name = "Bluegill", habitat = "freshwater", rarity = 1.2, difficulty = 0.3, value = 12, behavior = "lazy" },
    { id = "largemouth_bass", name = "Largemouth Bass", habitat = "freshwater", rarity = 1.0, difficulty = 0.45, value = 28, behavior = "lazy" },
    { id = "smallmouth_bass", name = "Smallmouth Bass", habitat = "freshwater", rarity = 0.9, difficulty = 0.5, value = 30, behavior = "steady" },
    { id = "brook_trout", name = "Brook Trout", habitat = "freshwater", rarity = 0.85, difficulty = 0.42, value = 25, behavior = "lazy" },
    { id = "walleye", name = "Walleye", habitat = "freshwater", rarity = 0.65, difficulty = 0.58, value = 45, behavior = "steady" },
    { id = "northern_pike", name = "Northern Pike", habitat = "freshwater", rarity = 0.5, difficulty = 0.62, value = 55, behavior = "darting" },
    -- Saltwater
    { id = "bluefish", name = "Bluefish", habitat = "saltwater", rarity = 1.0, difficulty = 0.48, value = 36, behavior = "steady" },
    { id = "striped_bass", name = "Striped Bass", habitat = "saltwater", rarity = 0.85, difficulty = 0.55, value = 48, migratory = true, behavior = "darting" },
    { id = "tautog", name = "Tautog", habitat = "saltwater", rarity = 0.6, difficulty = 0.63, value = 55, behavior = "darting" },
    { id = "atlantic_bonito", name = "Atlantic Bonito", habitat = "saltwater", rarity = 0.4, difficulty = 0.7, value = 72, behavior = "frantic" },
    { id = "false_albacore", name = "False Albacore", habitat = "saltwater", rarity = 0.25, difficulty = 0.8, value = 95, behavior = "frantic" },
}

-- Per-landmark fish overrides (if set, only these species appear at that landmark)
Data.fishOverrides = {
    colonial_woods = { "bluegill", "largemouth_bass", "smallmouth_bass" },
}

-- Fish sell price multipliers by landmark habitat
-- Fish native to a habitat sell at 1.0x at matching ports, 1.8x at opposite ports
Data.fishPriceMultiplier = {
    freshwater_at_saltwater = 1.6,  -- freshwater fish sold at ocean port
    saltwater_at_freshwater = 1.8,  -- ocean fish sold inland (premium!)
    native = 1.0,                    -- fish sold where it's common
}

-- =============================================================================
-- Market Events
-- =============================================================================

Data.events = {
    {
        id = "pizza_rush",
        name = "Friday Night Rush",
        description = "Wauregan Pizza is paying stupid money for cold brew deliveries.",
        targetLandmark = "wauregan_pizza",
        affectedGoods = { dunkin_refreshers = 1.4, lobster_rolls = 1.25 },
    },
    {
        id = "campfire_weekend",
        name = "Campfire Weekend",
        description = "Colonial Woods suddenly wants every scrap of firewood and chowder nearby.",
        targetLandmark = "colonial_woods",
        affectedGoods = { firewood = 1.45, clam_chowder = 1.3 },
    },
    {
        id = "providence_tourist_spike",
        name = "Tourist Spike",
        description = "Providence and the park are chewing through brochures and merch again.",
        targetLandmark = "providence",
        secondaryLandmark = "provi_park",
        affectedGoods = { tour_brochures = 1.4, park_merch = 1.35 },
    },
    {
        id = "bait_shortage",
        name = "Bait Shortage",
        description = "Half the county forgot fish need bait. Prices are jumping on tins.",
        globalGoods = { bait_tins = 1.3 },
    },
    {
        id = "vinyl_craze",
        name = "Vinyl Craze",
        description = "Some blog declared yard sale vinyls the next big thing. Prices are wild.",
        globalGoods = { vinyls = 1.5 },
    },
    {
        id = "spirits_demand",
        name = "Craft Spirits Boom",
        description = "A new cocktail bar opened somewhere. Craft spirits are moving fast.",
        targetLandmark = "providence",
        affectedGoods = { craft_spirits = 1.45 },
    },
    {
        id = "lobster_season",
        name = "Lobster Season Opens",
        description = "Lobster roll kits are flooding the coast. Inland prices are dropping.",
        targetLandmark = "provi_park",
        secondaryLandmark = "providence",
        affectedGoods = { lobster_rolls = 0.7 },
    },
    {
        id = "antique_fair",
        name = "Antique Fair",
        description = "An antique fair in Providence is driving up map and chip prices.",
        targetLandmark = "providence",
        affectedGoods = { antique_maps = 1.4, casino_chips = 1.3 },
    },
}

-- =============================================================================
-- Pirates (enemy fleet templates)
-- =============================================================================

Data.pirates = {
    {
        id = "river_drifters",
        name = "River Drifters",
        minDay = 1,
        ships = {
            { shipId = "rowboat", cannons = 1, count = 1 },
        },
        cashReward = { 40, 80 },
        damageMultiplier = 0.5,
        description = "A drunk guy in a rowboat waving a stick.",
        taunts = {
            "This is MY river now!",
            "I got a permit! ...somewhere.",
            "Hand over the cargo or I'll splash ya!",
        },
    },
    {
        id = "tollbooth_gang",
        name = "Tollbooth Gang",
        minDay = 2,
        ships = {
            { shipId = "rowboat", cannons = 1, count = 2 },
        },
        cashReward = { 80, 150 },
        damageMultiplier = 0.65,
        description = "A couple of guys with a rope across the river.",
        taunts = {
            "Toll's $50. Or everything you got. Your call.",
            "Nobody passes without paying the toll!",
            "We accept cash, cargo, and fear.",
        },
    },
    {
        id = "river_rats",
        name = "Quinebaug River Rats",
        minDay = 3,
        ships = {
            { shipId = "canoe", cannons = 2, count = 2 },
            { shipId = "rowboat", cannons = 1, count = 1 },
        },
        cashReward = { 200, 400 },
        description = "They know every bend in the river and none of the laws.",
        taunts = {
            "You picked the wrong stretch of river, friend.",
            "The Quinebaug takes what the Quinebaug wants.",
            "We were here first. Well, second. After the fish.",
        },
    },
    {
        id = "providence_smugglers",
        name = "Providence Smugglers",
        minDay = 7,
        ships = {
            { shipId = "pontoon", cannons = 4, count = 1 },
            { shipId = "canoe", cannons = 3, count = 2 },
        },
        cashReward = { 500, 1200 },
        description = "Organized, armed, and surprisingly well-catered.",
        taunts = {
            "Nothing personal. Strictly business.",
            "Our accountant says you owe us... everything.",
            "We brought sandwiches. You won't need any.",
        },
    },
    {
        id = "block_island_raiders",
        name = "Block Island Raiders",
        minDay = 14,
        ships = {
            { shipId = "lobster_boat", cannons = 6, count = 2 },
            { shipId = "pontoon", cannons = 5, count = 1 },
        },
        cashReward = { 1500, 3500 },
        description = "Former fishermen who found a more profitable catch.",
        taunts = {
            "We used to catch lobster. Now we catch traders.",
            "The sea giveth and we taketh away.",
            "Hope you can swim better than your last ship.",
        },
    },
    {
        id = "mystic_marauders",
        name = "Mystic Marauders",
        minDay = 25,
        ships = {
            { shipId = "charter", cannons = 8, count = 1 },
            { shipId = "lobster_boat", cannons = 7, count = 2 },
            { shipId = "canoe", cannons = 3, count = 2 },
        },
        cashReward = { 4000, 9000 },
        description = "A fleet that takes the 'mystic' part a little too seriously.",
        taunts = {
            "The spirits told us you'd be here. And rich.",
            "Mystic isn't just a place. It's a lifestyle.",
            "We've sunk bigger ships than yours before breakfast.",
        },
    },
    {
        id = "new_england_armada",
        name = "New England Armada",
        minDay = 40,
        ships = {
            { shipId = "trawler", cannons = 12, count = 1 },
            { shipId = "charter", cannons = 10, count = 2 },
            { shipId = "lobster_boat", cannons = 8, count = 1 },
        },
        cashReward = { 10000, 25000 },
        description = "They say the admiral has a corner office in Hartford.",
        taunts = {
            "By order of the Armada: surrender or sink.",
            "The admiral sends his regards. And his cannons.",
            "You should've stayed in Wauregan.",
        },
    },
}

-- =============================================================================
-- Travel Events
-- =============================================================================

Data.travelEvents = {
    { id = "safe", name = "Safe Passage", weight = 50, type = "safe",
      description = "Clear skies and calm waters." },
    { id = "pirate_ambush", name = "Ambush!", weight = 30, type = "combat",
      description = "River pirates block your path!" },
    { id = "storm", name = "Nor'easter", weight = 12, type = "storm",
      description = "A nor'easter blows you off course!" },
    { id = "flotsam", name = "Flotsam", weight = 5, type = "loot",
      description = "You find cargo floating in the water.",
      lootCashMin = 20, lootCashMax = 120 },
    { id = "merchant", name = "Passing Merchant", weight = 3, type = "loot",
      description = "A friendly merchant tosses you some surplus goods.",
      lootCashMin = 50, lootCashMax = 200 },
}

-- =============================================================================
-- Bandits (land combat enemies)
-- =============================================================================

Data.bandits = {
    {
        id = "jaywalkers", name = "Jaywalkers", minDay = 1,
        ships = {{ shipId = "dirtbike_fb", cannons = 1, count = 1 }},
        cashReward = { 20, 50 },
        damageMultiplier = 0.45,
        description = "Some kid on a bike who thinks he's tough.",
        taunts = {
            "Nice car. It's mine now.",
            "You got any snacks in there?",
            "I'm not jaywalking, YOU'RE jaywalking!",
        },
    },
    {
        id = "toll_collectors", name = "Toll Collectors", minDay = 2,
        ships = {{ shipId = "mustang_98", cannons = 1, count = 2 }},
        cashReward = { 60, 120 },
        damageMultiplier = 0.65,
        description = "A couple of guys with a chain across the road.",
        taunts = {
            "Road's closed. Permanently. Unless you pay up.",
            "We're basically the DOT. With guns.",
            "E-ZPass ain't accepted here, chief.",
        },
    },
    {
        id = "road_rage", name = "Road Ragers", minDay = 3,
        ships = {{ shipId = "saab_04", cannons = 1, count = 2 },
                 { shipId = "mustang_98", cannons = 1, count = 1 }},
        cashReward = { 150, 350 },
        description = "They learned to drive from action movies.",
        taunts = {
            "YOU CUT ME OFF THREE MILES BACK!",
            "I've been following you since Plainfield!",
            "My Saab is TURBO. Your funeral is SOON.",
        },
    },
    {
        id = "highway_gang", name = "Highway Gang", minDay = 7,
        ships = {{ shipId = "subaru_outback", cannons = 2, count = 2 }},
        cashReward = { 400, 1000 },
        description = "All-wheel drive, all-criminal intent.",
        taunts = {
            "Symmetrical all-wheel crime.",
            "We go off-road to find people like you.",
            "The bumper sticker says 'coexist.' We don't.",
        },
    },
    {
        id = "truck_syndicate", name = "Truck Syndicate", minDay = 14,
        ships = {{ shipId = "f150", cannons = 3, count = 2 },
                 { shipId = "subaru_outback", cannons = 2, count = 1 }},
        cashReward = { 1200, 3000 },
        description = "They own the road. Literally, they bought it at auction.",
        taunts = {
            "Built Ford Tough. You? Not so much.",
            "We got a bed full of guns and bad intentions.",
            "This ain't road rage. This is a business model.",
        },
    },
    {
        id = "van_cartel", name = "Van Cartel", minDay = 25,
        ships = {{ shipId = "sprinter_van", cannons = 2, count = 2 },
                 { shipId = "f150", cannons = 4, count = 2 }},
        cashReward = { 3500, 8000 },
        description = "Suspicious vans, suspicious cargo, suspiciously well-armed.",
        taunts = {
            "The van says 'Free Candy.' It lied.",
            "We've got room in the back. For your stuff.",
            "You've heard of Amazon? We're the off-brand version.",
        },
    },
}

-- =============================================================================
-- Land Travel Events
-- =============================================================================

Data.landTravelEvents = {
    { id = "clear_road", name = "Clear Road", weight = 50, type = "safe",
      description = "Open highway, no trouble." },
    { id = "roadblock", name = "Roadblock!", weight = 30, type = "combat",
      description = "Bandits block the road!" },
    { id = "flat_tire", name = "Flat Tire", weight = 3, type = "storm",
      description = "A flat tire sends you off course!" },
    { id = "roadside_find", name = "Roadside Find", weight = 5, type = "loot",
      description = "You find abandoned cargo on the shoulder.",
      lootCashMin = 20, lootCashMax = 120 },
    { id = "friendly_trucker", name = "Friendly Trucker", weight = 3, type = "loot",
      description = "A trucker tosses you some surplus goods.",
      lootCashMin = 50, lootCashMax = 200 },
}

-- =============================================================================
-- Fish Migration Constants
-- =============================================================================

Data.MIGRATION_START = 15
Data.MIGRATION_END = 45
Data.MIGRATION_CYCLE = 60

-- =============================================================================
-- Items (sold at general stores)
-- =============================================================================

Data.items = {
    {
        id = "smuggling_tarp",
        name = "Smuggling Tarp",
        price = 150,
        description = "Reduces contraband confiscation chance by 40%.",
        stackable = false,
    },
    {
        id = "lucky_lure",
        name = "Lucky Lure",
        price = 80,
        description = "Increases rare fish chance by 25%.",
        stackable = true, maxStack = 3,
    },
    {
        id = "radar_detector",
        name = "Radar Detector",
        price = 200,
        description = "Warns before entering a landmark with contraband enforcement.",
        stackable = false,
    },
    {
        id = "cargo_net",
        name = "Cargo Net",
        price = 120,
        description = "+4 cargo capacity for your fleet.",
        stackable = true, maxStack = 3,
    },
    {
        id = "market_almanac",
        name = "Market Almanac",
        price = 60,
        description = "Shows price trends in the shop.",
        stackable = false,
    },
    {
        id = "penn_ii_x",
        name = "Penn II X",
        price = 250,
        description = "Professional fishing rod. Wider hook zone and faster progress.",
        stackable = false,
    },
    {
        id = "repair_kit",
        name = "Repair Kit",
        price = 40,
        description = "Restores 30 hull HP to one ship.",
        consumable = true, stackable = true, maxStack = 5,
    },
}

-- =============================================================================
-- Constants
-- =============================================================================

Data.startingLandmarkId = "wauregan_pizza"
Data.startingCash = 120
Data.bankInterestRate = 0.02
Data.loanInterestRate = 0.08
Data.loanMaxMultiplier = 2
Data.debtGameOverMultiplier = 5
Data.warehouseUpkeepPerDay = 2
Data.warehouseBaseCapacity = 10
Data.warehouseExpandCost = 200
Data.warehouseExpandAmount = 5
Data.warehouseMaxCapacity = 40
Data.contrabandRotationDays = 7
Data.contrabandHotCount = 2
Data.contrabandEnforcerCount = 2
Data.contrabandBaseConfiscation = 0.50
Data.contrabandTarpReduction = 0.20
Data.contrabandSmuggledMultiplier = 2.0
Data.contrabandNormalMultiplier = 1.3
Data.warehousePurchaseCost = 500
Data.cannonDamage = 8
Data.cannonFireInterval = 2.0
Data.enemyFireInterval = 2.8
Data.combatDefeatCargoLoss = 0.35
Data.combatDefeatCashLoss = 0.25
Data.combatFleeCargoLoss = 0.15

-- =============================================================================
-- Stock System
-- =============================================================================

Data.stockSlots = {
    town = { minGoods = 6, maxGoods = 10 },
    trail = { minGoods = 4, maxGoods = 7 },
    coast = { minGoods = 5, maxGoods = 8 },
    city = { minGoods = 8, maxGoods = 12 },
}

Data.goodBaseStock = {
    [1] = { min = 4, max = 12 },
    [2] = { min = 2, max = 8 },
    [3] = { min = 1, max = 4 },
}

Data.demandDistanceMultiplier = {
    [1] = 1.3,
    [2] = 1.5,
    [3] = 1.7,
}
Data.demandDistanceDefault = 1.9  -- 4+ hops

-- =============================================================================
-- Characters
-- =============================================================================

Data.characters = {
    snivel = {
        id = "snivel", name = "Snivel",
        startingLandmarkId = "halfway_house",
        startingCash = 120,
        startingFleet = {},
        startingGarage = { "mustang_98" },
        startingItems = {},
        maxFleetSize = 10, maxGarageSize = 10,
        description = "Starts at Halfway House with a beat-up Mustang.",
        passive = "Carrying Dunkin Refreshers boosts damage, cargo, and fishing.",
    },
    dil = {
        id = "dil", name = "Dil",
        startingLandmarkId = "colonial_woods",
        startingCash = 0,
        startingFleet = {},
        startingGarage = { "saab_04" },
        startingItems = {},
        startingInventory = { pokemon_cards = 7 },
        maxFleetSize = 10, maxGarageSize = 10,
        description = "Starts at Colonial Woods with a Saab 9-3 and a stack of Pokemon Cards.",
        passive = "Discount on Dunkin Refreshers. Sells Pokemon Cards at a premium.",
    },
    downzee = {
        id = "downzee", name = "Downzee",
        startingLandmarkId = "vagrant_camp",
        startingCash = 60,
        startingFleet = {},
        startingGarage = {},
        startingItems = { penn_ii_x = 1 },
        maxFleetSize = 10, maxGarageSize = 10,
        canTraverseAll = true,
        hasCatTank = true,
        description = "Starts barefoot at Vagrant Camp with a Penn II X rod and his Cat Tank.",
        passive = "Traverses any route. Cat Tank fights in combat. Lower cargo. Expert fisher.",
    },
    jimmy = {
        id = "jimmy", name = "Jimmy",
        startingLandmarkId = "wauregan_pizza",
        startingCash = 100,
        startingFleet = {},
        startingGarage = { "dirtbike_fb" },
        startingItems = {},
        startingWarehouse = "wauregan_pizza",
        maxFleetSize = 10, maxGarageSize = 10,
        description = "Starts with an FB Marketplace Dirtbike and a warehouse.",
        passive = "Faster land travel. Starts with a warehouse at Wauregan Pizza.",
    },
}
Data.characterOrder = { "snivel", "dil", "downzee", "jimmy" }

-- =============================================================================
-- NPCs (service vendors)
-- =============================================================================

Data.npcs = {
    dils_mom = {
        id = "dils_mom", name = "Dil's Mom",
        description = "Nice middle-aged lady. Always finding hot pockets under her rugs.",
        greeting = "Welcome, dear. Don't touch anything with sticky fingers.",
    },
    sam = {
        id = "sam", name = "Sam",
        description = "A massive man from Indiana. Qualtrics professional by day.",
        greeting = "She's a beaut. Runs great.",
    },
    non_evil_damien = {
        id = "non_evil_damien", name = "Non-Evil Damien",
        description = "A nice guy with lots of guns. Picks up bodies for the morgue.",
        greeting = "Your money's safe. I got seventeen firearms that say so.",
    },
    old_walt = {
        id = "old_walt", name = "Old Walt",
        description = "Ancient fisherman. Smells like bait.",
        greeting = "The fish are biting. Or maybe they're not.",
    },
    big_terry = {
        id = "big_terry", name = "Big Terry",
        description = "Quiet giant. Former Tetris champion.",
        greeting = "I can fit that. I can fit anything.",
    },
    cousin_vito = {
        id = "cousin_vito", name = "Cousin Vito",
        description = "Claims to be everyone's cousin.",
        greeting = "You're practically family. Interest starts tomorrow.",
    },
    surge = {
        id = "surge", name = "Surge",
        description = "Large blond chef. Unsolicited diet advice included.",
        greeting = "You know what that does to your gut biome?",
    },
    lucky_pete = {
        id = "lucky_pete", name = "Lucky Pete",
        description = "A wiry old gambler who runs the docks on the side.",
        greeting = "Need a boat? I won three in poker last week.",
    },
    mama_rosa = {
        id = "mama_rosa", name = "Mama Rosa",
        description = "Tough old Italian lady who runs the Providence waterfront.",
        greeting = "You buy, you sell, you don't waste my time.",
    },
    skinny_mike = {
        id = "skinny_mike", name = "Skinny Mike",
        description = "Suspiciously thin man who always has what you need.",
        greeting = "I got a guy. I always got a guy.",
    },
    captain_meg = {
        id = "captain_meg", name = "Captain Meg",
        description = "Retired coast guard. Now rents dock space.",
        greeting = "Tie her up proper or I'll charge you double.",
    },
    river_joe = {
        id = "river_joe", name = "River Joe",
        description = "Lives on his boat. Fishes every day. Never catches much.",
        greeting = "Quiet day on the river. Perfect for fishing.",
    },
    two_ton_tony = {
        id = "two_ton_tony", name = "Two-Ton Tony",
        description = "Runs the Providence warehouse district with an iron fist.",
        greeting = "Everything's inventoried. Everything.",
    },
    dollar_dan = {
        id = "dollar_dan", name = "Dollar Dan",
        description = "Lends money from a folding table. Surprisingly fair.",
        greeting = "How much you need? I trust you. Mostly.",
    },
    trader_jane = {
        id = "trader_jane", name = "Trader Jane",
        description = "Former Wall Street analyst. Now sells bait and brochures.",
        greeting = "The market's volatile today. Buy low.",
    },
}

-- Per-location NPC assignments: { landmarkId = { service = npcId } }
Data.npcAssignments = {
    wauregan_pizza = {
        shop = "dils_mom",
        shipyard = "sam",
        warehouse = "big_terry",
    },
    halfway_house = {
        shop = "skinny_mike",
        shipyard = "lucky_pete",
        warehouse = "big_terry",
        moneylender = "cousin_vito",
        general_store = "surge",
    },
    dunkin = {
        shop = "dils_mom",
        bank = "non_evil_damien",
    },
    colonial_woods = {
        shop = "trader_jane",
        fishing = "old_walt",
        warehouse = "big_terry",
        general_store = "surge",
    },
    provi_park = {
        shop = "trader_jane",
        fishing = "river_joe",
    },
    providence = {
        shop = "mama_rosa",
        shipyard = "captain_meg",
        fishing = "old_walt",
        bank = "non_evil_damien",
        warehouse = "two_ton_tony",
        moneylender = "cousin_vito",
        general_store = "skinny_mike",
    },
    new_london = {
        shop = "mama_rosa",
        shipyard = "captain_meg",
        bank = "dollar_dan",
        fishing = "old_walt",
    },
    vagrant_camp = {
        shop = "skinny_mike",
        fishing = "river_joe",
        moneylender = "dollar_dan",
    },
}

return Data
