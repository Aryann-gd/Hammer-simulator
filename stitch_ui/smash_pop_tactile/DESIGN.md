---
name: Smash Pop Tactile
colors:
  surface: '#131313'
  surface-dim: '#131313'
  surface-bright: '#393939'
  surface-container-lowest: '#0e0e0e'
  surface-container-low: '#1b1c1c'
  surface-container: '#1f2020'
  surface-container-high: '#2a2a2a'
  surface-container-highest: '#353535'
  on-surface: '#e4e2e1'
  on-surface-variant: '#bccbb1'
  inverse-surface: '#e4e2e1'
  inverse-on-surface: '#303030'
  outline: '#87957d'
  outline-variant: '#3d4a36'
  surface-tint: '#4fe31f'
  primary: '#5ef230'
  on-primary: '#0a3900'
  primary-container: '#3ed400'
  on-primary-container: '#145500'
  inverse-primary: '#1c6d00'
  secondary: '#ffe5b1'
  on-secondary: '#3f2e00'
  secondary-container: '#fec300'
  on-secondary-container: '#6d5200'
  tertiary: '#f5c3ff'
  on-tertiary: '#54006e'
  tertiary-container: '#e99bff'
  on-tertiary-container: '#7a009e'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#7bff51'
  primary-fixed-dim: '#4fe31f'
  on-primary-fixed: '#042100'
  on-primary-fixed-variant: '#135200'
  secondary-fixed: '#ffdf99'
  secondary-fixed-dim: '#f7be00'
  on-secondary-fixed: '#251a00'
  on-secondary-fixed-variant: '#5a4300'
  tertiary-fixed: '#fad7ff'
  tertiary-fixed-dim: '#efb0ff'
  on-tertiary-fixed: '#330044'
  on-tertiary-fixed-variant: '#77009a'
  background: '#131313'
  on-background: '#e4e2e1'
  surface-variant: '#353535'
  btn-green-start: '#3ED400'
  btn-green-end: '#1EA000'
  lime-start: '#8AE000'
  lime-end: '#4EB000'
  orange-start: '#FFC400'
  orange-end: '#FF8A00'
  gold-start: '#FFD400'
  gold-end: '#FFAA00'
  magenta-start: '#D24DFF'
  magenta-end: '#9B00E0'
  periwinkle-start: '#D9DEFF'
  periwinkle-end: '#9FA8E8'
  red-start: '#FF2B2B'
  red-end: '#C40000'
  charcoal-start: '#3B3B3B'
  charcoal-end: '#2A2A2A'
  disabled-start: '#8A8A8A'
  disabled-end: '#5A5A5A'
  cash-green: '#7CFC00'
  ink-black: '#000000'
typography:
  headline-xl:
    fontFamily: Rubik
    fontSize: 36px
    fontWeight: '900'
    lineHeight: 42px
  headline-lg:
    fontFamily: Rubik
    fontSize: 28px
    fontWeight: '900'
    lineHeight: 34px
  headline-md:
    fontFamily: Rubik
    fontSize: 22px
    fontWeight: '900'
    lineHeight: 28px
  headline-sm:
    fontFamily: Rubik
    fontSize: 18px
    fontWeight: '800'
    lineHeight: 24px
  title-md:
    fontFamily: Rubik
    fontSize: 16px
    fontWeight: '800'
    lineHeight: 22px
  title-sm:
    fontFamily: Rubik
    fontSize: 14px
    fontWeight: '800'
    lineHeight: 18px
  body-lg:
    fontFamily: Nunito Sans
    fontSize: 15px
    fontWeight: '900'
    lineHeight: 20px
  body-md:
    fontFamily: Nunito Sans
    fontSize: 13px
    fontWeight: '800'
    lineHeight: 18px
  body-sm:
    fontFamily: Nunito Sans
    fontSize: 11px
    fontWeight: '800'
    lineHeight: 15px
  label-lg:
    fontFamily: Rubik
    fontSize: 14px
    fontWeight: '900'
    lineHeight: 18px
  label-md:
    fontFamily: Rubik
    fontSize: 12px
    fontWeight: '900'
    lineHeight: 16px
  label-sm:
    fontFamily: Nunito Sans
    fontSize: 10px
    fontWeight: '900'
    lineHeight: 14px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 0.75rem
  margin: 1.5rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 0.75rem
  space-lg: 1rem
  space-xl: 1.5rem
---

## Brand & Style

This design system embodies high-energy, tactile cartoon maximalism engineered specifically for simulator experiences on mobile devices. Its visual language draws inspiration from physical plastic toys, arcade cabinets, and punchy comic ink lines. It delivers instant kinetic gratification, exaggerated weight, and hyper-legible touch affordances.

The target audience seeks immediate visual payoff, progression clarity, and high-impact action. Key aesthetic pillars:
- **Toy-Like Tactility:** Thick extrusion, heavy ink borders, and crisp, zero-blur hard offset shadows simulate physical pushable plastic slabs.
- **Saturated Comic Energy:** Bold, two-tone vertical gradients communicate vitality, rarity, and tier progression.
- **Mobile-First Chunkiness:** Massive touch-targets, substantial internal padding, and generous dead space eliminate precision tapping errors during rapid gameplay sessions.
- **Strictly No Subtle Blur:** Ambient drop shadows, glassmorphism, thin hairlines, and muted pastels are strictly prohibited. Everything reads as solid, durable, and punchy.

## Colors

