UI for a chunky cartoon hammer-smasher simulator game (Roblox-simulator genre),
designed as an in-game overlay mockup on a LANDSCAPE PHONE canvas, 16:9,
base resolution 1280x720. NOT a website, NOT a desktop app.
Background: heavily blurred colorful low-poly 3D world placeholder (brick-red wall
slab center, sky blue top, grass green bottom) so panels read as in-game overlay.
MOBILE TOUCH RULES — apply everywhere:
- Every tappable element >= 56px tap area on this canvas; >= 10px dead space between
  adjacent tap targets.
- NO hover states exist. Design only: normal, pressed (element shifts down 2px,
  shadow shrinks to 0 2px 0, gradient darkens 8%), disabled (50% desaturated,
  gray gradient #8A8A8A->#5A5A5A, no shadow).
- Keep all persistent HUD inside a 24px safe-area margin from every canvas edge
  (notch/punch-hole clearance).
- Lists scroll by drag with inertia; NO visible scrollbars; 24px fade to charcoal
  at the scroll edge instead of a hard clip.
GLOBAL STYLE TOKENS — apply to every element without exception:
- Outlines: solid black #000000 stroke everywhere. 4px on modal frames; 3px on cards,
  buttons, header bars, icon tiles; 2px text outline on display text; 1px on micro text.
- Corner radius: 12px modal frames, 10px cards and header bars, 8px buttons, tiles, chips.
- Shadows: HARD OFFSET ONLY, zero blur. Buttons: 0 4px 0 rgba(0,0,0,0.9).
  Modals: 0 6px 0 rgba(0,0,0,0.55).
- Fills: vertical light-to-dark gradients with a faint 8%-opacity white 4px dot/checker
  texture overlay (plastic-toy feel). Token gradients:
  LIME #8AE000->#4EB000 | GREEN BUTTON #3ED400->#1EA000 | MAGENTA #D24DFF->#9B00E0 |
  ORANGE #FFC400->#FF8A00 | GOLD #FFD400->#FFAA00 | PERIWINKLE #D9DEFF->#9FA8E8 |
  RED #FF2B2B->#C40000 | CHARCOAL BODY #3B3B3B->#2A2A2A.
- Typography: Google Font "Baloo 2" weight 800 for titles, buttons, stats;
  "Nunito" weight 800/900 for micro-labels. All text pure white #FFFFFF with crisp
  black outline plus 0 2px 0 black drop. Exceptions: warning text #FF1A1A outlined;
  cash values #7CFC00 outlined.
- Icon tiles: white #FFFFFF square, 3px black border, 8px radius, centered cartoon
  item icon with tiny drop shadow.
- Close button: 48x48 RED gradient square, 3px black border, 8px radius, white "X"
  (Baloo 2 800) with black outline, hard shadow. Top-right of every header.
- Header bar pattern (every modal): 60px tall gradient strip, 3px black border,
  10px radius; left = 40px system icon with black outline; title 28px Baloo 2 800
  white with 3px black outline; right = close button. Header hue codes the system:
  LIME = upgrades, MAGENTA = rebirth, PERIWINKLE = tools/hammers, GOLD = zones.
- FORBIDDEN: glassmorphism, 1px hairlines, blurry ambient shadows, muted/pastel
  palettes, serif or thin fonts, flat Material cards, hover-only affordances,
  visible scrollbars. Everything saturated, thick, tactile, toy-like.