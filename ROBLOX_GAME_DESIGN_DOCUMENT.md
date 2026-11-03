# 🔨 HAMMER SIMULATOR — ROBLOX MASTER DESIGN & ARCHITECTURE SPECIFICATION

> **Document Type:** Master Game Design & Technical Blueprint (Single Source of Truth)  
> **Platform:** Roblox (Luau Engine)  
> **Target Audience:** All Devices (PC, Mobile, Tablet, Console)  
> **Toolchain:** Rojo Headless Workflow (Zero Studio Lag) + Luau Modules  
> **Author:** Antigravity Engineering & Game Design Pair

---

## 📋 Table of Contents
1. [Executive Summary & Platform Transition](#1-executive-summary--platform-transition)
2. [Architectural Invariants & Core Rules](#2-architectural-invariants--core-rules)
3. [World Layout: Unified Seamless World](#3-world-layout-unified-seamless-world)
4. [Core Progression Systems & Economy](#4-core-progression-systems--economy)
5. [Weapon & Combat Mechanics](#5-weapon--combat-mechanics)
6. [Interactive Gamemodes & Live Events](#6-interactive-gamemodes--live-events)
7. [User Interface & Visual Design (Stitch / Lilita One)](#7-user-interface--visual-design-stitch--lilita-one)
8. [Headless Rojo Project Structure](#8-headless-rojo-project-structure)
9. [Low-Spec Development Workflow (Anti-Lag Protocol)](#9-low-spec-development-workflow-anti-lag-protocol)
10. [Step-by-Step Build Order](#10-step-by-step-build-order)

---

## 1. Executive Summary & Platform Transition

### 1.1 The Shift from Godot to Roblox
The original Godot prototype was engineered with isolated offline modes and custom peer-to-peer networking to accommodate offline Android and PC users without internet access.  
Transitioning to **Roblox** eliminates these architectural compromises:
- **Native Multiplayer Out-of-the-Box**: Every server automatically accommodates 12–20 concurrent players with cloud replication, spatial partitioning, and automatic matchmaking.
- **Native Roblox Avatars & Customization**: No custom `.glb` characters or external rigs needed. Players automatically use their personal Roblox avatars (R15 with R6 animation fallback), custom accessories, and emotes.
- **Unified Open World**: Rather than loading disparate scene files, all game systems exist in **one seamless, cohesive open world hub**.
- **Cross-Platform by Default**: Seamless touch controls for mobile/tablet, mouse/keyboard for PC, and gamepad bindings for console without separate builds.

---

## 2. Architectural Invariants & Core Rules

Any code written for this project must strictly respect these 7 core rules:

1. **Server-Authoritative Economy & Combat**:
   - `Strength`, `Coins`, `Wins`, and `Rebirths` are calculated, validated, and stored strictly on the server.
   - Clients send intent via RemoteEvents; the server verifies distance, cooldowns, and permissions before applying mutations.
2. **Client-Local Wall Barriers (Simulator Standard)**:
   - To replicate true Roblox Simulator gameplay (Pet Simulator, Muscle Legends, Wall Simulator), corridor wall HP, break animations, and wall respawns are **client-side instances**.
   - When Player A breaks Wall 1, it shatters and disappears **only for Player A**. Other players see their own local wall states.
3. **Global Synchronized Boss & KotH Events**:
   - The **Titan World Boss Wall** and **King of the Hill (KotH)** arena are shared server-wide events: all players in the server interact with the same boss/hill in real-time.
4. **Continuous Input Polling (Mobile & Desktop Parity)**:
   - Players can attack continuously by holding down Left Mouse Click or tapping/holding the mobile screen button.
   - Attacking while walking forward, backward, or strafing must be 100% fluid with zero movement stoppage.
5. **Headless Rojo Architecture**:
   - All code resides in `.luau` files in the repository. The game compiles into `HammerSimulator.rbxl` via CLI.
   - No scripts are hand-coded inside Roblox Studio's editor to prevent performance drops.
6. **Graceful Data Persistence (`ProfileService` / `DataStoreService`)**:
   - All player progress is automatically saved to Roblox cloud DataStores on server exit, player leave, and every 5-minute auto-save loop, with session locking against item duplication.
7. **Zero Visual Bloat / 60 FPS Low-Spec Optimization**:
   - Stylized low-poly aesthetic with untextured smooth surfaces, vertex colors, and lightweight particle bursts.
   - Compatibility / Voxel lighting fallback so low-end phones and laptops run at locked 60 FPS.

---

## 3. World Layout: Unified Seamless World

The world is arranged as an expansive, vibrant open-air hub encircled by rugged low-poly mountain cliffs and floating cartoon clouds:

```
+---------------------------------------------------------------------------------+
|                                                                                 |
|   [ PARKOUR OBBY ARENA ]          [ TITAN BOSS WALL ARENA ]                     |
|   - Stepping Stones               - Giant 5,000 HP Wall                         |
|   - Narrow Balance Beams          - 5-Min Countdown Display                     |
|   - Laser Barriers & Trampoline   - Top Damager Podium                          |
|   - Golden Summit (+Wins)                                                       |
|                                                                                 |
|                        +-----------------------+                                |
|                        |   CENTRAL PLAZA HUB   |                                |
|                        | - Spawn Points        |                                |
|                        | - Hammer Shop Stalls  |                                |
|                        | - Rebirth Altar       |                                |
|                        | - Leaderboards        |                                |
|                        +-----------------------+                                |
|                                                                                 |
|   [ TRAINING ROCKS MEADOW ]       [ KING OF THE HILL ARENA ]                    |
|   - Granite Rock (Tier 1)         - Natural Crater Encircled by Rocks           |
|   - Crystal Rock (Tier 2)         - Elevated Mound with Gentle Slope            |
|   - Magma Rock (Tier 3)           - Glowing Summit (+Points/Coins)              |
|                                   - PvP Baseball Bat Sumo                       |
|                                                                                 |
|                        +-----------------------+                                |
|                        | WALL BARRIER CORRIDORS|                                |
|                        | Zone 1: Wood (250 HP) |                                |
|                        | Zone 2: Stone (750 HP)|                                |
|                        | Zone 3: Iron (2K HP)  |                                |
|                        | Zone 4: Diamond (5K HP|                                |
|                        | Zone 5: Gold (15K HP) |                                |
|                        | Zone 6: Obsidian (50K)|                                |
|                        | Final Win Zone Trophy |                                |
|                        +-----------------------+                                |
+---------------------------------------------------------------------------------+
```

### 3.1 Zone Breakdown
1. **Central Plaza & Spawn**:
   - Safe zone with no combat damage.
   - Low-poly trees, bushes, and cozy wooden stalls for the **Hammer Merchant** and **Upgrades Booth**.
   - Holographic Leaderboards displaying Top Strength, Top Wins, and Top Rebirths.
2. **Training Rocks Meadow**:
   - Interactive training boulders with proximity zones.
   - Standing near or clicking a training rock auto-swings your hammer to train Strength:
     - *Granite Rock*: 0 Strength Req (x1.0 Multiplier)
     - *Crystal Rock*: 500 Strength Req (x2.5 Multiplier)
     - *Magma Rock*: 2,500 Strength Req (x5.0 Multiplier)
3. **Wall Barrier Corridors**:
   - 6 progressive barrier gates gating access to higher coin zones:
     - **Zone 1: Wood District** (250 HP) -> Reward: 50 Coins
     - **Zone 2: Stone District** (750 HP) -> Reward: 200 Coins
     - **Zone 3: Iron District** (2,000 HP) -> Reward: 600 Coins
     - **Zone 4: Diamond District** (5,000 HP) -> Reward: 1,800 Coins
     - **Zone 5: Gold District** (15,000 HP) -> Reward: 6,000 Coins
     - **Zone 6: Obsidian District** (50,000 HP) -> Reward: 20,000 Coins + 1 Win Trophy
   - Reaching the end teleports the player back to spawn with a celebratory celebration banner.
4. **Titan World Boss Wall (Merged Event)**:
   - Positioned in a designated coliseum adjacent to the corridors.
   - Recurring 5-minute timer.
   - 1-minute battle phase where the 5,000 HP Titan appears.
   - All players in the server can strike it together. Live damage tracker updates top damagers.
   - Top damage dealer receives: **+50 Strength**, **+2,500 Coins**, and a server-wide broadcast announcement.
5. **King of the Hill (KotH Arena)**:
   - Encircled by towering natural rock cliffs with knock-off gaps.
   - Features an elevated central hill (2.3m high with walkable 30° slopes).
   - Standing on the summit awards **+1 Point & +20 Coins every second**.
   - PvP Baseball Bat Combat is active here: swinging knocks rival players soaring down the slopes or off into the abyss.
   - First player to reach **50 Points** wins **+3,000 Coins and +1 Win**!
6. **Parkour Obby Course**:
   - Floating obstacle course hovering above the clouds.
   - Stage 1: Floating stepping stones.
   - Stage 2: Narrow balance pipes.
   - Stage 3: Pulsing red neon laser hurdles.
   - Stage 4: Launch trampoline pads.
   - Checkpoint pads turn neon green upon touch; falling respawns player at their latest checkpoint.
   - Reaching the Golden Summit awards **+5 Wins and +2,500 Coins**.

---

## 4. Core Progression Systems & Economy

### 4.1 Leaderstats & Player Attributes
Every player holds these synchronized leaderstats values:
- `Strength` (int): Determines damage dealt per hammer strike.
- `Coins` (int): Primary currency for purchasing hammer tiers.
- `Wins` (int): Earned by clearing Zone 6, winning KotH, or conquering the Obby.
- `Rebirths` (int): Resets Strength in exchange for permanent +50% multiplier per rebirth.

### 4.2 Hammer Progression Tiers
| Tier | Hammer Name | Strength Multiplier | Slash Damage | Coin Cost |
| :---: | :--- | :---: | :---: | :---: |
| 0 | 🪵 Wooden Mallet | 1.0x | 25 | Free (Default) |
| 1 | 🪨 Stone Sledge | 1.5x | 60 | 250 Coins |
| 2 | ⛓️ Iron Breaker | 2.5x | 160 | 1,000 Coins |
| 3 | 💎 Diamond Crusher | 4.5x | 450 | 5,000 Coins |
| 4 | 👑 Golden Pulverizer | 8.0x | 1,200 | 25,000 Coins |
| 5 | ✨ Emerald Destroyer | 15.0x | 3,000 | 100,000 Coins |
| 6 | 🌋 Obsidian Annihilator | 30.0x | 8,000 | 500,000 Coins |

### 4.3 Rebirth System Formula
- **Requirement**: `500 * (Rebirths + 1)^1.8` Strength.
- **Cost**: `2,000 * (Rebirths + 1)^1.5` Coins.
- **Benefit**: Permanent `+50% Strength Gain Multiplier` per rebirth, exclusive Rebirth Chat Tag, and unlocking high-tier training rocks.

---

## 5. Weapon & Combat Mechanics

### 5.1 Hammer Smashing (PvE & Wall Breaking)
- **Controls**: Click or Hold Left Mouse Button / Tap mobile screen.
- **Animation**: R15 overhead heavy slam animation with tactile anticipation and follow-through.
- **Impact Effects**:
  - Ground crack decal & stone debris particle emitter.
  - Floating 3D damage numbers (e.g., `-160 HP`).
  - Screen shake (subtle 0.1s impulse).
- **Movement Invariant**: Attacking while running/walking forward maintains 100% velocity without movement hitches.

### 5.2 Baseball Bat Bonk & Sumo Knockback (PvP)
- **Equipping**: Automatically equipped upon entering the KotH arena, or selected via Hotbar Key 2.
- **Mechanics**:
  - Horizontal side swing animation.
  - Generous 120° forward detection cone (range: 7 studs).
  - Target receives high-arc velocity impulse via `LinearVelocity` or `VectorForce`:
    ```lua
    local launchDirection = (targetPos - playerPos).Unit + Vector3.new(0, 0.85, 0)
    targetHumanoidRootPart.AssemblyLinearVelocity = launchDirection.Unit * (45 + attackerStrength * 0.1)
    ```
  - Target enters a ragdoll / tumbling airborne state for 1.5s until landing, then stands back up.
  - Knocking a target off the island into the void kills/respawns them at the arena perimeter.

---

## 6. Interactive Gamemodes & Live Events

### 6.1 Titan World Boss Wall (Server Event)
- **Cycle**: Runs every 5 minutes automatically via `BossWallService`.
- **State Machine**:
  - `COOLDOWN` (4 minutes): Holographic timer above boss pedestal counts down.
  - `INCOMING` (15 seconds): Red beacon flashes; announcement banners alert all players.
  - `ACTIVE` (1 minute): 5,000 HP Titan Wall emerges from the ground with fiery aura.
  - `DEFEATED` / `EXPIRED`: Awards top damager and resets cycle.
- **Damage Contribution Tracking**:
  - Server maintains `DamageMap[Player] = totalDamage`.
  - When HP reaches 0: Top damager receives Grand Prize (+50 Strength, +2,500 Coins) and crown particle aura.

### 6.2 King of the Hill (Area Mode)
- **Location**: Enclosed natural stone crater with central raised hill.
- **Capture Zone**: `ZonePlus` trigger covering the elevated summit ($Y \ge 7$ studs above crater floor).
- **Point Ticker**: Server checks every 1.0 second. If uncontested or held by a dominant player, increments score and awards Coins.
- **Victory Condition**: First to 50 points triggers round victory celebration and resets scores.

### 6.3 Parkour Obby (Obstacle Course)
- **Modular Stages**: Stepping stones -> Narrow balance pipes -> Red neon kill bricks -> High-jump bounce pads.
- **Checkpoint System**:
  - Stepping on a checkpoint stores `Stage` in player session and turns pad green.
  - Touching a hazard or falling below $Y = -20$ studs automatically resets player to their highest checkpoint.
  - Golden Summit trophy awards Wins and Coins on touch.

---

## 7. User Interface & Visual Design (Stitch / Lilita One)

### 7.1 Visual Style Guidelines
- **Font**: Universal bold rounded font (**`Lilita One`** / `SourceSansBold`).
- **Color Palette**:
  - Primary Accent: Golden Yellow (`#FFD600`) with hard black outline.
  - Danger / Boss: Deep Crimson (`#E53935`).
  - Cash / Success: Mint Green (`#00E676`).
  - Stat Chips: Dark translucent slate (`rgba(20, 24, 32, 0.75)`) with 12px rounded corners.

### 7.2 Core HUD Elements
```
+---------------------------------------------------------------------------------+
| [LEAVE]                                                    [TAB: LEADERBOARD]   |
|                                                                                 |
|                        [ Zone 1: Wood District ]                                |
|                        [========= 250 / 250 HP =========]                       |
|                                                                                 |
|                                                                                 |
|                                                                                 |
|                                                                                 |
|                                                                                 |
| [💪 1,250 Strength]                                              [⭐ UPGRADES]  |
| [✨ 3 Rebirths]                                                  [🔨 HAMMERS]   |
| [💰 $4,500 Cash]                                                 [🔄 REBIRTH]   |
| [🏆 12 Wins]                                                     [🏠 HOME]      |
+---------------------------------------------------------------------------------+
```
- **Contextual Visibility**:
  - Top-Center Wall HP Bar & Zone Banner **only shows up when near corridor walls or attacking walls**. It automatically hides in the Obby and King of the Hill.
  - Mobile Jump and Attack buttons are placed at bottom-right with large touch hitboxes.

---

## 8. Headless Rojo Project Structure

```
HammerSimulator/
├── default.project.json           # Rojo project configuration
├── src/
│   ├── server/                     # ServerScriptService
│   │   ├── ServerInit.server.luau  # Main server bootstrapping
│   │   ├── Services/
│   │   │   ├── DataService.luau    # Player DataStore & auto-saving
│   │   │   ├── StatsService.luau   # Strength, Coins, Wins, Rebirths calculations
│   │   │   ├── WallService.luau    # Wall barrier verification & rewards
│   │   │   ├── BossWallService.luau# 5-minute Titan Boss Wall cycle
│   │   │   ├── KotHService.luau    # King of the Hill zone & sumo scoring
│   │   │   └── ObbyService.luau    # Checkpoint tracking & Summit rewards
│   │
│   ├── client/                     # StarterPlayer/StarterPlayerScripts
│   │   ├── ClientInit.client.luau  # Main client initialization
│   │   ├── Controllers/
│   │   │   ├── CharacterController.luau # Smooth attack while walking & input
│   │   │   ├── CombatController.luau    # Visual swings, sound, debris fx
│   │   │   ├── WallController.luau      # Local wall instances & break fx
│   │   │   ├── KotHController.luau      # KotH visual beacon & point HUD
│   │   │   └── ObbyController.luau      # Checkpoint indicators & hazard detection
│   │
│   ├── gui/                        # StarterGui
│   │   ├── HUD.luau                # Stitch HUD overlay generator
│   │   ├── Modals/
│   │   │   ├── ShopUI.luau         # Hammer purchase shop
│   │   │   ├── UpgradesUI.luau     # Strength & Speed upgrades
│   │   │   └── RebirthUI.luau      # Rebirth confirmation modal
│   │
│   └── shared/                     # ReplicatedStorage
│       ├── Configs/
│       │   ├── HammerConfig.luau   # Hammer tiers, costs, multipliers
│       │   ├── WallConfig.luau     # Wall HP, zone names, rewards
│       │   └── GameConstants.luau  # Timers, cooldowns, jump powers
│       ├── Modules/
│       │   ├── Signal.luau         # Lightweight event dispatcher
│       │   ├── NumberFormatter.luau# Formats numbers (1.2K, 3.5M, 10B)
│       │   └── ZonePlus.luau       # Accurate zone detection
│       └── Remotes/
│           └── RemoteEvents.luau   # Auto-created network remotes
```

---

## 9. Low-Spec Development Workflow (Anti-Lag Protocol)

To eliminate device lag and allow coding on lower-spec hardware without crashing:

1. **Rojo Headless Build**:
   - Write all code in Antigravity / code editor.
   - Run in terminal:
     ```bash
     rojo build -o HammerSimulator.rbxl
     ```
   - Roblox Studio stays **completely closed** during code editing.
2. **Toolbox & Asset Sourcing**:
   - When new low-poly props (trees, rocks, signs) or free models are desired:
     - Open a blank Studio place.
     - Grab assets from Toolbox.
     - Right click -> **Save to File...** -> save as `.rbxm` into `assets/models/`.
     - Rojo automatically syncs them into the compiled game.
3. **Smooth Testing in Roblox Player**:
   - Publish to a private test place via Studio (`Alt + P`), then join and playtest in the **Roblox Player client** at smooth 60 FPS instead of heavy Studio playtest mode.

---

## 10. Step-by-Step Build Order

When the user initiates the build, execution proceeds in this verified sequence:

1. **Phase 1: Project Scaffolding & Rojo Configuration**
   - Initialize `default.project.json` and directory structure.
   - Establish `ReplicatedStorage` shared configuration modules (`HammerConfig`, `WallConfig`, `GameConstants`).
2. **Phase 2: Server Services & DataStore Persistence**
   - Implement `DataService` (cloud saving for Strength, Coins, Wins, Rebirths, Inventory).
   - Implement `StatsService` (server-side stat increments, multipliers, and leaderstats).
3. **Phase 3: Client Character Controller & Weapon Mechanics**
   - Build `CharacterController` supporting continuous attack while walking.
   - Implement Hammer strike impact (debris particles, floating text, sound).
   - Implement Baseball Bat Sumo combat (knockback physics, ragdoll launch, recovery).
4. **Phase 4: Wall Barrier System (Corridors 1-6)**
   - Create client-sided wall instances, damage tracking, and break dissolve effects.
   - Create Win Zone trophy collision with automatic spawn teleport.
5. **Phase 5: Unified Titan Boss Wall Live Event**
   - Implement 5-minute timer state machine in `BossWallService`.
   - Implement real-time server damage tracking and Top Damager prize distribution (+50 Strength).
6. **Phase 6: Dedicated King of the Hill & Obby Arenas**
   - Build KotH hill capture zone with point scoring and sumo knock-off perimeter.
   - Build Parkour Obby with checkpoints, laser hazards, and Golden Summit.
7. **Phase 7: Google Stitch Styled Roblox HUD & Menus**
   - Generate ScreenGui HUD with Lilita One font, dynamic Wall HP bar, stat chips, and launcher modals (Hammers, Upgrades, Rebirth).
8. **Phase 8: Validation, Compilation, & Headless Export**
   - Build into `HammerSimulator.rbxl` and verify 0 errors.

---
*End of Master Design Specification.*