The palette uses saturated primary and secondary chromatic pairs built for distinct functional signaling across in-game systems:
- **Primary (Hammer Green / Smash):** `#3ED400` cascading to `#1EA000` drives primary actions, confirmations, and power upgrades.
- **Secondary (Sun Gold / Coins):** `#FFC400` to `#FF8A00` denotes currency, rewards, store purchases, and zone travel.
- **Tertiary (Arcade Magenta / Rebirth):** `#D24DFF` to `#9B00E0` flags prestige tiers, rebirths, and mystery crates.
- **Neutral (Charcoal Foundation):** Dual-stop `#3B3B3B` to `#2A2A2A` provides high-contrast anchoring backing cards, containers, and HUD pods without introducing stark pure black into interior fills.
- **Ink Black (`#000000`):** Reserved exclusively for strokes, borders, text outlines, and zero-blur physical drop shadows.

All surfaces utilize top-to-bottom vertical gradients layered beneath an 8% opacity white micro-dot or subtle checker highlight pattern to convey molded plastic depth.

## Typography

Text elements must retain legibility over frantic gameplay animations and textured 3D backgrounds. Font hierarchy combines ultra-chunky geometric display forms with heavyweight rounded body text:
- **Display & Buttons:** Set in ultra-bold geometric rounded weights (800–900). Titles and numerical tallies command attention with crisp strokes and physical offsets.
- **Body & Micro-labels:** Set in extra-bold sans (800–900) to maintain crisp rasterization at small scale on high-DPI landscape mobile viewports.
- **Stroke Treatment:** All display text (`headline-*`, button text) receives a uniform 2px to 3px solid black outline (`#000000`) and a `0 2px 0 #000000` vertical drop. Micro-labels (`label-sm`, `body-sm`) utilize a 1px solid black edge stroke.
- **Color Logic:** Default text color is `#FFFFFF`. System cash displays exclusively in `#7CFC00`, and error/warning values render in `#FF1A1A`, each retaining solid black ink outlines.

## Elevation & Depth

Visual hierarchy does not use diffuse blurs or subtle alpha steps. Depth is communicated strictly via **thick solid strokes** and **hard directional offsets**:

- **Modal Overlays:** Outlined with a 4px solid black (`#000000`) stroke, anchored by a `0 6px 0 rgba(0, 0, 0, 0.55)` hard directional drop shadow.
- **Cards, System Headers, and Icon Pods:** Outlined with a 3px solid black stroke, supported by a `0 4px 0 rgba(0, 0, 0, 0.7)` downward shadow.
- **Tappable Buttons & Chips:** Outlined with a 3px solid black stroke and elevated by a `0 4px 0 #000000` (or `rgba(0,0,0,0.9)`) extrusion.
- **Pressed Interactive State:** Upon contact, the element translates down 2px (`transform: translateY(2px)`), the hard shadow compresses to `0 2px 0 rgba(0, 0, 0, 0.9)`, and the fill gradient darkens by 8%.
- **Disabled State:** 50% desaturated, shifted to a static `#8A8A8A` to `#5A5A5A` fill, with zero shadow offset (`0 0 0`) and a muted 2px black stroke.

## Shapes

The interface embraces a chunky, softened block geometry reminiscent of injected plastic molds:
- **Modals & Frame Enclosures:** 12px outer radius coupled with 4px continuous perimeter stroke.
- **Internal Cards, Header Strips, and Stat Pods:** 10px radius paired with 3px strokes.
- **Buttons, Close Badges, Chips, and Inventory Slots:** 8px radius with 3px black stroke.
- **Concentric Rule:** When an element sits within an outer card, its corner radius scales down proportionally to preserve balanced parallel contours. Sharp corners (0px) are prohibited.

## Components

### Buttons
- **Action Buttons:** Minimum height 56px. Gradient fill (Green for Action, Orange/Gold for Buy, Magenta for Rebirth). 3px black border, 8px radius, `0 4px 0 rgba(0,0,0,0.9)` hard shadow. Text is bold display, uppercase, white with 2px stroke and drop offset.
- **Close Button:** Strict 48x48px square using the Red gradient (`#FF2B2B` to `#C40000`), 3px black border, 8px radius, centered "X" icon/glyph, positioned at the upper-right of modal header strips.

### Header Bars
- 60px tall horizontal container spanning modal tops. 10px radius, 3px solid black border.
- Background hue is system-coded (Lime = Upgrades, Magenta = Rebirth, Periwinkle = Hammers/Inventory, Gold = Worlds).
- Houses a 40px left-aligned category icon (with 2px stroke), 28px title text, and the docked close button on the far right.

### Icon Tiles & Inventory Cards
- Minimum 56x56px square container. Pure white (`#FFFFFF`) or light slate fill, 3px solid black border, 8px radius, `0 3px 0 #000000` shadow.
- Center displays high-contrast cartoon tool/item sprite. Level badges or rarity stars pin to bottom corners with 1px black outline.

### Status Chips & Resource Bars
- Pill-like or 8px rounded capsules with Charcoal gradient fills (`#3B3B3B` to `#2A2A2A`) and 3px black borders.
- Track meters (e.g., Smash Power, Rebirth Meter) feature segmented fills with high-contrast inner gradients, black containment strokes, and floating white numeric readouts with ink drop shadows.

### Input Fields & Search Bars
- Charcoal inner fill (`#2A2A2A`), 3px black border, inset `inset 0 3px 0 rgba(0,0,0,0.6)` inner shadow to convey deep extrusion. White bold typography.