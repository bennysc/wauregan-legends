# Combat Rebalance + Fishing Overhaul — 2026-03-15

## What Changed

### Combat Rebalance (src/data.lua, src/travel.lua, src/combat.lua)

1. **New weaker enemy tiers**: Added "River Drifters" (pirate, 1 rowboat/1 cannon, 0.6x damage) and "Jaywalkers" (bandit, 1 dirtbike/0 cannons, 0.6x damage) as tier-0 enemies at minDay 1.

2. **Bumped existing early enemies**: Tollbooth Gang → minDay 2, damageMultiplier 0.8. Toll Collectors → minDay 2, damageMultiplier 0.8.

3. **Weighted enemy selection**: Replaced flat-random `pickPirateForDay`/`pickBanditForDay` with weighted selection favoring enemies whose minDay is close to current day. Weight formula: `max(1, 10 - (day - enemy.minDay) / 3)`.

4. **Scaled encounter rate**: Combat event weight now scales from 12 at day 1 to 30 at day 10+, reducing early-game encounter rate from ~30% to ~15%.

5. **Enemy damage multiplier**: Enemy fire damage now multiplied by template's `damageMultiplier` (defaults to 1.0). River Drifters/Jaywalkers deal 60%, Tollbooth/Toll Collectors deal 80%.

6. **Scaled defeat penalties**: Cargo/cash loss on defeat scaled by `min(1.0, 0.3 + day * 0.05)`. Day 1 loses ~35% of normal penalties; day 14+ full penalties.

### Fishing Overhaul (src/fishing.lua, src/app.lua, main.lua, src/ui.lua)

1. **Two-phase system**: Replaced bouncing-marker QTE with Stardew Valley-style cast-and-reel.
   - **Cast phase**: Power meter bounces 0→1→0, press Space to lock. Sweet spot 0.6–0.8 gives 50% starting progress.
   - **Reel phase**: Fish moves on vertical bar with behavior-based AI. Hold Space to reel up (0.8/sec), release to drift down (0.4/sec). Progress fills when fish is in reel zone, drains when outside. Win at 1.0, lose at 0.

2. **Fish behaviors** (src/data.lua): Added `behavior` field to all fish:
   - lazy (Brook Trout, Largemouth Bass): Slow sine wave
   - steady (Smallmouth Bass, Bluefish, Walleye): Medium sine wave with slight randomness
   - darting (Striped Bass, Northern Pike, Tautog): Slow movement with sudden darts every 2-4s
   - frantic (Atlantic Bonito, False Albacore): Fast, erratic, frequent direction changes

3. **Item bonuses preserved**: Penn II X gives +0.04 reel zone size and +0.03/sec fill rate. Snivel refreshers give +0.01/sec fill rate per crate. Lucky Lure unchanged.

4. **Input wiring**: Added `love.keyreleased` → `app:keyreleased` for Space release detection in reel phase. Updated `handleFishingInput` for two-phase handling.

5. **UI rewrite**: Cast phase shows horizontal power meter with green sweet spot. Reel phase shows vertical water column with fish marker, green reel zone, and horizontal progress bar.

## Files Modified
- `src/data.lua` — New enemies, damageMultiplier, minDay bumps, fish behaviors
- `src/travel.lua` — Weighted enemy selection, encounter rate scaling
- `src/combat.lua` — damageMultiplier application, defeat penalty scaling
- `src/fishing.lua` — Complete rewrite: two-phase cast+reel system
- `src/app.lua` — Updated fishing input handling, added keyreleased
- `main.lua` — Wired love.keyreleased
- `src/ui.lua` — Rewrote drawFishing for cast + reel visual layout
- `test/main.lua` — Updated bandit/pirate counts, added combat rebalance and fishing overhaul tests

## Test Results
- All unit tests pass (`love test/`)
- Boot smoke test passes (`love test_boot/`)
