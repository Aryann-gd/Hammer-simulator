extends Node

## Centralized GameStats Singleton
## Manages player stats, balanced economy tiers, save/load, and signals.

## Formats integer into standard shorthand string (e.g. 1.2K, 3.4M, 5.0B)
static func format_number(n: int) -> String:
	if n >= 1000000000:
		return "%.1fB" % (float(n) / 1000000000.0)
	elif n >= 1000000:
		return "%.1fM" % (float(n) / 1000000.0)
	elif n >= 1000:
		return "%.1fK" % (float(n) / 1000.0)
	return str(n)

signal stats_updated
signal strength_changed(new_val: int)
signal speed_changed(new_speed: float)
signal coins_changed(new_val: int)
signal wins_changed(new_val: int)
signal rebirths_changed(new_val: int)
signal hammer_changed(tier: int)
signal treadmill_status_changed(active: bool, rate: int)
signal floating_text_requested(text: String, world_pos: Vector3, color: Color)

const SINGLEPLAYER_SAVE_PATH = "user://singleplayer_save.cfg"
const LEGACY_SAVE_PATH = "user://save_data.cfg"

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

const REBIRTH_THRESHOLDS = [500, 2000, 8000, 25000, 75000, 200000]

# --- Core Player Stats ---
var strength: int = 0
var coins: int = 0
var wins: int = 0
var rebirths: int = 0

var hammer_tier: int = 0
var owned_hammers: Array = [0]
var strength_purchases: int = 0
var speed_purchases: int = 0
const BASE_WALK_SPEED: float = 4.5
var slash_cooldown: float = 0.35

# Treadmill Status
var is_on_treadmill: bool = false
var treadmill_rate: int = 0
var treadmill_timer: float = 0.0

# Auto-save timer
var auto_save_timer: float = 0.0
const AUTO_SAVE_INTERVAL: float = 30.0


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	# Passive treadmill training (passive strength gain removed per rule: strength only upgrades via money purchases)
	if is_on_treadmill and treadmill_rate > 0:
		treadmill_timer += delta
		if treadmill_timer >= 1.0:
			treadmill_timer -= 1.0
			var coin_gain = int(treadmill_rate * get_rebirth_multiplier())
			add_coins(coin_gain)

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


## Record wall win with arbitrary amount
func add_win(amount: int = 1) -> void:
	wins += max(1, amount)
	wins_changed.emit(wins)
	stats_updated.emit()


## Dummy stamina consumer for backward compatibility (stamina removed)
func consume_stamina(_amount: float = 1.0) -> bool:
	return true


## Sets treadmill state
func set_treadmill(active: bool, rate: int = 1) -> void:
	is_on_treadmill = active
	treadmill_rate = rate if active else 0
	treadmill_timer = 0.0
	treadmill_status_changed.emit(is_on_treadmill, treadmill_rate)


## Checks if a hammer tier is owned
func is_hammer_owned(tier: int) -> bool:
	return tier == 0 or owned_hammers.has(tier)


## Equips an already owned hammer without losing any other owned hammers
func equip_hammer(tier: int) -> bool:
	if is_hammer_owned(tier) and HAMMER_DATA.has(tier):
		hammer_tier = tier
		hammer_changed.emit(hammer_tier)
		stats_updated.emit()
		save_game()
		return true
	return false


## Purchases hammer tier if player has enough coins, keeping it permanently owned
func buy_hammer_upgrade(tier: int) -> bool:
	if not HAMMER_DATA.has(tier):
		return false
	if is_hammer_owned(tier):
		return equip_hammer(tier)
	var cost: int = HAMMER_DATA[tier]["cost"]
	if coins >= cost:
		coins -= cost
		if not owned_hammers.has(tier):
			owned_hammers.append(tier)
		hammer_tier = tier
		coins_changed.emit(coins)
		hammer_changed.emit(hammer_tier)
		stats_updated.emit()
		save_game()
		var sm_h = get_node_or_null("/root/SoundManager")
		if sm_h: sm_h.play_sfx("levelup", 0.04)
		return true
	return false


## Calculates dynamic strength upgrade cost that increases after each strength purchase
func get_strength_upgrade_cost(amount: int) -> int:
	var base = 10 if amount == 1 else 25
	var inc = 3 if amount == 1 else 8
	return base + (strength_purchases * inc)


## Buys permanent strength upgrade (+1 or +3) with money, increasing cost after each purchase
func buy_strength_upgrade(amount: int, custom_cost: int = -1) -> bool:
	if amount != 1 and amount != 3:
		return false
	var cost = custom_cost if custom_cost > 0 else get_strength_upgrade_cost(amount)
	if coins >= cost:
		coins -= cost
		strength += amount
		strength_purchases += 1
		coins_changed.emit(coins)
		strength_changed.emit(strength)
		stats_updated.emit()
		save_game()
		var sm_str = get_node_or_null("/root/SoundManager")
		if sm_str: sm_str.play_sfx("levelup", 0.04)
		return true
	return false


## Calculates current player walk speed based on speed upgrades
func get_walk_speed() -> float:
	return BASE_WALK_SPEED + (float(speed_purchases) * 0.5)


