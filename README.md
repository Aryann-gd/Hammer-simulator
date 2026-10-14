# 🔨 Hammer Simulator (Wall Breaking Simulator)

A 3D single-player simulator built in **Godot 4.5.1** (GL Compatibility Mode) inspired by Roblox's *Break Wall Simulator*. 

Players train strength on treadmills, smash through escalating tiers of walls arranged in a rocky canyon corridor, collect coins, purchase hammer and stamina upgrades, and rebirth to earn permanent multipliers.

---

## 🎮 Gameplay Overview

1. **Train Passive Strength**: Step onto treadmills in the lobby to passively generate Strength per second.
2. **Break Walls**: Walk up to walls in the mining canyon corridor and left-click to swing your hammer. Deal damage equal to `Strength × Hammer Multiplier`.
3. **Earn Rewards**: Breaking walls grants Coins, Strength, and Wins.
4. **Upgrade Equipment**: Visit the physical Upgrade Shop booth or click the Shop button to buy shiny hammer tiers (which dynamically change the color and shine of your hammer model) and stamina upgrades.
5. **Rebirth**: When reaching Strength thresholds, rebirth to reset base stats in exchange for a permanent **+25% multiplier** on all future gains.
6. **Return & Respawn**: Click the "🏠 Return to Lobby" HUD button or walk back out of the mining canyon to reset all walls for another run.

---

## 🕹️ Controls

| Action | Primary Key / Input | Notes |
| :--- | :--- | :--- |
| **Move** | `W`, `A`, `S`, `D` or Arrow Keys | Moves relative to third-person camera direction |
| **Rotate Camera** | Right-Click Drag / Mouse Capture | 360° horizontal yaw and vertical tilt |
| **Zoom Camera** | Mouse Scroll Wheel Up / Down | SpringArm camera distance adjustment |
| **Reset Camera** | `C` key | Snaps camera back to default angle |
| **Slash / Swing** | Left Mouse Button | Swings hammer; costs 1 Stamina; damages active wall |
| **Jump** | `Spacebar` | Standard jump (also allows jumping off treadmills) |
| **Open / Close Shop** | `E` key or HUD Button | Proximity prompt at physical shop or HUD button |
| **Close Menu** | `Escape` key | Dismisses active modal UI |

---

## 🏗️ Project Architecture & File Structure

```
robloxcopy/
├── new-game-project/
│   ├── project.godot                  # Godot 4.5.1 project configuration & Autoloads
│   ├── Scenes/
│   │   ├── lobby.tscn                 # Main game world scene
│   │   ├── character.tscn             # Player character prefab (3D model, rig, camera)
│   │   ├── wall.tscn                  # Wall prefab with in-world 3D health bar & particles
│   │   ├── normal_treadmill.tscn      # Treadmill prefab with 3D status badge
│   │   ├── hud.tscn                   # CanvasLayer UI HUD (stats, stamina, rebirth, lobby btn)
│   │   ├── shop_ui.tscn               # Upgrade shop modal (Hammer & Stamina tabs)
│   │   ├── floating_text.tscn         # Billboard 3D floating damage & coin numbers
│   │   └── boundary rock.tscn         # Rock clusters for environment boundaries
│   ├── scripts/
│   │   ├── game_stats.gd              # Core game stats, tier configs, save/load system
│   │   ├── Global_script.gd           # Project Autoload singleton (inherits game_stats.gd)
│   │   ├── character.gd               # Player movement, camera-relative control, slash logic
│   │   ├── camPivot.gd                # SpringArm3D orbit camera and gesture controls
│   │   ├── wall.gd                    # Wall HP, damage response, 3D health bar, break effects
│   │   ├── wall_manager.gd            # Spawns & tracks linear wall sequence, auto-resets
│   │   ├── treadmill.gd               # Passive strength gain, rebirth locks, belt UV animation
│   │   ├── shop.gd                    # Upgrade shop purchase validation & card rendering
│   │   ├── shop_trigger.gd            # Proximity Area3D trigger & 3D prompt for shop booth
│   │   ├── rebirth_manager.gd         # Rebirth coordinator & threshold milestones
│   │   ├── hud.gd                     # Real-time UI updates, stats cards, button hooks
│   │   └── floating_text.gd           # Animated 3D popups for damage/coins
│   └── assets/
│       ├── models/                    # 3D models (Character with animations, Treadmill)
│       └── sounds/                    # Audio assets (walking.wav, pickup.wav)
├── prd.md                             # Initial product requirements document
├── rule.md                            # Development rules & implementation sequence
└── README.md                          # Comprehensive project documentation
```

---

## ⚙️ Core Systems In-Depth

### 1. Stats & Persistence (`game_stats.gd` / `Global_script.gd`)
* Registered as the primary autoload singleton (`GlobalScript`).
* Centralizes player data:
  * `strength`: Current base player strength.
  * `coins`: Currency earned from breaking walls, spent in the shop.
  * `wins`: Total walls destroyed.
  * `rebirths`: Total rebirths performed.
  * `hammer_tier`: Current equipped hammer tier (0–6).
  * `stamina_tier`: Current stamina upgrade level (0–4).
* **Save / Load System**:
  * Saves automatically to `user://save_data.cfg` every 30 seconds, upon rebirth, and on every shop purchase.
  * Uses Godot's built-in `ConfigFile` API for cross-platform reliability.

