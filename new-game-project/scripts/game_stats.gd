extends Node

## Centralized GameStats Singleton
## Manages player stats, balanced economy tiers, save/load, and signals.

signal stats_updated
signal strength_changed(new_val: int)
signal coins_changed(new_val: int)
signal wins_changed(new_val: int)
signal rebirths_changed(new_val: int)
signal stamina_changed(current: float, max_stamina: float)
signal hammer_changed(tier: int)
signal stamina_tier_changed(tier: int)
signal treadmill_status_changed(active: bool, rate: int)
signal floating_text_requested(text: String, world_pos: Vector3, color: Color)

const SAVE_PATH = "user://save_data.cfg"

# --- Balanced Economy Tier Configurations ---
const HAMMER_DATA = {
	0: {"name": "Wooden Hammer", "color": Color(0.48, 0.3, 0.16), "mult": 1.0, "cost": 0},
	1: {"name": "Iron Hammer", "color": Color(0.75, 0.75, 0.8), "mult": 2.0, "cost": 50},
	2: {"name": "Gold Hammer", "color": Color(1.0, 0.84, 0.0), "mult": 5.0, "cost": 250},
	3: {"name": "Diamond Hammer", "color": Color(0.0, 0.85, 1.0), "mult": 12.0, "cost": 1000},
	4: {"name": "Ruby Hammer", "color": Color(0.9, 0.1, 0.2), "mult": 30.0, "cost": 5000},
	5: {"name": "Emerald Hammer", "color": Color(0.1, 0.85, 0.25), "mult": 75.0, "cost": 20000},
	6: {"name": "Obsidian Hammer", "color": Color(0.35, 0.15, 0.55), "mult": 200.0, "cost": 80000}
}

const STAMINA_DATA = {
	0: {"name": "Stamina Lv.1", "max": 15.0, "cooldown": 0.8, "cost": 0},
	1: {"name": "Stamina Lv.2", "max": 30.0, "cooldown": 0.6, "cost": 75},
	2: {"name": "Stamina Lv.3", "max": 60.0, "cooldown": 0.4, "cost": 350},
	3: {"name": "Stamina Lv.4", "max": 100.0, "cooldown": 0.25, "cost": 1500},
	4: {"name": "Stamina Lv.5", "max": 200.0, "cooldown": 0.15, "cost": 6000}
}

const REBIRTH_THRESHOLDS = [500, 2000, 8000, 25000, 75000, 200000]

# --- Core Player Stats ---
var strength: int = 1
var coins: int = 0
var wins: int = 0
var rebirths: int = 0

var hammer_tier: int = 0
var stamina_tier: int = 0
var current_stamina: float = 15.0
var max_stamina: float = 15.0
var slash_cooldown: float = 0.8
var stamina_regen_rate: float = 3.0

# Treadmill Status
var is_on_treadmill: bool = false
var treadmill_rate: int = 0
var treadmill_timer: float = 0.0

# Auto-save timer
var auto_save_timer: float = 0.0
const AUTO_SAVE_INTERVAL: float = 30.0


func _ready() -> void:
	load_game()
	_apply_stamina_tier(stamina_tier)
	current_stamina = max_stamina


func _process(delta: float) -> void:
	# Stamina regeneration (fast & smooth)
	if current_stamina < max_stamina:
		current_stamina = min(max_stamina, current_stamina + stamina_regen_rate * delta)
		stamina_changed.emit(current_stamina, max_stamina)

	# Passive treadmill strength gain
	if is_on_treadmill and treadmill_rate > 0:
		treadmill_timer += delta
		if treadmill_timer >= 1.0:
			treadmill_timer -= 1.0
			var gain = int(treadmill_rate * get_rebirth_multiplier())
			add_strength(gain)

	# Auto-save check
	auto_save_timer += delta
	if auto_save_timer >= AUTO_SAVE_INTERVAL:
		auto_save_timer = 0.0
		save_game()


func request_floating_text(msg: String, pos: Vector3, col: Color = Color.WHITE) -> void:
	floating_text_requested.emit(msg, pos, col)


## Calculates damage player deals with current hammer & strength
func get_slash_damage() -> int:
	var mult: float = HAMMER_DATA[hammer_tier]["mult"]
	var base_dmg: float = float(strength) * mult
	return max(1, int(base_dmg))


## Calculates total permanent rebirth multiplier (+25% per rebirth)
func get_rebirth_multiplier() -> float:
	return 1.0 + (float(rebirths) * 0.25)