## Calculates dynamic speed upgrade cost that increases after each speed purchase
func get_speed_upgrade_cost() -> int:
	return 15 + (speed_purchases * 5)


## Buys permanent speed upgrade (+0.5 Walk Speed) with money
func buy_speed_upgrade() -> bool:
	var cost = get_speed_upgrade_cost()
	if coins >= cost:
		coins -= cost
		speed_purchases += 1
		coins_changed.emit(coins)
		speed_changed.emit(get_walk_speed())
		stats_updated.emit()
		save_game()
		var sm_spd = get_node_or_null("/root/SoundManager")
		if sm_spd: sm_spd.play_sfx("levelup", 0.04)
		return true
	return false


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
	strength = 0
	coins = 0
	strength_purchases = 0
	speed_purchases = 0
	rebirths_changed.emit(rebirths)
	strength_changed.emit(strength)
	coins_changed.emit(coins)
	speed_changed.emit(get_walk_speed())
	stats_updated.emit()
	save_game()
	var sm_reb = get_node_or_null("/root/SoundManager")
	if sm_reb: sm_reb.play_sfx("levelup", 0.06, 2.0)
	return true


## Save data to disk (Only saves when in singleplayer mode)
func save_game() -> void:
	var nm = get_node_or_null("/root/NetworkManager")
	if nm and nm.is_multiplayer:
		# Do NOT save multiplayer session stats into singleplayer save data
		return
	save_singleplayer_data()


## Saves persistent singleplayer progression
func save_singleplayer_data() -> void:
	var config = ConfigFile.new()
	config.set_value("player", "strength", strength)
	config.set_value("player", "coins", coins)
	config.set_value("player", "wins", wins)
	config.set_value("player", "rebirths", rebirths)
	config.set_value("upgrades", "hammer_tier", hammer_tier)
	config.set_value("upgrades", "owned_hammers", owned_hammers)
	config.set_value("upgrades", "strength_purchases", strength_purchases)
	config.set_value("upgrades", "speed_purchases", speed_purchases)
	var err = config.save(SINGLEPLAYER_SAVE_PATH)
	if err != OK:
		push_warning("Failed to save singleplayer data: %d" % err)


## Load data from disk (Loads singleplayer progression)
func load_game() -> void:
	load_singleplayer_data()


## Loads persistent singleplayer progression
func load_singleplayer_data() -> void:
	var config = ConfigFile.new()
	var path_to_load = SINGLEPLAYER_SAVE_PATH
	if not FileAccess.file_exists(SINGLEPLAYER_SAVE_PATH) and FileAccess.file_exists(LEGACY_SAVE_PATH):
		path_to_load = LEGACY_SAVE_PATH

	var err = config.load(path_to_load)
	if err != OK:
		return
	strength = config.get_value("player", "strength", 0)
	coins = config.get_value("player", "coins", 0)
	wins = config.get_value("player", "wins", 0)
	rebirths = config.get_value("player", "rebirths", 0)
	hammer_tier = config.get_value("upgrades", "hammer_tier", 0)

	var loaded_hammers = config.get_value("upgrades", "owned_hammers", [0])
	if loaded_hammers is Array:
		owned_hammers = loaded_hammers
	else:
		owned_hammers = [0]
	if not owned_hammers.has(0):
		owned_hammers.append(0)
	if not owned_hammers.has(hammer_tier):
		owned_hammers.append(hammer_tier)
	for i in range(hammer_tier + 1):
		if not owned_hammers.has(i):
			owned_hammers.append(i)

	strength_purchases = config.get_value("upgrades", "strength_purchases", strength)
	speed_purchases = config.get_value("upgrades", "speed_purchases", 0)
	speed_changed.emit(get_walk_speed())
	hammer_changed.emit(hammer_tier)
	strength_changed.emit(strength)
	coins_changed.emit(coins)
	wins_changed.emit(wins)
	rebirths_changed.emit(rebirths)
	stats_updated.emit()


## Resets runtime match stats for multiplayer (multiplayer starts fresh and never sees or touches singleplayer data)
func reset_multiplayer_match_stats() -> void:
	strength = 0
	coins = 0
	wins = 0
	rebirths = 0
	hammer_tier = 0
	owned_hammers = [0]
	strength_purchases = 0
	speed_purchases = 0
	speed_changed.emit(get_walk_speed())
	hammer_changed.emit(0)
	strength_changed.emit(0)
	coins_changed.emit(0)
	wins_changed.emit(0)
	rebirths_changed.emit(0)
	stats_updated.emit()


## Resets all progression walls for a new run (called on win trophy or return to lobby)
func respawn_all_walls() -> void:
	for w in get_tree().get_nodes_in_group("walls"):
		if is_instance_valid(w) and w.has_method("respawn"):
			w.respawn()
	if ResourceLoader.exists("res://scripts/wall.gd"):
		var WallScript = load("res://scripts/wall.gd")
		if WallScript and WallScript.has_method("update_all_walls_progression"):
			WallScript.update_all_walls_progression(get_tree())
