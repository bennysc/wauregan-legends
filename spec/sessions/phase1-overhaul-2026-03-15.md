# Phase 1 Overhaul — Tradewinds Legends Alignment

**Date:** 2026-03-15
**Session:** phase1-overhaul

## Goal

Overhaul the Love2D game to align with Tradewinds Legends mechanics and improve the art style. The game was a WASD top-down driving/trading game with programmer-art rectangles. It needed to become a port-to-port trading game with combat, deeper economy, and polished procedural visuals.

## What was built

### 10 new files

| File | Purpose |
|------|---------|
| `src/palette.lua` | Warm parchment color theme (golds, burgundy, teal, cream) |
| `src/draw.lua` | Procedural drawing primitives — ornate panels, map terrain (water, trees, hills, roads), ships, HUD elements, combat visuals, compass rose |
| `src/ui.lua` | Full UI layer composing draw primitives into screens (map, combat, shop, shipyard, bank, warehouse, moneylender, general store, fishing, travel) |
| `src/fleet.lua` | Fleet management — up to 10 ships, cannon/cargo tradeoff (5 cargo per cannon), repair, HP tracking |
| `src/travel.lua` | Click-to-travel navigation replacing WASD — random encounters during transit (pirates, storms, loot) |
| `src/combat.lua` | Real-time side-view naval combat — auto-firing cannons, target selection (weakest/strongest/specific), flee mechanic |
| `src/bank.lua` | Deposit/withdraw cash with 2% daily interest |
| `src/warehouse.lua` | Per-landmark cargo storage, expandable capacity, daily upkeep |
| `src/moneylender.lua` | Loans up to 2x net worth, 8% daily interest, game-over on excessive debt |
| `src/contraband.lua` | Rotating illegal goods (every 7 days), confiscation risk at enforcing landmarks, smuggling for 2x profit |

### 6 rewritten files

| File | Changes |
|------|---------|
| `src/data.lua` | 7 ship types (Rowboat to Warship), 15 tiered goods ($5-1150 across 3 tiers), 6 pirate fleet templates, 8 market events, 6 purchasable items, landmark connections graph, expanded services per landmark |
| `src/economy.lua` | Range-based pricing (min/max per good), net worth calculation, tier gating by net worth, contraband price multiplier integration |
| `src/app.lua` | Reduced from 744-line monolith to ~530-line thin orchestrator — delegates drawing to ui.lua, systems to their modules, handles input dispatch for 12 game modes |
| `src/save.lua` | New profile structure (fleet, bank balance, debt, warehouse state, contraband state, items), save version field, v1 migration for old saves |
| `src/fishing.lua` | Lucky Lure item integration (boosts rare fish chance) |
| `main.lua` | Added `love.mousepressed` callback for click-to-travel, changed filter to `linear` for smoother procedural drawing |

### Unchanged files

- `conf.lua` — Window config (1280x720)
- `src/json.lua` — JSON serialization library

## Key gameplay changes

- **Navigation**: No more WASD movement. Player is at a landmark, presses S to Set Sail, selects a connected destination by clicking or pressing a number key. Travel animation plays, random encounter may trigger.
- **Combat**: 30% chance of pirate encounter during travel. Real-time side-view — ships auto-fire cannons on a 2.5s timer. Player commands: 1=target weakest, 2=target strongest, 3-9=target specific, F=flee. Victory awards cash, defeat loses 30% cargo + 20% cash, flee loses 10% cargo.
- **Ships/Fleet**: 7 ship types from free Rowboat (30HP, 12 cargo, 2 cannons) to $120K Warship (300HP, 150 cargo, 20 cannons). Each cannon costs 5 cargo space — fundamental tradeoff between firepower and trading capacity. Fleet up to 10 ships.
- **Economy**: 15 goods in 3 tiers unlocked by net worth ($0, $500, $2000). Prices range from $5 (Bait Tins) to $1150 (Black Powder Kegs). Range-based random pricing with supply/demand modifiers per landmark.
- **Contraband**: 4 goods eligible. Every 7 days, 2 are marked "hot" and 2 landmarks enforce. Entering an enforcing landmark with hot goods: 50% confiscation chance (reduced to 30% with Smuggling Tarp item). Successfully smuggled goods sell at 2x price.
- **Facilities**: Bank (deposit/withdraw, 2% interest), Warehouse (per-landmark storage, expandable), Moneylender (borrow up to 2x net worth, 8% daily interest), General Store (6 items: Smuggling Tarp, Lucky Lure, Radar Detector, Cargo Net, Market Almanac, Repair Kit).
- **Art**: Parchment-style map with procedural terrain (animated water waves, triangular pine trees, rolling hills, dashed roads). Ornate double-line burgundy/gold panel borders with diamond corner ornaments. Warm color palette replacing cold dark rectangles. Zone-specific landmark icons (building, tent, dock, tower). Side-view ship silhouettes in combat.

## Architecture

```
wauregan-legends/
  main.lua              — Entry point, Love2D callbacks
  conf.lua              — Window config
  src/
    app.lua             — Thin orchestrator, input dispatch, game state
    data.lua            — All game data (ships, goods, pirates, landmarks, items, events)
    economy.lua         — Pricing engine, net worth, tier gating
    fleet.lua           — Fleet/ship management
    travel.lua          — Click-to-travel with random encounters
    combat.lua          — Real-time naval combat
    bank.lua            — Bank facility
    warehouse.lua       — Warehouse facility
    moneylender.lua     — Loan facility
    contraband.lua      — Contraband rotation and enforcement
    fishing.lua         — Fishing minigame
    palette.lua         — Color constants
    draw.lua            — Low-level procedural drawing primitives
    ui.lua              — High-level screen rendering
    save.lua            — Save/load with migration
    json.lua            — JSON library (unchanged)
```

## Verification steps

1. `love .` from project root — game starts at menu without errors
2. New Game → land at Wauregan Pizza with facility buttons
3. Press S → travel select shows connected landmarks with numbers
4. Click/press number → travel animation plays → may trigger combat or storm
5. Combat: ships auto-fire, 1/2 changes targeting, F flees, Enter after result
6. Shop: B buys, X sells, prices color-coded green (cheap) / red (expensive)
7. Shipyard: buy ships, equip cannons (C/V), sell ships (X)
8. Bank: 1-4 deposit, 5-8 withdraw various amounts
9. F5 saves, F9 loads — old v1 saves auto-migrate

## Phase 2 candidates

- Quest/story system with NPC dialogues at Town Halls
- More pirate tiers and boss encounters
- Special item effects (Radar Detector warning, Market Almanac price history)
- Multiple playable characters with different starting conditions
- Sound effects and music
- Town Hall intel (pay for market tips)
