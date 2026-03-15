# Character Select System - 2026-03-15

## What Changed

### New Data
- **Pokemon Cards** good (tier 1, supply at Halfway House & Colonial Woods, demand at Providence & Dunkin)
- **FB Marketplace Dirtbike** car (cheapest vehicle, 25 HP, 5 cargo, 0 cannons, free)
- **Penn II X** item (fishing rod, $250, wider hook zone +0.06, faster progress 0.28 vs 0.22)
- **4 Characters** with unique starting conditions and passives: Snivel, Dil, Downzee, Jimmy

### Character Select Screen
- New `character_select` mode between Menu and New Game
- 4-panel layout showing name, description, starting conditions, and passive ability
- Arrow keys to cycle, Enter to confirm, Escape to go back

### Character Mechanics
- **Snivel**: Refresher crates boost combat damage (+5%/crate), cargo capacity (+2/crate), fishing progress (+0.02/crate)
- **Dil**: 20% discount buying Dunkin Refreshers, 50% markup selling Pokemon Cards
- **Downzee**: Traverses any route (even without vehicles), base cargo 6 when barefoot with -4 penalty, starts with Penn II X
- **Jimmy**: 40% faster land travel (0.9s vs 1.5s), max fleet/garage size 14 (vs 10)

### Save System
- Save version bumped to 4
- `newProfile` accepts `characterId` parameter, builds fleet/garage/items from character data
- `migrateV3` adds `characterId = "snivel"` to legacy saves

### Files Modified
- `src/data.lua` - Characters, pokemon cards, dirtbike, Penn II X, market profiles
- `src/save.lua` - Character-aware newProfile, v4 migration
- `src/app.lua` - Character select mode, cargo/shipyard hooks, Dil buy/sell hooks
- `src/ui.lua` - Character select screen drawing
- `src/travel.lua` - Downzee traverse bypass, Jimmy speed bonus
- `src/combat.lua` - Snivel refresher damage buff
- `src/fishing.lua` - Penn II X zone/progress boost, Snivel fishing bonus
- `test/main.lua` - 25 new character tests
- `test_boot/main.lua` - Updated for Snivel as default character

## Key Decisions
- Default character is Snivel (legacy saves migrate to Snivel)
- Downzee's cargo penalty uses `max(4, total - 4)` to guarantee minimum 4 cargo
- Penn II X is a general item anyone can buy, but only Downzee starts with it
- Jimmy's fleet/garage max (14) is read from character data, not hardcoded

## Follow-up
- Character portraits/art for the select screen
- Balance tuning for character passives after playtesting
