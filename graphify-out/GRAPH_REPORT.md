# Graph Report - robloxcopy  (2026-11-03)

## Corpus Check
- 7 files · ~357,834 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 210 file(s) not represented in the graph (top: .import 88, .uid 34, .gd 32)

## Summary
- 71 nodes · 113 edges · 8 communities
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6d250afa`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- generate_sounds.py
- FEATURES TO IMPLEMENT
- os
- prd.md
- 🔨 Hammer Simulator (Wall Breaking Simulator)
- rule.md
- generate_decor_models.py
- generate_rock_models.py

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
- `export_glb()` --calls--> `os`  [EXTRACTED]
  generate_decor_models.py →   _Bridges community 6 → community 2_
- `make_trampoline()` --calls--> `math`  [EXTRACTED]
  generate_decor_models.py →   _Bridges community 6 → community 0_
- `export_glb()` --calls--> `os`  [EXTRACTED]
  generate_rock_models.py →   _Bridges community 7 → community 2_
- `make_rock_boulder()` --calls--> `random`  [EXTRACTED]
  generate_rock_models.py →   _Bridges community 7 → community 0_

## Import Cycles
- None detected.

## Communities (8 total, 0 thin omitted)

### Community 0 - "generate_sounds.py"
Cohesion: 0.36
Nodes (6): create_wav(), generate_ambient(), generate_break(), generate_hit(), generate_swing(), generate_win()

### Community 1 - "FEATURES TO IMPLEMENT"
Cohesion: 0.15
Nodes (13): 10. Coin System, 11. Visual & Audio Feedback, 12. Data Persistence (Save/Load), 1. Player Character Controller, 2. Wall Breaking System, 3. Wall Tiers / Progression, 4. Stats & UI (HUD), 5. Treadmill System (Passive Strength) (+5 more)

### Community 2 - "os"
Cohesion: 0.53
Nodes (3): create_mat(), make_koth_hill(), reset_scene()

### Community 3 - "prd.md"
Cohesion: 0.33
Nodes (5): CURRENT PROJECT STATE (from inspection), FILE STRUCTURE TO CREATE/MODIFY, GAME OVERVIEW, STEP 0 — UNDERSTAND THE PROJECT FIRST (MANDATORY), TECHNICAL REQUIREMENTS

### Community 4 - "🔨 Hammer Simulator (Wall Breaking Simulator)"
Cohesion: 0.12
Nodes (15): 1. Stats & Persistence (`game_stats.gd` / `Global_script.gd`), 2. Player Controller & Actions (`character.gd`), 3. Wall Breaking System (`wall.gd`, `wall.tscn`), 4. Balanced Economy Table, 🕹️ Controls, ⚙️ Core Systems In-Depth, 🎮 Gameplay Overview, 🔨 Hammer Simulator (Wall Breaking Simulator) (+7 more)

### Community 5 - "rule.md"
Cohesion: 0.50
Nodes (3): IMPLEMENTATION ORDER (FOLLOW STRICTLY), IMPORTANT RULES, START NOW

### Community 6 - "generate_decor_models.py"
Cohesion: 0.67
Nodes (8): create_mat(), export_glb(), join_all(), make_bush(), make_cloud(), make_trampoline(), make_tree(), reset_scene()

### Community 7 - "generate_rock_models.py"
Cohesion: 0.73
Nodes (5): create_mat(), export_glb(), make_rock_boulder(), make_rock_cliff(), reset_scene()

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `FEATURES TO IMPLEMENT` connect `FEATURES TO IMPLEMENT` to `prd.md`?**
  _High betweenness centrality (0.057) - this node is a cross-community bridge._
- **Should `🔨 Hammer Simulator (Wall Breaking Simulator)` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._