---
name: "Veleno — Karadeniz Deniz Tapınağı"
description: "Bright, tactile cartoon mobile tower-defense UI system with glossy gradients, wooden/rope framing, and ocean turquoise & coral accents."
---

## Overview

Veleno is a kid-friendly, vibrant 3D cartoon mobile tower-defense game set around a Black Sea temple defended by a cheerful, muscular old fisherman god. The UI feels tactile, juicy, and polished like top mobile strategy games—combining chunky rounded buttons with glossy top highlights, dark cartoon outlines, warm wooden and rope-trimmed frames, and playful ocean wave and bubble accents. All interface copy is in Turkish.

## Colors

The palette anchors on deep ocean blues and bright turquoise water, contrasted against sunny yellow, coral orange, gold coins, and purple gems for instant game-state readability.

- **Primary (Ocean Turquoise / Deep Teal):** Anchors navigation bars, active states, and water-themed HUD panels.
- **Secondary (Coral Orange):** Drives high-energy actions, alerts, and special offers.
- **Tertiary (Sunny Yellow / Gold):** Highlights rewards, stars, coins, and primary Play calls to action.
- **Game Accents:** Mode-agnostic tokens (`ocean-turquoise`, `ocean-deep`, `sunny-yellow`, `coral-orange`, `gold-coin`, `purple-gem`, `wood-light`, `wood-dark`, `rope-tan`, `emerald-play`) power glossy gradients, wooden frames, and resource counters.

```yaml
colors:
  ocean-turquoise: "#00B4D8"
  ocean-deep: "#023E8A"
  ocean-abyss: "#0A1931"
  sunny-yellow: "#FFD166"
  coral-orange: "#FF6B35"
  gold-coin: "#FFB703"
  purple-gem: "#9D4EDD"
  wood-light: "#D4A373"
  wood-dark: "#7F4F24"
  rope-tan: "#E9C46A"
  seafoam: "#90E0EF"
  emerald-play: "#10B981"
  light:
    primary: "#006574"
    on-primary: "#FFFFFF"
    primary-container: "#008092"
    on-primary-container: "#F8FDFF"
    secondary: "#AB3500"
    on-secondary: "#FFFFFF"
    secondary-container: "#FE6A34"
    on-secondary-container: "#5D1900"
    tertiary: "#825100"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#A36700"
    on-tertiary-container: "#FFFBFF"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#E7F7FB"
    on-background: "#0A1931"
    surface: "#F6FAFB"
    surface-dim: "#D6DBDC"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F0F8FA"
    surface-container: "#E2F2F6"
    surface-container-high: "#D4ECF2"
    surface-container-highest: "#C5E3EB"
    on-surface: "#0A1931"
    surface-variant: "#D9E5E8"
    on-surface-variant: "#3E494B"
    outline: "#0A1931"
    outline-variant: "#8AB6C1"
    inverse-surface: "#0A1931"
    inverse-on-surface: "#EDF1F3"
    inverse-primary: "#6FD5E9"
    shadow: "#000000"
    scrim: "#000000"
  dark:
    primary: "#6FD5E9"
    on-primary: "#00363E"
    primary-container: "#2D9EB1"
    on-primary-container: "#00181C"
    secondary: "#FFB59D"
    on-secondary: "#5D1900"
    secondary-container: "#B83900"
    on-secondary-container: "#FFDDD2"
    tertiary: "#FFB95F"
    on-tertiary: "#472A00"
    tertiary-container: "#CA8100"
    on-tertiary-container: "#211100"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#0A1931"
    on-background: "#EDF6F9"
    surface: "#0D213F"
    surface-dim: "#071326"
    surface-bright: "#173561"
    surface-container-lowest: "#061020"
    surface-container-low: "#10284B"
    surface-container: "#14315B"
    surface-container-high: "#1C3F70"
    surface-container-highest: "#244D85"
    on-surface: "#EDF6F9"
    surface-variant: "#1E3A5F"
    on-surface-variant: "#B8D4E3"
    outline: "#6FD5E9"
    outline-variant: "#2C5282"
    inverse-surface: "#EDF6F9"
    inverse-on-surface: "#0A1931"
    inverse-primary: "#006877"
    shadow: "#000000"
    scrim: "#000000"
```

