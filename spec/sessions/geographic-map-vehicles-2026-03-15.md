# Session: Geographic Map, Land/Water Transport, New Landmarks & Fish

**Date:** 2026-03-15

## What Changed

### Data Layer (`src/data.lua`)
- Added `Data.cars` table with 5 car types: '98 Mustang (free), Saab 9-3, Subaru Outback, F-150, Sprinter Van
- Added `Data.carOrder` and `Data.MAX_GARAGE_SIZE = 10`
- Renamed `dunkin_cold_brew` → `dunkin_refreshers` (name: "Refresher Crates")
- Added `access` field to all landmarks ("land", "water", or "both")
- Converted connections from simple string IDs to typed format: `{ id = "...", route = "land"|"water"|"both" }`
- Added 2 new landmarks: **New London** (city, both access, shipyard+bank+fishing) and **Vagrant Camp** (trail, water-only, fishing+moneylender)
- Updated all landmark coordinates to geographic spec
- Added `Data.bandits` (5 tiers of land combat enemies using car IDs)
- Added `Data.landTravelEvents` (land-themed mirror of water travel events)
- Added `migratory = true` to striped bass
- Added migration constants: `MIGRATION_START=15`, `MIGRATION_END=45`, `MIGRATION_CYCLE=60`

### Fleet Module (`src/fleet.lua`)
- Added `Fleet.getVehicleTemplate(vehicleId)` — looks up ships then cars
- Added `Fleet.isCarId(vehicleId)` — checks if ID is a car
- Added `Fleet.newPlayerGarage()` — returns starter '98 Mustang
- Replaced all `Data.ships[ship.shipId]` with `Fleet.getVehicleTemplate(ship.shipId)`
- Parameterized `addShip` with optional `maxSize` parameter

### Save System (`src/save.lua`)
- Bumped to saveVersion 3
- Added `Save.migrateV2(data)`: adds garage, renames dunkin_cold_brew in inventory/warehouses
- Migration chain: v1→v2→v3

### Fishing (`src/fishing.lua`)
- Migratory fish (striped bass) now appear in freshwater pools during migration window (days 15-45 of each 60-day cycle)

### Travel System (`src/travel.lua`)
- `getConnections` handles typed connections, attaches `_route` field
- Added `canTraverse(app, route)` — checks player has appropriate vehicles
- Added `pickRouteType(app, route)` — auto-picks for "both" routes based on fleet firepower
- `begin()` now accepts routeType, selects correct event table (land vs water)
- Added `pickBanditForDay()` for land combat encounters
- Storm redirect respects route type

### Combat System (`src/combat.lua`)
- `begin()` selects player fleet based on routeType (garage for land, fleet for water)
- Stores `routeType` and `labels` on combat state
- `resolveResult()` repairs the correct fleet (the one that was in combat)

### App Orchestrator (`src/app.lua`)
- Player now starts with garage via `Fleet.newPlayerGarage()`
- `getCargoMax()` includes both fleet and garage capacity
- `startTravel()` passes routeType
- Added `shipyardCategory` state ("boats" or "cars")
- Added helper methods: `getShipyardFleet()`, `getShipyardOrder()`, `getShipyardMaxSize()`
- Shipyard input fully supports dual categories with Q to toggle
- Repair handles both fleets
- Travel select blocks unreachable destinations

### Economy (`src/economy.lua`)
- `getNetWorth` includes 50% of purchase price for all ships and cars

### Drawing (`src/draw.lua`)
- Added `Draw.car()` — procedural car (body, roof, wheels, damage smoke) with sprite fallback
- Added `Draw.river()`, `Draw.lake()`, `Draw.coastline()`, `Draw.stateBorder()` for geographic terrain
- Added `Draw.combatRoad()` for land combat background

### UI (`src/ui.lua`)
- Map rewritten with geographic features: Quinebaug River, Moosup River, Scituate Reservoir, Narragansett Bay, CT/RI border, Long Island Sound coast
- Sprite background support (`assets/map/background.png`)
- Water routes drawn as thin blue lines
- Shipyard has dual-category tabs (Boats/Cars), contextual weapon labels (Cannons/Guns)
- Title adapts: "Dock", "Garage", or "Dock & Garage"
- Travel select shows route type indicators, dims unreachable destinations
- Combat renders cars+road for land, ships+water for water
- HUD shows "Fleet: X boats | Garage: Y cars" and combined cargo
- Landmark panel travel button: "Set Sail" / "Hit the Road" / "Travel"

### Assets (`src/assets.lua`)
- Added `cars` category loading from `assets/cars/`
- Created empty `assets/cars/` directory
- Updated category indices for new cars entry
- Portraits now include bandit portraits

## Key Decisions
- `shipId` field name kept for cars (avoids massive refactor)
- "Both" routes auto-pick vehicle type based on fleet firepower comparison
- Combined cargo across all vehicles
- Car weapons called "Guns" in UI (internal field stays `cannons`)
- All procedural drawing, no PNG files required

## Follow-up Work
- Test the game end-to-end with `love .`
- Consider adding car-specific items to general store
- May want to add more connection routes as gameplay is tested
- Geographic map could benefit from actual sprite background art
