# Wauregan Legends

A Love2D port-to-port trading game inspired by Tradewinds Legends, set in Connecticut.

## Project Structure

- `main.lua` — Love2D entry point
- `conf.lua` — Window configuration (1280x720)
- `src/app.lua` — Game orchestrator (input dispatch, state management)
- `src/data.lua` — All game data (ships, goods, pirates, landmarks, items, events)
- `src/ui.lua` — Screen rendering (delegates to draw.lua)
- `src/draw.lua` — Procedural drawing primitives (panels, terrain, ships)
- `src/palette.lua` — Color constants
- `src/economy.lua` — Pricing, net worth, tier gating
- `src/fleet.lua` — Ship/fleet management
- `src/travel.lua` — Click-to-travel navigation
- `src/combat.lua` — Real-time naval combat
- `src/bank.lua`, `warehouse.lua`, `moneylender.lua`, `contraband.lua` — Facility systems
- `src/fishing.lua` — Fishing minigame
- `src/save.lua` — Save/load with version migration
- `src/json.lua` — JSON library

## Running

```
love .
```

## Testing

Tests run through Love2D's console mode (`lovec.exe`) using the `lust` framework (`lib/lust.lua`).

```
love test/         # Unit tests (data, fleet, travel, save, economy, fishing, combat)
love test_boot/    # Smoke test (full game initialization)
```

### Rules

- **Run tests after every change.** After modifying any `src/` file, run `love test/` and verify all tests pass before considering the work done.
- **Add tests for new features.** Any new gameplay mechanic, data structure, system, or migration must have corresponding tests in `test/main.lua`.
- **Fix broken tests immediately.** If a change breaks existing tests, fix the tests or the code before moving on — never leave tests failing.
- **Test files live in `test/main.lua`.** Add new `describe`/`it` blocks to the existing file rather than creating separate test files.
- **Tests must not require graphics.** Tests run in a minimal Love2D window (1x1px, most modules disabled). Test logic and data, not rendering.

## Art Style

Multi-model pipeline via claude-imagine MCP (ComfyUI backend). All assets generated at 512x512, background-removed, trimmed, then fit to 256x256 with Lanczos scaling.

| Asset Type | Model | LoRA | Style |
|---|---|---|---|
| Landmarks | `mscenemix_v11` | `mpixel@0.4` | Isometric landscape dioramas |
| Ships, Cars | `mscenemix_v11` | `mpixel@0.4` | Isolated vehicles, no dock/pedestal |
| Icons, Items, Goods | `gameiconinstitute_v4xl` | `mpixel@0.4` | Isolated objects, no scene/room |
| Portraits (enemies) | `superponyxlpixelartv2_v20` | none | Pixel art bust portraits |
| Portraits (players) | `superponyxlpixelartv2_v20` | none | Pixel art full-body characters |
| Fish (photorealistic) | `wildlifex_animals` | none | Studio photo, black bg for light fish |
| Fish (fallback) | `flashbackxl_v10flashbackalpha` | none | Scientific illustration, green bg |

- **Format:** 256x256 PNG with transparent background
- **Post-processing:** Background removal (flood-fill or global white threshold), trim transparent edges, fit to 256x256
- **Key lesson:** mscenemix generates dioramas for everything; use gameiconinstitute for isolated small objects
- **Fish lesson:** wildlifex produces great fish but always adds water scenes; use black bg to avoid silver-belly blending. For stubborn fish (pike, albacore), use flashbackxl scientific illustration style with green bg
- Assets are displayed at small sizes in-game (36px landmarks, 40px ships) — favor silhouette readability over fine detail

## Session Summaries

After completing a work session, save a summary to `spec/sessions/<session-name>-<YYYY-MM-DD>.md` documenting what was changed, why, key decisions made, and any follow-up work identified. This helps maintain continuity across sessions.
