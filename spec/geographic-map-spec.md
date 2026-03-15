# Geographic Map Spec: Eastern CT to Providence RI

## Real-World Geography

The game covers a ~35 mile corridor from Wauregan (a village in Plainfield, CT on the Quinebaug River) east to Providence, RI. The real landscape includes:

- **Quinebaug River** — runs north-south through Wauregan/Plainfield, feeds into the Shetucket→Thames system
- **Moosup River** — tributary joining the Quinebaug near Plainfield
- **Pachaug State Forest** — large wooded area between Voluntown and Sterling
- **Wood River / Pawcatuck watershed** — crosses the CT/RI border in Sterling/Hopkinton
- **Scituate Reservoir** — large body of water west of Providence
- **Narragansett Bay** — the major coastal feature, Providence sits at its head

Route 14 ("Plainfield Pike") is the historic road from Plainfield through Sterling, crossing into RI through Foster and Scituate to Providence.

## Map Canvas

Same 1280×720 window, map area: `mapX=30, mapY=45, mapW=1220, mapH=630`

Orientation: **West on left, East on right**. The Quinebaug River valley (Wauregan) is on the left; Providence and Narragansett Bay are on the right.

## Revised Landmark Positions

Positions approximate real geography scaled to the 1220×630 canvas. West-to-east flow, with north/south variation matching actual terrain.

```
ID                 Name                  Zone     X      Y     Real Location
─────────────────────────────────────────────────────────────────────────────
wauregan_pizza     Wauregan Pizza        town     160    340   Wauregan village, on Quinebaug River
halfway_house      Halfway House         trail    370    280   Sterling Hill area, Route 14A
dunkin             Dunkin Donuts         town     540    380   Moosup/Central Village area
colonial_woods     Colonial Woods        trail    650    200   Pachaug State Forest
provi_park         Provi Park            coast    920    320   Scituate / reservoir area
providence         Providence RI         city     1100   420   Head of Narragansett Bay
```

### Connection Graph (unchanged)

```
wauregan_pizza ──── halfway_house ──── colonial_woods
      │                   │                   │
      └──── dunkin ───────┘                   │
               │                              │
               └───── provi_park ─────────────┘
                          │
                     providence
```

## Terrain Features

### Water Bodies

| Feature | Type | Canvas Region | Notes |
|---------|------|---------------|-------|
| Quinebaug River | River (vertical) | x=130-145, y=180→520 | Runs N-S past Wauregan, brown-blue |
| Moosup River | River (horizontal) | x=145→420, y=310→340 | Tributary, joins Quinebaug near Dunkin |
| Wood River | Stream | x=500→620, y=200→300 | Smaller stream through forest |
| Scituate Reservoir | Lake | x=840-960, y=240→370 | Large body, Provi Park sits on its shore |
| Narragansett Bay | Bay/ocean | x=1050→1250, y=300→675 | Opens to the southeast, Providence at its head |

Rivers should be drawn with `Draw.water()` style but narrower (8-15px wide), with gentle curves using polylines. The Scituate Reservoir is a larger fill shape. Narragansett Bay fills the bottom-right with coastline.

### Forest / Woods

| Feature | Canvas Region | Notes |
|---------|---------------|-------|
| Pachaug State Forest | x=550-750, y=120-300 | Large forest block, Colonial Woods is inside |
| River valley woods | x=100-200, y=200-460 | Scattered trees along Quinebaug |
| Western hills | x=250-450, y=160-260 | Light forest around Sterling/Halfway House |

### Hills / Elevation

| Feature | Canvas Region | Notes |
|---------|---------------|-------|
| Quinebaug ridge | x=180-280, y=200-400 | Rolling hills east of the river valley |
| Sterling uplands | x=350-500, y=180-300 | Higher terrain in Sterling/Voluntown |
| Scituate hills | x=750-900, y=180-300 | Hilly terrain west of reservoir |

### Roads

The main trade route follows Route 14 roughly west-to-east:

