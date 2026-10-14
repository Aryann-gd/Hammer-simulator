
## IMPLEMENTATION ORDER (FOLLOW STRICTLY)
1. **Read & Understand**: Read all existing files, summarize what exists
2. **GameStats Autoload**: Create the singleton for stats, save/load system
3. **Player Controller**: Movement + camera + input handling (preserve existing animations)
4. **Player Actions**: Slash logic, stamina system, trigger hammer animation
5. **Wall Scene & Logic**: Create wall prefab, HP system, breaking, rewards
6. **Wall Manager**: Arrange walls in sequence, tier progression, respawn
7. **HUD**: Create UI showing all stats, wall HP bar, instructions
8. **Floating Text**: Damage numbers and coin popups
9. **Treadmill**: Passive strength gain, multiplier tiers, unlock logic
10. **Shop System**: Shop trigger area, shop UI, hammer upgrades (color change), stamina upgrades
11. **Rebirth System**: Rebirth button, thresholds, reset logic, permanent multipliers
12. **Save/Load**: Persist all data
13. **Polish**: Sounds, visual feedback, screen shake, testing

## IMPORTANT RULES
- Always read existing files before modifying them
- Never delete working code without explanation and asking first
- Use Godot 4.5.1 compatible syntax (@export, @onready, CharacterBody3D, etc.)
- Test that scenes can load without errors after each major change
- Provide clear instructions on what to do in the Godot editor manually 
  (e.g., "Add an Area3D node named 'ShopTrigger'", "Set the material color to gold", 
   "Connect the 'body_entered' signal to this script")
- If something requires manual editor setup, explain it step by step with node paths
- Use signals over direct references where possible for clean architecture
- Keep scripts modular — one responsibility per script
- Comment every function with what it does

## START NOW
Begin by reading the project structure and all existing files. Then provide a summary of what 
exists and your plan for implementation. Wait for my confirmation before making changes.