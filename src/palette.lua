local Palette = {}

-- Parchment / paper
Palette.parchment     = { 0.92, 0.85, 0.72 }
Palette.parchmentDark = { 0.78, 0.70, 0.56 }
Palette.cream         = { 0.96, 0.93, 0.85 }
Palette.skyWash       = { 0.82, 0.78, 0.68 }

-- Text
Palette.ink           = { 0.18, 0.12, 0.08 }
Palette.inkLight      = { 0.42, 0.34, 0.26 }

-- Accents
Palette.gold          = { 0.85, 0.68, 0.22 }
Palette.goldBright    = { 0.95, 0.80, 0.30 }
Palette.burgundy      = { 0.55, 0.12, 0.15 }
Palette.amber         = { 0.82, 0.55, 0.18 }
Palette.teal          = { 0.18, 0.45, 0.48 }
Palette.tealLight     = { 0.30, 0.58, 0.60 }

-- Terrain
Palette.forestGreen   = { 0.22, 0.38, 0.20 }
Palette.forestDark    = { 0.14, 0.26, 0.12 }
Palette.earthBrown    = { 0.45, 0.35, 0.22 }
Palette.hillTan       = { 0.72, 0.62, 0.45 }

-- Terrain transitions
Palette.sand          = { 0.82, 0.75, 0.55 }
Palette.riverDark     = { 0.14, 0.38, 0.42 }
Palette.grassLight    = { 0.85, 0.80, 0.65 }

-- Status
Palette.red           = { 0.72, 0.22, 0.18 }
Palette.green         = { 0.20, 0.58, 0.25 }

-- Utility
Palette.white         = { 1, 1, 1 }
Palette.black         = { 0, 0, 0 }
Palette.shadow        = { 0, 0, 0, 0.35 }
Palette.overlay       = { 0, 0, 0, 0.65 }

-- Zone colors for landmark icons
Palette.zone = {
    town  = { 0.88, 0.78, 0.62 },
    trail = { 0.55, 0.68, 0.48 },
    coast = { 0.45, 0.65, 0.72 },
    city  = { 0.75, 0.62, 0.72 },
}

return Palette
