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
   - 4.1 Leaderstats & Player Attributes
   - 4.2 Hammer Progression Tiers
   - 4.3 Rebirth System Formula
   - 4.4 DataStore & Cloud Persistence Architecture (Anti-Loss Safeguards)
5. [Weapon & Combat Mechanics](#5-weapon--combat-mechanics)
   - 5.1 Hammer Smashing (PvE & Wall Breaking)
   - 5.2 Baseball Bat Bonk & Sumo Knockback (PvP)
   - 5.3 Server Anti-Cheat & Sanity Validation
6. [Interactive Gamemodes & Live Events](#6-interactive-gamemodes--live-events)
   - 6.1 Titan World Boss Wall (Server Event)
   - 6.2 King of the Hill (Area Mode)
   - 6.3 Parkour Obby (Obstacle Course)
7. [User Interface, Audio & Monetization](#7-user-interface-audio--monetization)
   - 7.1 Visual Style Guidelines (Lilita One)
   - 7.2 Core HUD Elements & Stitch Layout
   - 7.3 Mobile Touch Controls & Multi-Resolution Scaling
   - 7.4 Sound Effects (SFX) Blueprint
   - 7.5 Promo Code Redemption System
   - 7.6 Gamepass & Monetization Architecture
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

### 4.4 DataStore & Cloud Persistence Architecture (Anti-Loss / Disconnect Safeguards)
Player data safety is critical in simulator economies. The persistence engine utilizes a **4-layer defense architecture**:

1. **Layer 1: Instant Disconnect Save (`Players.PlayerRemoving`)**:
   - The 5-minute timer is purely a background checkpoint.
   - The moment a player disconnects for *any* reason (WiFi loss, mobile battery died, Alt+F4, ragequit, or kick), the cloud server instantly fires `PlayerRemoving`.
   - The server writes their live stats to the DataStore immediately before unloading their session.
2. **Layer 2: Server Shutdown Protection (`game:BindToClose`)**:
   - When a server is shutting down (e.g. game update, maintenance, server restart), Roblox yields up to **30 seconds** for `BindToClose`.
   - The server iterates through all active players and forces a synchronous save for everyone before closing.
3. **Layer 3: Exponential Backoff Retry Loop (`pcall`)**:
   - Every DataStore transaction is wrapped in a protected call with a 3-attempt retry loop:
     ```lua
     local function safeSave(player, data)
         for attempt = 1, 3 do
             local success, err = pcall(function()
                 PlayerDataStore:SetAsync("UID_" .. player.UserId, data)
             end)
             if success then return true end
             task.wait(attempt * 0.5) -- 0.5s, 1.0s, 1.5s backoff
         end
         warn("CRITICAL: Failed to save data for " .. player.Name)
         return false
     end
     ```
4. **Layer 4: Session-Locking (`ProfileService` Pattern)**:
   - Prevents item duplication and rollbacks when players rapidly hop servers.
   - Server 2 cannot load the player's profile until Server 1 has safely saved and released the session lock.
5. **Data Schema Structure**:
   ```lua
   PlayerData = {
       Version = 1,
       Strength = 0,
       Coins = 0,
       Wins = 0,
       Rebirths = 0,
       EquippedHammer = 0,
       OwnedHammers = { [0] = true },
       ObbyStage = 0,
       RedeemedCodes = {},
       Settings = { SFX = true, Music = true, ScreenShake = true }
   }
   ```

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

### 5.3 Server Anti-Cheat & Sanity Validation
To ensure fair gameplay and protect the simulator economy from Lua script executors and auto-clicker exploits:
1. **Never Trust the Client**:
   - The client never passes damage amounts or stat increments to the server.
   - The client only fires an intent remote: `Remotes.RequestAttack:FireServer(targetType, targetId)`.
   - The server computes true damage based on server-stored `EquippedHammer` and active multipliers.
2. **Attack Rate Limiting**:
   - Strict 0.22-second cooldown per attack request (~4.5 attacks/second max).
   - Any remote invocation exceeding this threshold is silently dropped at the server boundary with negligible CPU cost.
3. **Proximity & Distance Checks**:
   - For all wall strikes and training rock interactions:
     ```lua
     local distance = (character.PrimaryPart.Position - targetPart.Position).Magnitude
     if distance > 15.0 then
         return -- Reject remote: Exploiter is too far away
     end
     ```
4. **Obby Sequence Validation**:
   - Checkpoint updates require sequential progression: `newCheckpoint == currentCheckpoint + 1`.
   - Direct teleports to the Golden Summit are rejected; the player is snapped back to their last legitimate checkpoint.
5. **WalkSpeed & Physics Integrity**:
   - Character `WalkSpeed` is strictly managed server-side. Speed modifications by clients are flagged or clamped.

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

## 7. User Interface, Audio & Monetization

### 7.1 Visual Style Guidelines (Lilita One)
- **Font**: Universal bold rounded font (**`Lilita One`** / `SourceSansBold`).
- **Color Palette**:
  - Primary Accent: Golden Yellow (`#FFD600`) with hard black outline.
  - Danger / Boss: Deep Crimson (`#E53935`).
  - Cash / Success: Mint Green (`#00E676`).
  - Stat Chips: Dark translucent slate (`rgba(20, 24, 32, 0.75)`) with 12px rounded corners.

### 7.2 Core HUD Elements & Stitch Layout
```
+---------------------------------------------------------------------------------+
| [CODES] [SETTINGS]                                         [TAB: LEADERBOARD]   |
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
  - Home button teleports the player back to Central Spawn instantly (disabled during active KotH combat to prevent combat-logging).

### 7.3 Mobile Touch Controls & Multi-Resolution Scaling
Roblox mobile and tablet players make up over 60% of the player base. The interface is engineered with complete cross-platform parity:
1. **Dynamic Action Buttons**:
   - On touch devices (`UserInputService.TouchEnabled`), custom on-screen touch buttons appear:
     - **Hammer Swing Button**: Generous 72x72 dp circular button placed ergonomically next to the jump button. Supports both rapid taps and continuous hold.
     - **Weapon Toggle**: Quickly switch between Hammer and Bat when in KotH arena.
   - Buttons have active spring animation (scales to 0.92 on press, rebounds to 1.0 on release).
2. **Multi-Resolution UI Scaling**:
   - Root UI uses `UIAspectRatioConstraint` and scale-based dimensions (`UDim2.new(scaleX, 0, scaleY, 0)`).
   - Global `UIScale` controller dynamically adjusts interface density based on screen viewport:
     - Compact Phones (< 700 px width): `UIScale.Scale = 0.85`
     - Desktop / Console (1080p): `UIScale.Scale = 1.0`
     - High-Res Tablets & 4K Displays: `UIScale.Scale = 1.25`
3. **Touch Target Sizing**:
   - All interactive modal buttons (Close buttons, Buy buttons, Tabs) adhere to a minimum 44x44 dp hitbox to prevent accidental mis-touches.

### 7.4 Sound Effects (SFX) Blueprint
Sound effects provide vital kinetic satisfaction for a simulator. All audio is triggered via `SoundService` with spatial attenuation:

| Action / Event | Sound Description | Pitch Variation | Volume |
| :--- | :--- | :---: | :---: |
| **Hammer Swing** | Quick air whoosh / swish | 0.95 – 1.05 | 0.4 |
| **Hammer Impact (Wood)** | Solid wooden mallet thud | 0.90 – 1.10 | 0.7 |
| **Hammer Impact (Stone/Metal)** | Heavy rock crack / metallic clink | 0.95 – 1.05 | 0.8 |
| **Wall Shatter** | Loud crumbling rubble + glass shatter chime | 1.00 | 0.9 |
| **Coin Collect** | Crisp chime / cash register ring | 0.98 – 1.05 | 0.6 |
| **Baseball Bat Bonk** | Cartoon hollow wooden "BONK" | 0.90 – 1.10 | 0.85 |
| **KotH Launch Impulse** | Gale wind launch whoosh | 1.00 | 0.7 |
| **Titan Boss Horn** | Deep brass horn (triggers 15s before spawn) | 1.00 | 1.0 |
| **Titan Boss Defeat** | Echoing victory orchestral sting | 1.00 | 0.9 |
| **Obby Checkpoint** | Harmonious sparkle arpeggio chime | 1.00 | 0.5 |
| **Summit Win Trophy** | Confetti cannon pop + triumph fanfare | 1.00 | 0.85 |
| **Rebirth Fanfare** | Celestial chord burst + chime swell | 1.00 | 0.9 |

- Settings modal allows players to independently toggle **SFX Mute** and **Music Mute**, persisted in their cloud profile.

### 7.5 Promo Code Redemption System
- **Entry Point**: A prominent Star / Code button in the HUD opens the `CodesUI` modal.
- **Redemption Flow**:
  1. Player types code into text box and clicks "REDEEM".
  2. Client fires `Remotes.RedeemCode:FireServer(codeText)`.
  3. Server normalizes to uppercase, checks `CodesConfig.luau`, and verifies against `PlayerData.RedeemedCodes`.
  4. If valid, awards bonuses, marks code as redeemed, and triggers celebratory green floating text `+500 Coins!`.
  5. If invalid or already claimed, displays red notification `Code Already Redeemed!` or `Invalid Code`.
- **Default Launch Day Codes**:
  - `RELEASE`: +500 Coins, +100 Strength
  - `HAMMER`: +250 Coins
  - `TITAN`: +500 Strength, +1 Win

### 7.6 Gamepass & Monetization Architecture
Monetization follows fair, rewarding simulator conventions via Roblox `MarketplaceService`:
1. **Passive Multiplier Gamepasses**:
   - `2x Strength` (Gamepass ID placeholder): Permanently doubles all strength gained from training rocks & hammer hits.
   - `2x Coins` (Gamepass ID placeholder): Permanently doubles coins awarded from wall breaking and KotH score ticks.
   - `VIP Prestige` (Gamepass ID placeholder): Exclusive golden `[VIP]` chat tag, golden nameplate, unique Golden Mallet skin, and permanent +25% stat boost.
   - `Fast Auto-Clicker` (Gamepass ID placeholder): Unlocks an in-game HUD toggle that auto-swings the hammer continuously at max rate without finger holding.
2. **Developer Products (Consumables)**:
   - Coin Bundles: Small (+5,000), Medium (+50,000), Massive (+500,000).
   - Win Bundles: +5 Wins, +25 Wins.
3. **Safe Receipt Processing**:
   - Uses `MarketplaceService.ProcessReceipt` callback with DataStore transaction logging to ensure players never lose Robux on network drops.

---

## 8. Headless Rojo Project Structure

```
HammerSimulator/
├── default.project.json           # Rojo project configuration
├── src/
│   ├── server/                     # ServerScriptService
│   │   ├── ServerInit.server.luau  # Main server bootstrapping
│   │   ├── Services/
│   │   │   ├── DataService.luau    # Player DataStore & auto-saving (disconnect/shutdown safe)
│   │   │   ├── StatsService.luau   # Strength, Coins, Wins, Rebirths calculations
│   │   │   ├── WallService.luau    # Wall barrier verification & rewards
│   │   │   ├── BossWallService.luau# 5-minute Titan Boss Wall cycle
│   │   │   ├── KotHService.luau    # King of the Hill zone & sumo scoring
│   │   │   ├── ObbyService.luau    # Checkpoint tracking & Summit rewards
│   │   │   ├── CodesService.luau   # Promo code validation & redemption
│   │   │   └── MonetizationService.luau # Gamepass & developer product processing
│   │
│   ├── client/                     # StarterPlayer/StarterPlayerScripts
│   │   ├── ClientInit.client.luau  # Main client initialization
│   │   ├── Controllers/
│   │   │   ├── CharacterController.luau # Smooth attack while walking & input polling
│   │   │   ├── CombatController.luau    # Visual swings, sound, debris fx
│   │   │   ├── WallController.luau      # Local wall instances & break fx
│   │   │   ├── KotHController.luau      # KotH visual beacon & point HUD
│   │   │   ├── ObbyController.luau      # Checkpoint indicators & hazard detection
│   │   │   └── SoundController.luau     # Client audio playback & spatial effects
│   │
│   ├── gui/                        # StarterGui
│   │   ├── HUD.luau                # Stitch HUD overlay generator (Lilita One)
│   │   ├── Modals/
│   │   │   ├── ShopUI.luau         # Hammer purchase shop
│   │   │   ├── UpgradesUI.luau     # Strength & Speed upgrades
│   │   │   ├── RebirthUI.luau      # Rebirth confirmation modal
│   │   │   ├── CodesUI.luau        # Promo code redemption modal
│   │   │   └── SettingsUI.luau     # Audio mute & graphics options
│   │
│   └── shared/                     # ReplicatedStorage
│       ├── Configs/
│       │   ├── HammerConfig.luau   # Hammer tiers, costs, multipliers
│       │   ├── WallConfig.luau     # Wall HP, zone names, rewards
│       │   ├── GameConstants.luau  # Timers, cooldowns, jump powers
│       │   ├── CodesConfig.luau    # Promo codes & reward definitions
│       │   ├── GamepassConfig.luau # Gamepass IDs, dev products & perks
│       │   └── SoundConfig.luau    # Sound asset IDs, volume & pitch curves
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
7. **Phase 7: Google Stitch Styled Roblox HUD, Audio & Modals**
   - Generate ScreenGui HUD with Lilita One font, dynamic Wall HP bar, stat chips, and mobile touch buttons.
   - Launcher modals for Hammer Shop, Upgrades, Rebirth, Promo Codes (`CodesUI`), and Settings (`SettingsUI`).
   - Implement `SoundController` hooked to `SoundConfig` for tactile swing, impact, bonk, and celebration audio.
8. **Phase 8: Monetization & Community Codes**
   - Implement `CodesService` (server verification, launch codes `RELEASE`, `HAMMER`, `TITAN`).
   - Implement `MonetizationService` (2x Strength, 2x Coins, VIP chat perks, developer product receipt validation).
9. **Phase 9: Validation, Compilation, & Headless Export**
   - Build into `HammerSimulator.rbxl` via Rojo CLI and verify 0 errors.

---
*End of Master Design Specification.*

