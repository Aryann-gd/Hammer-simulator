# Graph Report - robloxcopy  (2026-11-04)

## Corpus Check
- 8 files · ~310,972 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 213 file(s) not represented in the graph (top: .import 88, .uid 34, .gd 32)

## Summary
- 94 nodes · 122 edges · 11 communities (10 shown, 1 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `41ccff8d`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- generate_hill_model.py
- FEATURES TO IMPLEMENT
- generate_rock_models.py
- 🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION
- 🔨 Hammer Simulator (Wall Breaking Simulator)
- rule.md
- generate_decor_models.py
- 7. User Interface, Audio & Monetization
- prd.md
- 4. Core Progression Systems & Economy

## God Nodes (most connected - your core abstractions)
1. `FEATURES TO IMPLEMENT` - 13 edges
2. `🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION` - 12 edges
3. `7. User Interface, Audio & Monetization` - 7 edges
4. `export_glb()` - 6 edges
5. `make_trampoline()` - 6 edges
6. `🔨 Hammer Simulator (Wall Breaking Simulator)` - 6 edges
7. `4. Balanced Economy Table` - 6 edges
8. `reset_scene()` - 5 edges
9. `create_mat()` - 5 edges
10. `join_all()` - 5 edges

## Surprising Connections (you probably didn't know these)
- `export_glb()` --calls--> `os`  [EXTRACTED]
  generate_decor_models.py →   _Bridges community 6 → community 0_
- `export_glb()` --calls--> `os`  [EXTRACTED]
  generate_rock_models.py →   _Bridges community 2 → community 0_

## Import Cycles
- None detected.

## Communities (11 total, 1 thin omitted)

### Community 0 - "generate_hill_model.py"
Cohesion: 0.53
Nodes (3): create_mat(), make_koth_hill(), reset_scene()

### Community 1 - "FEATURES TO IMPLEMENT"
Cohesion: 0.15
Nodes (13): 10. Coin System, 11. Visual & Audio Feedback, 12. Data Persistence (Save/Load), 1. Player Character Controller, 2. Wall Breaking System, 3. Wall Tiers / Progression, 4. Stats & UI (HUD), 5. Treadmill System (Passive Strength) (+5 more)

### Community 2 - "generate_rock_models.py"
Cohesion: 0.67
Nodes (5): create_mat(), export_glb(), make_rock_boulder(), make_rock_cliff(), reset_scene()

### Community 3 - "🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION"
Cohesion: 0.11
Nodes (18): 10. Step-by-Step Build Order, 1.1 The Shift from Godot to Roblox, 1. Executive Summary & Platform Transition, 2. Architectural Invariants & Core Rules, 3.1 Zone Breakdown, 3. World Layout: Unified Seamless World, 5.1 Hammer Smashing (PvE & Wall Breaking), 5.2 Baseball Bat Bonk & Sumo Knockback (PvP) (+10 more)

### Community 4 - "🔨 Hammer Simulator (Wall Breaking Simulator)"
Cohesion: 0.12
Nodes (15): 1. Stats & Persistence (`game_stats.gd` / `Global_script.gd`), 2. Player Controller & Actions (`character.gd`), 3. Wall Breaking System (`wall.gd`, `wall.tscn`), 4. Balanced Economy Table, 🕹️ Controls, ⚙️ Core Systems In-Depth, 🎮 Gameplay Overview, 🔨 Hammer Simulator (Wall Breaking Simulator) (+7 more)

### Community 5 - "rule.md"
Cohesion: 0.50
Nodes (3): IMPLEMENTATION ORDER (FOLLOW STRICTLY), IMPORTANT RULES, START NOW

### Community 6 - "generate_decor_models.py"
Cohesion: 0.58
Nodes (8): create_mat(), export_glb(), join_all(), make_bush(), make_cloud(), make_trampoline(), make_tree(), reset_scene()

### Community 7 - "7. User Interface, Audio & Monetization"
Cohesion: 0.29
Nodes (7): 7.1 Visual Style Guidelines (Lilita One), 7.2 Core HUD Elements & Stitch Layout, 7.3 Mobile Touch Controls & Multi-Resolution Scaling, 7.4 Sound Effects (SFX) Blueprint, 7.5 Promo Code Redemption System, 7.6 Gamepass & Monetization Architecture, 7. User Interface, Audio & Monetization

### Community 8 - "prd.md"
Cohesion: 0.33
Nodes (5): CURRENT PROJECT STATE (from inspection), FILE STRUCTURE TO CREATE/MODIFY, GAME OVERVIEW, STEP 0 — UNDERSTAND THE PROJECT FIRST (MANDATORY), TECHNICAL REQUIREMENTS

### Community 9 - "4. Core Progression Systems & Economy"
Cohesion: 0.40
Nodes (5): 4.1 Leaderstats & Player Attributes, 4.2 Hammer Progression Tiers, 4.3 Rebirth System Formula, 4.4 DataStore & Cloud Persistence Architecture (Anti-Loss / Disconnect Safeguards), 4. Core Progression Systems & Economy

## Knowledge Gaps
- **1 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION` connect `🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION` to `4. Core Progression Systems & Economy`, `7. User Interface, Audio & Monetization`?**
  _High betweenness centrality (0.091) - this node is a cross-community bridge._
- **Should `🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._
- **Why does `7. User Interface, Audio & Monetization` connect `7. User Interface, Audio & Monetization` to `🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION`?**
  _High betweenness centrality (0.037) - this node is a cross-community bridge._
- **Should `🔨 Hammer Simulator (Wall Breaking Simulator)` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._
- **Why does `FEATURES TO IMPLEMENT` connect `FEATURES TO IMPLEMENT` to `prd.md`?**
  _High betweenness centrality (0.032) - this node is a cross-community bridge._