## Typography

**Boogaloo** delivers chunky, cheerful, high-impact cartoon display and button typography that pairs naturally with dark outlines and drop shadows. **Capriola** provides rounded, friendly legibility for descriptions, card stats, and shop details. **Sometype Mono** handles countdown timers and tabular resource counters.

```yaml
typography:
  display-lg:
    fontFamily: "Boogaloo"
    fontSize: 40px
    fontWeight: 400
    lineHeight: 44px
    letterSpacing: 0.5px
  display-lg-mobile:
    fontFamily: "Boogaloo"
    fontSize: 30px
    fontWeight: 400
    lineHeight: 34px
    letterSpacing: 0.25px
  headline-lg:
    fontFamily: "Boogaloo"
    fontSize: 34px
    fontWeight: 400
    lineHeight: 38px
    letterSpacing: 0.25px
  headline-lg-mobile:
    fontFamily: "Boogaloo"
    fontSize: 24px
    fontWeight: 400
    lineHeight: 28px
    letterSpacing: 0.25px
  headline-md:
    fontFamily: "Boogaloo"
    fontSize: 22px
    fontWeight: 400
    lineHeight: 26px
    letterSpacing: 0.2px
  title-lg:
    fontFamily: "Capriola"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Capriola"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Boogaloo"
    fontSize: 18px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0.4px
  label-sm:
    fontFamily: "Capriola"
    fontSize: 11px
    fontWeight: 400
    lineHeight: 14px
    letterSpacing: 0.2px
  mono-sm:
    fontFamily: "Sometype Mono"
    fontSize: 12px
    fontWeight: 700
    lineHeight: 16px
    letterSpacing: 0.5px
```

## Layout & Spacing

Designed portrait-first for Android mobile screens (`390px` base width). Screens use a full-bleed ocean or battlefield canvas with safe-area top resource HUDs, centered focal stages, and thumb-reachable bottom docks. A `4px`/`8px` spacing scale keeps cards, badges, and buttons aligned.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
```

## Elevation & Depth

Tactile cartoon 3D depth is achieved through thick dark outlines (`2px`–`3px`), solid bottom lip shadows (`0 4px 0` / `0 6px 0` in darker shades) that mimic physical arcade buttons and wooden plaques, and subtle top glossy white shine strips. Cards sit on layered wooden or seafoam containers without blurry glassmorphism.

## Shapes

Generous, pillowy rounded corners reinforce the kid-friendly cartoon tone. Buttons and resource pills use `full` or `lg` radii, while wooden boards and shop cards use `md` and `lg` radii.

```yaml
rounded:
  sm: 8px
  DEFAULT: 14px
  md: 18px
  lg: 24px
  xl: 32px
  full: 9999px
```

## Motion & Micro-interaction

Interactions feel bouncy and responsive: buttons depress downward along their bottom lip shadow on press (`translateY(2px)`), while modal overlays pop in with a slight spring overshoot.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.34, 1.56, 0.64, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: ease-in
```

## Voice & Content Strategy

All UI text is in natural, energetic **Turkish** suited for a playful mobile game:
- **Action buttons:** Short, punchy verbs or nouns (`OYNA`, `SONRAKİ`, `TEKRAR`, `SATIN AL`, `GİRDAP`).
- **Terminology:** Consistent game terms: `Altın` (coins), `Elmas` (gems), `Yem` (bait), `Dalga` (wave), `Tapınak` (temple), `Sezon` (season), `Sandık` (chest).
- **Numbers:** Tabular figures (`tabular-nums`) for all coin, gem, bait, wave, and countdown values.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
