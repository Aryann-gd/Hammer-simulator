# Graph Report - robloxcopy  (2026-10-26)

## Corpus Check
- 4 files · ~2,671,702 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 107 file(s) not represented in the graph (top: .import 40, .gd 15, .uid 15)

## Summary
- 51 nodes · 57 edges · 6 communities
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `7124a058`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- generate_sounds.py
- FEATURES TO IMPLEMENT
- 4. Balanced Economy Table
- prd.md
- 🔨 Hammer Simulator (Wall Breaking Simulator)
- rule.md

## God Nodes (most connected - your core abstractions)
1. `FEATURES TO IMPLEMENT` - 13 edges
2. `🔨 Hammer Simulator (Wall Breaking Simulator)` - 6 edges
3. `4. Balanced Economy Table` - 6 edges
4. `⚙️ Core Systems In-Depth` - 5 edges
5. `create_wav()` - 3 edges
6. `generate_swing()` - 3 edges
7. `generate_hit()` - 3 edges
8. `generate_break()` - 3 edges
9. `generate_win()` - 2 edges
10. `generate_ambient()` - 2 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (6 total, 0 thin omitted)

### Community 0 - "generate_sounds.py"
Cohesion: 0.32
Nodes (6): create_wav(), generate_ambient(), generate_break(), generate_hit(), generate_swing(), generate_win()

### Community 1 - "FEATURES TO IMPLEMENT"
Cohesion: 0.15
Nodes (13): 10. Coin System, 11. Visual & Audio Feedback, 12. Data Persistence (Save/Load), 1. Player Character Controller, 2. Wall Breaking System, 3. Wall Tiers / Progression, 4. Stats & UI (HUD), 5. Treadmill System (Passive Strength) (+5 more)

### Community 2 - "4. Balanced Economy Table"
Cohesion: 0.20
Nodes (10): 1. Stats & Persistence (`game_stats.gd` / `Global_script.gd`), 2. Player Controller & Actions (`character.gd`), 3. Wall Breaking System (`wall.gd`, `wall.tscn`), 4. Balanced Economy Table, ⚙️ Core Systems In-Depth, Hammer Upgrades:, Rebirth System:, Stamina Upgrades: (+2 more)

### Community 3 - "prd.md"
Cohesion: 0.33
Nodes (5): CURRENT PROJECT STATE (from inspection), FILE STRUCTURE TO CREATE/MODIFY, GAME OVERVIEW, STEP 0 — UNDERSTAND THE PROJECT FIRST (MANDATORY), TECHNICAL REQUIREMENTS

### Community 4 - "🔨 Hammer Simulator (Wall Breaking Simulator)"
Cohesion: 0.33
Nodes (5): 🕹️ Controls, 🎮 Gameplay Overview, 🔨 Hammer Simulator (Wall Breaking Simulator), 🏗️ Project Architecture & File Structure, 🛠️ Requirements & Setup

### Community 5 - "rule.md"
Cohesion: 0.50
Nodes (3): IMPLEMENTATION ORDER (FOLLOW STRICTLY), IMPORTANT RULES, START NOW

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `FEATURES TO IMPLEMENT` connect `FEATURES TO IMPLEMENT` to `prd.md`?**
  _High betweenness centrality (0.113) - this node is a cross-community bridge._
- **Why does `⚙️ Core Systems In-Depth` connect `4. Balanced Economy Table` to `🔨 Hammer Simulator (Wall Breaking Simulator)`?**
  _High betweenness centrality (0.061) - this node is a cross-community bridge._
- **Why does `🔨 Hammer Simulator (Wall Breaking Simulator)` connect `🔨 Hammer Simulator (Wall Breaking Simulator)` to `4. Balanced Economy Table`?**
  _High betweenness centrality (0.049) - this node is a cross-community bridge._