### 2. Player Controller & Actions (`character.gd`)
* **Camera-Relative Movement**: Translates WASD/Arrow key vectors according to the active camera yaw so forward always points in the direction the camera is facing.
* **Smooth Orientation**: Rotates the character body smoothly towards the direction of movement using `lerp_angle`.
* **Hammer Swing**:
  * Consumes 1 Stamina per swing.
  * Plays the built-in `"slash"` AnimationPlayer track.
  * Casts a forward detection query (`find_wall_in_front()`) to identify the closest active wall within 4.2 meters.
* **Dynamic Hammer Mesh**:
  * Finds the hammer mesh attached to the character's right-hand bone (`Armature/Skeleton3D/mixamorig1_RightHand/handle`).
  * Dynamically modifies material surface index 1 to match the equipped tier's color, roughness, metallic sheen, and emission glow.
* **Treadmill Movement**:
  * When stationary on a treadmill, the character plays the `"walk"` animation in place while training.
  * Players can walk or jump off the treadmill at any time without getting stuck.

### 3. Wall Breaking System (`wall.gd`, `wall.tscn`, `wall_manager.gd`)
* **Placement**: Walls spawn in a linear sequence starting directly between the two rock formations at `Vector3(22.5, 0.0, 4.0)` and extend along the rocky mining canyon ($+X$ axis).
* **In-World 3D Health Bar**:
  * Health bars are mounted directly on the wall in 3D world space (not cluttering the player's 2D UI).
  * Consists of a dark background frame, a green health fill mesh that scales proportionally to remaining HP, and a billboard text label.
  * Features visual color shifts: **Green** ($>50\%$), **Orange** ($25\%–50\%$), and **Red** ($<25\%$).
* **Damage Feedback**:
  * Hit impact tween: Wall shrinks slightly on impact and bounces back.
  * Spawns red floating damage numbers.
  * On break: Emits debris particles, plays audio, awards coins and strength, and shrinks before disappearing.
* **Auto-Regeneration**:
  * Walls automatically reset when the player clicks **"🏠 Return to Lobby"** or walks back out of the mining canyon ($X < 17.5$).

### 4. Balanced Economy Table

#### Walls:
| Tier | Wall Name | Max HP | Strength Reward | Coin Reward | Color Appearance |
| :---: | :--- | :---: | :---: | :---: | :--- |
| **0** | Wood Wall | 15 | +5 | +10 | Brown Wood |
| **1** | Stone Wall | 60 | +20 | +40 | Gray Stone |
| **2** | Iron Wall | 250 | +80 | +150 | Metallic Silver |
| **3** | Diamond Wall | 1,000 | +300 | +600 | Cyan Glowing Diamond |
| **4** | Gold Wall | 4,000 | +1,200 | +2,500 | Shiny Gold |
| **5** | Obsidian Wall | 15,000 | +5,000 | +10,000 | Deep Purple Obsidian |

#### Hammer Upgrades:
| Tier | Name | Damage Multiplier | Cost | Color / Finish |
| :---: | :--- | :---: | :---: | :--- |
| **0** | Wooden Hammer | **1x** | Free | Brown Wood |
| **1** | Iron Hammer | **2x** | 50 Coins | Metallic Gray |
| **2** | Gold Hammer | **5x** | 250 Coins | Polished Gold |
| **3** | Diamond Hammer | **12x** | 1,000 Coins | Glowing Cyan Blue |
| **4** | Ruby Hammer | **30x** | 5,000 Coins | Glowing Ruby Red |
| **5** | Emerald Hammer | **75x** | 20,000 Coins | Glowing Emerald Green |
| **6** | Obsidian Hammer | **200x** | 80,000 Coins | Glowing Deep Violet |

#### Treadmills:
| Tier | Name | Strength / Sec | Unlock Requirement |
| :---: | :--- | :---: | :---: |
| **1x** | Normal Treadmill | **+3 / s** | Free (0 Rebirths) |
| **2x** | Blue Treadmill | **+15 / s** | Unlocked at 3 Rebirths |
| **3x** | Gold Treadmill | **+50 / s** | Unlocked at 6 Rebirths |

#### Stamina Upgrades:
| Level | Max Stamina | Slash Cooldown | Cost |
| :---: | :---: | :---: | :---: |
| **Lv.1** | 15 | 0.80s | Free |
| **Lv.2** | 30 | 0.60s | 75 Coins |
| **Lv.3** | 60 | 0.40s | 350 Coins |
| **Lv.4** | 100 | 0.25s | 1,500 Coins |
| **Lv.5** | 200 | 0.15s | 6,000 Coins |

*Stamina regenerates at a rate of 3.0 points per second.*

#### Rebirth System:
* **Thresholds**: 500 $\rightarrow$ 2,000 $\rightarrow$ 8,000 $\rightarrow$ 25,000 $\rightarrow$ 75,000 $\rightarrow$ 200,000 Strength.
* **Perks**: Permanent **+25% multiplier** per rebirth on all Strength and Coin gains. Keeps unlocked hammer tiers and treadmill access.

---

## 🛠️ Requirements & Setup

1. **Engine**: [Godot Engine 4.5.1 Stable](https://godotengine.org) (or 4.4+).
2. **Renderer**: Compatibility Mode (`gl_compatibility` / OpenGL ES 3.0 / ANGLE).
3. **Running the Game**:
   * Open the Godot Engine project manager.
   * Import or browse to `robloxcopy/new-game-project/project.godot`.
   * Press **F5** (or click the **Play** button at the top-right) to launch `lobby.tscn`.