```lua
-- Main Route 14 corridor
Draw.road({
    160, 340,   -- Wauregan
    265, 310,   -- bend
    370, 280,   -- Halfway House
    455, 330,   -- midpoint
    540, 380,   -- Dunkin
    730, 350,   -- through hills
    920, 320,   -- Provi Park
    1010, 370,  -- approach
    1100, 420,  -- Providence
})

-- Northern forest trail
Draw.road({
    370, 280,   -- Halfway House
    510, 240,   -- fork north
    650, 200,   -- Colonial Woods
})

-- Forest-to-coast connector
Draw.road({
    650, 200,   -- Colonial Woods
    785, 260,   -- through hills
    920, 320,   -- Provi Park
})
```

### Coastline

Narragansett Bay is the dominant southeast feature. Draw a curved coastline:

```lua
-- Coastline polyline (fill water east/south of this line)
local coastline = {
    1250, 280,    -- north edge (off-screen-ish)
    1140, 310,    -- coast starts
    1080, 380,    -- curves around Providence
    1100, 450,    -- south of Providence
    1150, 520,    -- bay widens
    1250, 560,    -- exits southeast
}
```

Providence sits just west of this coastline at the bay's head.

### State Border

A dashed line running roughly north-south around x=480-500 marks the CT/RI border.

```lua
-- CT/RI border (dashed line)
-- Runs from top to bottom of map, slightly curved
local border = {
    490, 45,      -- top
    485, 200,
    495, 400,
    500, 675,     -- bottom
}
```

Draw as a thin dashed line with subtle color (burgundy, 0.3 alpha). Label "CONNECTICUT" on left, "RHODE ISLAND" on right, in small italic text.

## New Draw Functions Needed

### `Draw.river(points, width, time)`
Like `Draw.road()` but with water colors and optional wave animation. Narrower than ocean water.

### `Draw.lake(x, y, w, h, time)`
Filled water body with rounded/organic shape. Reuse wave animation from `Draw.water()`.

### `Draw.coastline(points, time)`
Fills everything east/south of the polyline with water. Draws a shore line with gentle wave texture.

### `Draw.stateBorder(points)`
Thin dashed line in muted color with state name labels.

## Map Background Approach

Two rendering paths:

### Path A: Procedural (default, no assets)
Extend current `UI.drawMap()` with the new terrain features above. More draw calls but no external files needed. This is what ships with the code.

### Path B: Sprite background (`assets/map/background.png`)
A single 1280×720 pre-rendered parchment map with all terrain baked in. When present, replaces the procedural background entirely. Landmark icons and roads still drawn on top.

The hybrid approach: if `assets/map/background.png` exists, draw it and skip procedural terrain. Otherwise, draw procedural terrain. Landmarks, roads, and interactive elements always draw on top.

## Data Changes Required

### `src/data.lua` landmark coordinate updates:

```lua
Data.landmarks = {
    { id = "wauregan_pizza",  x = 160, y = 340, ... },
    { id = "halfway_house",   x = 370, y = 280, ... },
    { id = "dunkin",          x = 540, y = 380, ... },
    { id = "colonial_woods",  x = 650, y = 200, ... },
    { id = "provi_park",      x = 920, y = 320, ... },
    { id = "providence",      x = 1100, y = 420, ... },
}
```

### `src/ui.lua` drawMap terrain updates:

Replace the current generic terrain calls with geographically placed features (see Terrain Features above).

## Future Landmark Expansion

Geographic accuracy opens room for more stops:

| Potential Landmark | Location | Zone | X | Y | Flavor |
|---|---|---|---|---|---|
| Sterling General | Sterling center | trail | 420, 230 | Forest/farm supply |
| Voluntown Camp | Voluntown | trail | 580, 300 | State forest camping |
| Hopkinton Dock | Hopkinton, RI | coast | 700, 400 | Wood River access |
| Exeter Farm | Exeter, RI | trail | 800, 250 | Rural farm stand |
| Mystic Wharf | Mystic, CT | coast | 300, 520 | South of main route, coastal |
| New London | New London, CT | city | 200, 550 | Thames River port |

These would require new connections and market profiles but the system supports arbitrary expansion.

## Implementation Steps

1. Add `Draw.river()`, `Draw.lake()`, `Draw.coastline()`, `Draw.stateBorder()` to `src/draw.lua`
2. Update landmark coordinates in `src/data.lua`
3. Rewrite `UI.drawMap()` terrain section with geographic features
4. Update road polylines to match new landmark positions
5. Add sprite-background check: if `assets/map/background.png` exists, use it instead of procedural
6. Adjust any hardcoded panel positions if needed (landmark panel, travel panel)
