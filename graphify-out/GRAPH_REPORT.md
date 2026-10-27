# Graph Report - robloxcopy  (2026-10-27)

## Corpus Check
- 9 files · ~303,912 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 141 file(s) not represented in the graph (top: .import 75, .gd 15, .uid 15)

## Summary
- 87 nodes · 109 edges · 9 communities (7 shown, 2 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `66d41fcf`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- generate_sounds.py
- FEATURES TO IMPLEMENT
- 4. Balanced Economy Table
- prd.md
- generate_stitch_ui_assets.py
- rule.md
- DESIGN.md

## God Nodes (most connected - your core abstractions)
1. `FEATURES TO IMPLEMENT` - 13 edges
2. `main()` - 8 edges
3. `🔨 Hammer Simulator (Wall Breaking Simulator)` - 6 edges
4. `4. Balanced Economy Table` - 6 edges
5. `Components` - 6 edges
6. `⚙️ Core Systems In-Depth` - 5 edges
7. `hex_to_rgb()` - 4 edges
8. `lerp_color()` - 4 edges
9. `create_nine_patch_button()` - 4 edges
10. `create_nine_patch_panel()` - 4 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (9 total, 2 thin omitted)

### Community 0 - "generate_sounds.py"
Cohesion: 0.36
Nodes (6): create_wav(), generate_ambient(), generate_break(), generate_hit(), generate_swing(), generate_win()

### Community 1 - "FEATURES TO IMPLEMENT"
Cohesion: 0.15
Nodes (13): 10. Coin System, 11. Visual & Audio Feedback, 12. Data Persistence (Save/Load), 1. Player Character Controller, 2. Wall Breaking System, 3. Wall Tiers / Progression, 4. Stats & UI (HUD), 5. Treadmill System (Passive Strength) (+5 more)

### Community 2 - "4. Balanced Economy Table"
Cohesion: 0.12
Nodes (15): 1. Stats & Persistence (`game_stats.gd` / `Global_script.gd`), 2. Player Controller & Actions (`character.gd`), 3. Wall Breaking System (`wall.gd`, `wall.tscn`), 4. Balanced Economy Table, 🕹️ Controls, ⚙️ Core Systems In-Depth, 🎮 Gameplay Overview, 🔨 Hammer Simulator (Wall Breaking Simulator) (+7 more)

### Community 3 - "prd.md"
Cohesion: 0.33
Nodes (5): CURRENT PROJECT STATE (from inspection), FILE STRUCTURE TO CREATE/MODIFY, GAME OVERVIEW, STEP 0 — UNDERSTAND THE PROJECT FIRST (MANDATORY), TECHNICAL REQUIREMENTS

### Community 4 - "generate_stitch_ui_assets.py"
Cohesion: 0.36
Nodes (10): create_chip_bg(), create_nine_patch_button(), create_nine_patch_panel(), create_progress_fill(), create_progress_track(), create_white_tile(), hex_to_rgb(), lerp_color() (+2 more)

### Community 5 - "rule.md"
Cohesion: 0.50
Nodes (3): IMPLEMENTATION ORDER (FOLLOW STRICTLY), IMPORTANT RULES, START NOW

### Community 6 - "DESIGN.md"
Cohesion: 0.17
Nodes (11): Brand & Style, Buttons, Colors, Components, Elevation & Depth, Header Bars, Icon Tiles & Inventory Cards, Input Fields & Search Bars (+3 more)

## Knowledge Gaps
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `FEATURES TO IMPLEMENT` connect `FEATURES TO IMPLEMENT` to `prd.md`?**
  _High betweenness centrality (0.038) - this node is a cross-community bridge._
- **Should `4. Balanced Economy Table` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._