# Graph Report - robloxcopy  (2026-11-03)

## Corpus Check
- 5 files · ~229,072 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 191 file(s) not represented in the graph (top: .import 75, .uid 32, .gd 31)

## Summary
- 61 nodes · 86 edges · 7 communities
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2c15385d`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- generate_sounds.py
- FEATURES TO IMPLEMENT
- 4. Balanced Economy Table
- prd.md
- 🔨 Hammer Simulator (Wall Breaking Simulator)
- rule.md
- generate_decor_models.py

## God Nodes (most connected - your core abstractions)
1. `FEATURES TO IMPLEMENT` - 13 edges
2. `export_glb()` - 6 edges
3. `make_trampoline()` - 6 edges
4. `🔨 Hammer Simulator (Wall Breaking Simulator)` - 6 edges
5. `4. Balanced Economy Table` - 6 edges
6. `reset_scene()` - 5 edges
7. `create_mat()` - 5 edges
8. `join_all()` - 5 edges
9. `make_cloud()` - 5 edges
10. `make_tree()` - 5 edges

## Surprising Connections (you probably didn't know these)
- `make_trampoline()` --calls--> `math`  [EXTRACTED]
  generate_decor_models.py →   _Bridges community 6 → community 0_

## Import Cycles
- None detected.

## Communities (7 total, 0 thin omitted)

### Community 0 - "generate_sounds.py"
Cohesion: 0.36
Nodes (6): create_wav(), generate_ambient(), generate_break(), generate_hit(), generate_swing(), generate_win()

### Community 1 - "FEATURES TO IMPLEMENT"
Cohesion: 0.15
Nodes (13): 10. Coin System, 11. Visual & Audio Feedback, 12. Data Persistence (Save/Load), 1. Player Character Controller, 2. Wall Breaking System, 3. Wall Tiers / Progression, 4. Stats & UI (HUD), 5. Treadmill System (Passive Strength) (+5 more)

### Community 2 - "4. Balanced Economy Table"
Cohesion: 0.33
Nodes (6): 4. Balanced Economy Table, Hammer Upgrades:, Rebirth System:, Stamina Upgrades:, Treadmills:, Walls:

### Community 3 - "prd.md"
Cohesion: 0.33
Nodes (5): CURRENT PROJECT STATE (from inspection), FILE STRUCTURE TO CREATE/MODIFY, GAME OVERVIEW, STEP 0 — UNDERSTAND THE PROJECT FIRST (MANDATORY), TECHNICAL REQUIREMENTS

### Community 4 - "🔨 Hammer Simulator (Wall Breaking Simulator)"
Cohesion: 0.20
Nodes (9): 1. Stats & Persistence (`game_stats.gd` / `Global_script.gd`), 2. Player Controller & Actions (`character.gd`), 3. Wall Breaking System (`wall.gd`, `wall.tscn`), 🕹️ Controls, ⚙️ Core Systems In-Depth, 🎮 Gameplay Overview, 🔨 Hammer Simulator (Wall Breaking Simulator), 🏗️ Project Architecture & File Structure (+1 more)

### Community 5 - "rule.md"
Cohesion: 0.50
Nodes (3): IMPLEMENTATION ORDER (FOLLOW STRICTLY), IMPORTANT RULES, START NOW

### Community 6 - "generate_decor_models.py"
Cohesion: 0.49
Nodes (8): create_mat(), export_glb(), join_all(), make_bush(), make_cloud(), make_trampoline(), make_tree(), reset_scene()

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `FEATURES TO IMPLEMENT` connect `FEATURES TO IMPLEMENT` to `prd.md`?**
  _High betweenness centrality (0.078) - this node is a cross-community bridge._
- **Why does `⚙️ Core Systems In-Depth` connect `🔨 Hammer Simulator (Wall Breaking Simulator)` to `4. Balanced Economy Table`?**
  _High betweenness centrality (0.042) - this node is a cross-community bridge._