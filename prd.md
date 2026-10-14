You are an expert Godot 4.5.1 game developer. I am building a "Wall Breaking Simulator" game 
(inspired by Roblox's "Break Wall Simulator") in Godot using the Godot MCP.

## STEP 0 — UNDERSTAND THE PROJECT FIRST (MANDATORY)
Before writing ANY code or making ANY changes:
1. Read the entire project structure under `res://`
2. Read ALL existing scripts in `res://scripts/`
3. Read ALL scene files in `res://Scenes/`
4. Check what models exist in `res://assets/models/`
5. Check what sounds exist in `res://assets/sounds/`
6. Examine the current `lobby.tscn` scene tree and node structure
7. Check the character model for existing animations (hammer swing, walk, idle)
8. Summarize what already exists, what can be reused, and what needs to be added/modified

Do NOT overwrite existing working code. Build on top of it. Ask before deleting anything.

## GAME OVERVIEW
A 3D single-player simulator where the player runs up to walls arranged in a straight line, 
clicks to slash/break them with a hammer, gains Strength and Coins, and progresses to break 
stronger walls. Includes a rebirth system, hammer upgrades (color changes only), stamina 
upgrades, and a shop. A treadmill gives passive strength gain, with colored variants (2x, 3x) 
unlocking after certain rebirths.

## CURRENT PROJECT STATE (from inspection)
- Engine: Godot 4.5.1 (Compatibility mode)
- Scene: `lobby.tscn` with nodes: base, WorldEnvironment, DirectionalLight3D, rocks, character, 
  mining_stone (Area3D + CollisionShape), normal treadmill (pCylinder2_lamb + Area3D + CollisionShape)
- Folders: assets/models, assets/sounds, Scenes, scripts
- Green ground plane with gray wall/rock structures
- Character model already imported with animations: hammer swing, walk, idle

## FEATURES TO IMPLEMENT

### 1. Player Character Controller
- Third-person character with WASD/Arrow key movement
- Mouse controls camera (right-click drag or free look)
- Character faces movement direction
- Use existing animations: idle (when still), walk (when moving), hammer swing (when clicking)
- Hammer swing animation plays on left mouse click
- Raycast from player forward to detect which wall is being hit
- Later: touch screen buttons for mobile (prepare structure for this)

### 2. Wall Breaking System
- Walls arranged in a straight line/sequence
- Each wall has:
  - Max HP and Current HP
  - Wall tier/type (Wood, Stone, Iron, Diamond, Gold, Obsidian, etc.)
  - Coin reward on break
  - Strength reward on break
- Player clicks (left mouse button) to slash nearby walls in front of them
- Each slash deals damage = player's current Strength
- Wall shows damage visually (scale down slightly, color darken, or crack texture)
- When wall HP reaches 0:
  - Wall breaks/disappears with animation
  - Player gains Strength and Coins
  - Wins counter increases
  - Next wall becomes active/targetable
- Walls respawn after all are broken (loop) or new tier appears

### 3. Wall Tiers / Progression
Multiple wall types with increasing HP and rewards:
- Wood Wall: 25 HP, 1 Coin, 1 Strength
- Stone Wall: 100 HP, 5 Coins, 3 Strength
- Iron Wall: 500 HP, 25 Coins, 10 Strength
- Diamond Wall: 2000 HP, 100 Coins, 50 Strength
- Gold Wall: 10000 HP, 500 Coins, 200 Strength
- Obsidian Wall: 50000 HP, 2500 Coins, 1000 Strength
- (Add more tiers as needed)

Each tier has a different color/material look.

### 4. Stats & UI (HUD)
Create a CanvasLayer HUD showing:
- Current Wall HP bar: "25/25" with visual bar
- Strength: [number]
- Coins: [number]
- Wins: [number] (total walls broken)
- Rebirths: [number]
- Current Hammer Tier name/color indicator
- "Click to Slash!" instruction text
- Treadmill multiplier indicator (when on treadmill)
- Style: bold, colorful, cartoon-like (matching Roblox reference aesthetic)
- All values update in real-time

### 5. Treadmill System (Passive Strength)
- Normal treadmill (gray): gives +1 Strength per second when player stands on it
- 2x Treadmill (blue): gives +2 Strength per second — unlocks after 3 Rebirths
- 3x Treadmill (gold): gives +3 Strength per second — unlocks after 6 Rebirths
- When player stands on treadmill Area3D, strength increases passively
- Show a small UI indicator when on treadmill (e.g., "Treadmill Active: +2/s")
- Treadmill should have a simple animation (belt moving)
- Locked treadmills show a lock icon and rebirth requirement

### 6. Rebirth System
- Rebirth button appears in UI when player reaches a threshold (e.g., 1000 Strength)
- On Rebirth:
  - Strength resets to base (e.g., 1)
  - Coins reset to 0
  - Wall progress resets to first tier
  - Rebirth count increases by 1
  - Player keeps: unlocked treadmill tiers, unlocked hammer tiers
  - Player gains a permanent multiplier: each rebirth gives +10% to all gains (configurable)
- Rebirth thresholds scale up (1000, 5000, 25000, 100000, etc.)

### 7. Shop System
- Shop is a physical location in the scene (use a placeholder block/cube for now — I will provide a model later)
- Player walks up to shop and presses "E" to open shop UI
- Shop UI (CanvasLayer) shows:
  - Hammer Upgrades tab
  - Stamina Upgrades tab
- Shop closes when player walks away or presses ESC

### 8. Hammer Upgrades (Shop)
- No new hammer models — only color changes to look more precious
- Hammer tiers (each more shiny/valuable looking):
  - Wooden Hammer (brown) — default, free
  - Iron Hammer (gray) — 100 Coins
  - Gold Hammer (gold) — 500 Coins
  - Diamond Hammer (cyan/blue) — 2500 Coins
  - Ruby Hammer (red) — 10000 Coins
  - Emerald Hammer (green) — 50000 Coins
  - Obsidian Hammer (dark purple) — 250000 Coins
- Each hammer upgrade increases base Strength multiplier (e.g., Iron = 2x damage, Gold = 5x, etc.)
- Visually change the hammer mesh material color in the player scene
- Save unlocked hammer tier

### 9. Stamina Upgrades (Shop)
- Stamina determines how many slashes player can do before needing to rest
- Or: Stamina increases slash speed / reduces cooldown between slashes
- Upgrade tiers:
  - Stamina Lv.1: 10 max stamina, 1.0s cooldown — default
  - Stamina Lv.2: 20 max stamina, 0.8s cooldown — 200 Coins
  - Stamina Lv.3: 35 max stamina, 0.6s cooldown — 1000 Coins
  - Stamina Lv.4: 50 max stamina, 0.4s cooldown — 5000 Coins
  - Stamina Lv.5: 75 max stamina, 0.2s cooldown — 25000 Coins
- Show stamina bar in HUD
- Stamina regenerates over time (1 per second)
- Each slash costs 1 stamina

### 10. Coin System
- Coins earned from breaking walls
- Coins used in shop for hammer and stamina upgrades
- Coins display in HUD
- Coin gain is affected by rebirth multiplier

### 11. Visual & Audio Feedback
- Use existing hammer swing animation on click
- Floating damage numbers when slashing wall (e.g., "-25")
- Floating coin numbers when wall breaks (e.g., "+10 Coins")
- Wall break particle effect (simple debris — can be basic MeshInstance particles)
- Screen shake on big breaks (optional, small)
- Slash sound on click
- Wall break sound
- Coin collect sound
- Treadmill ambient sound
- Use sounds from `res://assets/sounds/` if available, otherwise use Godot's built-in or placeholders

### 12. Data Persistence (Save/Load)
- Save player data to a JSON file or use ConfigFile:
  - Strength, Coins, Wins, Rebirths
  - Unlocked hammer tier
  - Unlocked stamina tier
  - Unlocked treadmill tiers
  - Current wall tier progress
- Load on game start
- Auto-save every 30 seconds and on rebirth/shop purchase

## TECHNICAL REQUIREMENTS
- Use GDScript for all scripts
- Use Godot 4.x APIs ONLY (NOT Godot 3.x — no `export`, use `@export`; no `onready var` issues, etc.)
- Use Area3D for detection zones (treadmill, shop proximity)
- Use CollisionShape3D for all physics bodies
- Use CharacterBody3D for player movement
- Use CanvasLayer for UI/HUD
- Use Tween for smooth animations (UI popups, floating numbers)
- Use AnimationPlayer for hammer swing, walk, idle (already in character model)
- Use an autoload singleton for game stats and save/load
- Use groups for wall management (add all walls to "walls" group)
- All scripts should be well-commented with explanations
- Use signals for communication between nodes (e.g., wall_breaks signal)

## FILE STRUCTURE TO CREATE/MODIFY
res://
├── scripts/
│ ├── game_stats.gd # Autoload: all player stats, save/load
│ ├── player_controller.gd # Movement, camera, input
│ ├── player_actions.gd # Slash logic, stamina, hammer swing trigger
│ ├── wall.gd # Individual wall: HP, damage, break logic
│ ├── wall_manager.gd # Spawns/manages wall sequence, tiers
│ ├── treadmill.gd # Passive strength gain, multiplier tiers
│ ├── shop.gd # Shop UI, purchases, hammer/stamina upgrades
│ ├── shop_trigger.gd # Area3D that opens shop when player is near
│ ├── rebirth_manager.gd # Rebirth logic, thresholds, multipliers
│ ├── floating_text.gd # Floating damage/coin numbers
│ └── hud.gd # UI management, updates all HUD elements
├── Scenes/
│ ├── lobby.tscn # Main scene (modify existing)
│ ├── wall.tscn # Wall prefab (different colors per tier)
│ ├── player.tscn # Player scene (if not already separate)
│ ├── hud.tscn # HUD scene
│ ├── shop_ui.tscn # Shop UI scene
│ ── floating_text.tscn # Floating text prefab
└── assets/
├── models/ # Existing models + shop placeholder
── sounds/ # Existing sounds