## Add strength with rebirth multiplier applied
func add_strength(amount: int) -> void:
	var mult: float = get_rebirth_multiplier()
	var final_str: int = max(1, int(float(amount) * mult))
	strength += final_str
	strength_changed.emit(strength)
	stats_updated.emit()


## Add coins with rebirth multiplier applied
func add_coins(amount: int) -> void:
	var mult: float = get_rebirth_multiplier()
	var final_coins: int = max(1, int(float(amount) * mult))
	coins += final_coins
	coins_changed.emit(coins)
	stats_updated.emit()


## Record wall win
func add_win() -> void:
	wins += 1
	wins_changed.emit(wins)
	stats_updated.emit()


## Spend stamina for slash. Returns true if successful.
func consume_stamina(amount: float = 1.0) -> bool:
	if current_stamina >= amount:
		current_stamina -= amount
		stamina_changed.emit(current_stamina, max_stamina)
		return true
	return false


## Sets treadmill state
func set_treadmill(active: bool, rate: int = 1) -> void:
	is_on_treadmill = active
	treadmill_rate = rate if active else 0
	treadmill_timer = 0.0
	treadmill_status_changed.emit(is_on_treadmill, treadmill_rate)


## Upgrades hammer tier if player has enough coins
func buy_hammer_upgrade(tier: int) -> bool:
	if tier <= hammer_tier or not HAMMER_DATA.has(tier):
		return false
	var cost: int = HAMMER_DATA[tier]["cost"]
	if coins >= cost:
		coins -= cost
		hammer_tier = tier
		coins_changed.emit(coins)
		hammer_changed.emit(hammer_tier)
		stats_updated.emit()
		save_game()
		return true
	return false


## Upgrades stamina tier if player has enough coins
func buy_stamina_upgrade(tier: int) -> bool:
	if tier <= stamina_tier or not STAMINA_DATA.has(tier):
		return false
	var cost: int = STAMINA_DATA[tier]["cost"]
	if coins >= cost:
		coins -= cost
		stamina_tier = tier
		_apply_stamina_tier(tier)
		coins_changed.emit(coins)
		stamina_tier_changed.emit(stamina_tier)
		stats_updated.emit()
		save_game()
		return true
	return false


func _apply_stamina_tier(tier: int) -> void:
	var data = STAMINA_DATA[tier]
	max_stamina = data["max"]
	slash_cooldown = data["cooldown"]
	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina)


## Gets required strength for next rebirth
func get_next_rebirth_cost() -> int:
	if rebirths < REBIRTH_THRESHOLDS.size():
		return REBIRTH_THRESHOLDS[rebirths]
	return int(REBIRTH_THRESHOLDS.back() * pow(2.5, rebirths - REBIRTH_THRESHOLDS.size() + 1))


## Check if rebirth is available
func can_rebirth() -> bool:
	return strength >= get_next_rebirth_cost()


## Execute Rebirth
func perform_rebirth() -> bool:
	if not can_rebirth():
		return false
	rebirths += 1
	strength = 1
	coins = 0
	current_stamina = max_stamina
	rebirths_changed.emit(rebirths)
	strength_changed.emit(strength)
	coins_changed.emit(coins)
	stats_updated.emit()
	save_game()
	return true


## Save data to disk
func save_game() -> void:
	var config = ConfigFile.new()
	config.set_value("player", "strength", strength)
	config.set_value("player", "coins", coins)
	config.set_value("player", "wins", wins)
	config.set_value("player", "rebirths", rebirths)
	config.set_value("upgrades", "hammer_tier", hammer_tier)
	config.set_value("upgrades", "stamina_tier", stamina_tier)
	var err = config.save(SAVE_PATH)
	if err != OK:
		push_warning("Failed to save game data: %d" % err)


## Load data from disk
func load_game() -> void:
	var config = ConfigFile.new()
	var err = config.load(SAVE_PATH)
	if err != OK:
		return
	strength = config.get_value("player", "strength", 1)
	coins = config.get_value("player", "coins", 0)
	wins = config.get_value("player", "wins", 0)
	rebirths = config.get_value("player", "rebirths", 0)
	hammer_tier = config.get_value("upgrades", "hammer_tier", 0)
	stamina_tier = config.get_value("upgrades", "stamina_tier", 0)
	_apply_stamina_tier(stamina_tier)
	stats_updated.emit()
