# Session: Clickable UI + Art Asset Pipeline — 2026-03-15

## What Changed

### Part 1: Clickable UI (New Module + Integration)

**New file: `src/input.lua`**
- Button registry system: `registerButton(id, x, y, w, h, callback)`
- Hover tracking: `updateHover(mx, my)` checks mouse against all registered buttons
- Click dispatch: `handleClick(x, y)` fires matching callback
- `isHovered(id)` query for draw code
- `beginFrame()` clears button list each frame

**Modified: `src/draw.lua`**
- `Draw.button()` now accepts optional 8th param `hovered` for hover state rendering (brighter bg, gold border)
- New `Draw.buttonClickable(id, x, y, w, h, text, selected, font, callback)` — draws button + registers click target
- `Draw.ship()` gains optional 6th param `shipId` for sprite-first rendering with procedural fallback
- `Draw.landmarkIcon()` gains optional 7th param `landmarkId` for sprite rendering

**Modified: `src/ui.lua`**
- Every screen now registers clickable regions via `Draw.buttonClickable()` or `Input.registerButton()`
- Screens updated: Menu, Landmark, TravelSelect, Shop, Shipyard, Combat, Bank, Warehouse, Moneylender, General Store, Fishing, Overlay, Travel Event
- Shop rows clickable to select items; Buy/Sell/Back buttons added
- Shipyard has tab toggle buttons, clickable ship rows, and action buttons (Buy/Sell/Add Cannon/Remove Cannon)
- Combat enemies clickable for targeting; command bar has clickable buttons
- Bank deposit/withdraw amounts are clickable
- Warehouse has per-item Retrieve/Store buttons
- All panels have Back buttons
- Overlay and travel events have clickable Continue buttons

**Modified: `src/app.lua`**
- `App:draw()` calls `Input.beginFrame()` at start and `Input.updateHover()` at end
- `App:mousepressed()` now dispatches to `Input.handleClick()` for all modes
- New `App:mousemoved()` updates hover state
- All keyboard handlers preserved as fallback

**Modified: `main.lua`**
- Added `love.mousemoved()` callback
- Added `Assets.load()` call in `love.load()`

### Part 2: Art Asset Pipeline

**New file: `src/assets.lua`**
- `Assets.load()` scans all asset categories using Data module IDs
- `Assets.tryLoad(category, id, path)` — loads PNG if file exists, silently skips if not
- `Assets.get(category, id)` — returns image or nil
- Categories: ships, landmarks, map, ui, icons, items, goods, combat, portraits

**New directory: `assets/`**
- Created full directory structure: ships/, landmarks/, map/, ui/, icons/, items/, goods/, combat/, portraits/
- All directories empty — game runs identically without assets (procedural fallback)
- Drop any PNG matching the expected filename and it renders automatically

## Key Decisions

1. **Draw-time registration**: Buttons are registered where they're drawn, avoiding duplicated position math between draw and input code
2. **Sprite-first with fallback**: Every draw function checks for a sprite asset first, falls back to existing procedural rendering if not found
3. **Keyboard preserved**: All keyboard shortcuts continue working alongside mouse clicks
4. **No forced sprite requirement**: The game is fully playable with zero asset files

## Follow-up Work

- Generate actual sprite assets (can be done externally and dropped into `assets/`)
- Hand cursor icon when hovering clickable elements (currently just visual highlight)
- Double-click to buy/sell in shop
- Mouse wheel scrolling for long lists (shop goods, fleet)
