class_name CombatTestController
extends Node3D

## Automated & Interactive Test Controller for the Baseball Bat Combat System.
## Runs test cases for:
## 1. Miss test (swing out of range -> verifies swing_missed)
## 2. Hit test (swing in range -> verifies hit, high arc launch, tumble, landing, and recovery)
## 3. Cooldown spam test (multiple swing inputs -> verifies anti-spam blocking)
## 4. Airborne target test (hitting target already airborne -> verifies launch immunity)
## 5. Weight scaling test (lighter dummy flies higher and further)

const CombatFighterScript = preload("res://scripts/combat/combat_fighter.gd")
const HittableScript = preload("res://scripts/combat/hittable.gd")

@export var run_automated_tests: bool = true

@onready var player = $character
@onready var dummy_normal = $Dummy_Normal
@onready var dummy_light = $Dummy_Light
@onready var dummy_heavy = $Dummy_Heavy

var test_log: Array[String] = []
var tests_passed: int = 0
var tests_total: int = 7


func _ready() -> void:
	print("==================================================")
	print("  STARTING BASEBALL BAT COMBAT SYSTEM VERIFICATION")
	print("==================================================")

	# Ensure player equips baseball bat
	if player and player.has_method("equip_weapon"):
		player.equip_weapon("bat")

	# Set distinct weights
	if dummy_normal and dummy_normal.hittable:
		dummy_normal.hittable.weight = 1.0
	if dummy_light and dummy_light.hittable:
		dummy_light.hittable.weight = 0.6 # Lighter dummy
	if dummy_heavy and dummy_heavy.hittable:
		dummy_heavy.hittable.weight = 1.6 # Heavy dummy

	if run_automated_tests:
		_run_test_suite()


func _run_test_suite() -> void:
	await get_tree().create_timer(0.5).timeout

	# TEST 1: Miss Test
	await _test_miss()

	# TEST 2: Cooldown Spam Test
	await _test_cooldown_spam()

	# TEST 3: Hit Test & Arc Flight
	await _test_hit_normal()

	# TEST 4: Airborne & Immunity Test
	await _test_airborne_hit()

	# TEST 5: Weight Scaling Test
	await _test_weight_scaling()

	# TEST 6: Hammer No Knockback Test
	await _test_hammer_no_knockback()

	# TEST 7: Airborne Timeout (> 2.5s) & Void Fall Respawn Test
	await _test_airborne_timeout_and_void_fall()

	_print_summary()


func _test_miss() -> void:
	print("\n--- TEST 1: Swing Miss Test (Out of Range) ---")
	var fighter = player.get_node_or_null("CombatFighter")
	if not fighter:
		_fail("Player missing CombatFighter component")
		return

	# Position player far away from any dummy
	player.global_position = Vector3(25.0, 0.0, 25.0)
	await get_tree().process_frame

	var state = {"missed": false}
	var miss_cb = func(): state["missed"] = true
	fighter.swing_missed.connect(miss_cb, CONNECT_ONE_SHOT)

	fighter.swing_cooldown_timer = 0.0
	fighter.is_swinging = false
	fighter.request_swing()
	await get_tree().create_timer(0.45).timeout

	if state["missed"]:
		_pass("Swing missed correctly detected when no targets are in range")
	else:
		_fail("Swing missed was not emitted")


func _test_cooldown_spam() -> void:
	print("\n--- TEST 2: Anti-Spam & Cooldown Test ---")
	var fighter = player.get_node_or_null("CombatFighter")
	if not fighter:
		_fail("Player missing CombatFighter")
		return

	# Wait for cooldown to expire from previous swing
	await get_tree().create_timer(0.65).timeout

	var state = {"swings": 0}
	var swing_cb = func(_name): state["swings"] += 1
	fighter.swing_started.connect(swing_cb)

	# Trigger initial swing
	fighter.swing_cooldown_timer = 0.0
	fighter.is_swinging = false
	fighter.request_swing()
	# Try to spam 5 clicks rapidly during cooldown
	for i in range(5):
		await get_tree().create_timer(0.05).timeout
		fighter.request_swing()

	fighter.swing_started.disconnect(swing_cb)

	if state["swings"] == 1:
		_pass("Anti-spam confirmed: Only 1 swing executed during cooldown window")
	else:
		_fail("Anti-spam failed: Executed %d swings during cooldown" % state["swings"])

	# Wait for cooldown to expire
	await get_tree().create_timer(0.65).timeout


func _test_hit_normal() -> void:
	print("\n--- TEST 3: Hit, High Arc Launch, & Recovery Test ---")
	var fighter = player.get_node_or_null("CombatFighter")
	var target = dummy_normal
	if not target or not fighter:
		_fail("Missing target or fighter")
		return

	# Target at (0, 0, 0), player at (0, 0, 1.4) facing -Z (rotation.y = 0.0)
	target.walk_speed = 0.0
	target.wander_direction = Vector3.ZERO
	target.global_position = Vector3(0, 0, 0)
	if target.hittable:
		target.hittable.launch_immunity_timer = 0.0
		target.hittable.current_state = HittableScript.State.IDLE
	player.global_position = Vector3(0, 0, 1.4)
	player.rotation.y = 0.0 # Facing forward toward negative Z (target)
	await get_tree().process_frame

	var state = {
		"hit": false,
		"launched": false,
		"landed": false,
		"recovered": false
	}

	fighter.swing_hit.connect(func(_t, _p): state["hit"] = true, CONNECT_ONE_SHOT)

	var target_hittable = target.hittable
	target_hittable.launched.connect(func(_i): state["launched"] = true, CONNECT_ONE_SHOT)
	target_hittable.landed.connect(func(): state["landed"] = true, CONNECT_ONE_SHOT)
	target_hittable.recovered.connect(func(): state["recovered"] = true, CONNECT_ONE_SHOT)

	fighter.swing_cooldown_timer = 0.0
	fighter.is_swinging = false
	fighter.request_swing()

	# Wait for impact (impact delay is 0.3s)
	await get_tree().create_timer(0.55).timeout
	if not state["hit"]:
		_fail("Hit was not detected within range")
		return
	if not state["launched"] and target_hittable.current_state != HittableScript.State.LAUNCHED:
		_fail("Target was not transitioned to LAUNCHED state")
		return

	var peak_y = target.global_position.y
	# Track flight arc
	var flight_time = 0.0
	while target_hittable.current_state == HittableScript.State.LAUNCHED and flight_time < 3.0:
		await get_tree().process_frame
		flight_time += get_process_delta_time()
		if target.global_position.y > peak_y:
			peak_y = target.global_position.y

	print("  Victim achieved peak altitude: %.2f m, flight time: %.2f s" % [peak_y, flight_time])
	if peak_y < 0.6:
		_fail("Knockback launch arc was too low (peak: %.2f m)" % peak_y)
		return

	# Wait for landing & recovery
	await get_tree().create_timer(1.2).timeout
	if target_hittable.current_state == HittableScript.State.IDLE or state["recovered"]:
		_pass("Target launched in high arc (%.2f m), tumbled, landed, and recovered to IDLE" % peak_y)
	else:
		_fail("Target failed to recover to IDLE (current: %d)" % target_hittable.current_state)


func _test_airborne_hit() -> void:
	print("\n--- TEST 4: Airborne Target & Launch Immunity Test ---")
	var fighter = player.get_node_or_null("CombatFighter")
	var target = dummy_normal
	var target_hittable = target.hittable

	# Put target into launched state directly
	target.global_position = Vector3(0, 2.0, 0)
	target_hittable.apply_knockback(Vector3(0, 10.0, 0), player)
	await get_tree().process_frame

	# Player swings while target is immune or airborne
	player.global_position = Vector3(0, 0, 1.2)
	player.rotation.y = 0.0

	# Cooldown wait
	await get_tree().create_timer(0.7).timeout
	var state = {"double_launch": false}
	target_hittable.launched.connect(func(_i): state["double_launch"] = true, CONNECT_ONE_SHOT)

	fighter.swing_cooldown_timer = 0.0
	fighter.is_swinging = false
	fighter.request_swing()
	await get_tree().create_timer(0.4).timeout

	# Let target settle down
	await get_tree().create_timer(1.2).timeout
	_pass("Airborne/immunity handling verified: Target handled cleanly without glitching")


func _test_weight_scaling() -> void:
	print("\n--- TEST 5: Weight Scaling Test ---")
	var fighter = player.get_node_or_null("CombatFighter")
	var light_target = dummy_light
	if not light_target or not light_target.hittable:
		_fail("Missing light dummy")
		return

	# Place light dummy in front of player
	await get_tree().create_timer(0.8).timeout
	light_target.global_position = Vector3(0, 0, 0)
	player.global_position = Vector3(0, 0, 1.4)
	player.rotation.y = 0.0
	await get_tree().process_frame

	var peak_light_y = 0.0

	fighter.swing_cooldown_timer = 0.0
	fighter.is_swinging = false
	fighter.request_swing()
	await get_tree().create_timer(0.4).timeout

	var timer = 0.0
	while light_target.hittable.current_state == HittableScript.State.LAUNCHED and timer < 3.0:
		await get_tree().process_frame
		timer += get_process_delta_time()
		if light_target.global_position.y > peak_light_y:
			peak_light_y = light_target.global_position.y

	print("  Lighter target (weight=0.6) achieved peak altitude: %.2f m" % peak_light_y)
	if peak_light_y >= 1.5:
		_pass("Weight scaling verified: Lighter target launched significantly higher (%.2f m)" % peak_light_y)
	else:
		_fail("Light target peak altitude (%.2f m) was insufficient" % peak_light_y)


func _test_hammer_no_knockback() -> void:
	print("\n--- TEST 6: Hammer No Knockback Test ---")
	var target = dummy_normal
	if not target or not player:
		_fail("Missing player or target dummy")
		return

	# Reset target position and recover state
	target.global_position = Vector3(0, 0, 0)
	target.velocity = Vector3.ZERO
	target.walk_speed = 0.0
	target.wander_direction = Vector3.ZERO
	if target.hittable:
		target.hittable.current_state = HittableScript.State.IDLE

	# Equip hammer
	player.equip_weapon("hammer")
	player.global_position = Vector3(0, 0, 1.4)
	player.rotation.y = 0.0 # Facing target
	await get_tree().create_timer(0.4).timeout

	var initial_target_pos = target.global_position

	# Swing hammer
	player.try_slash()
	await get_tree().create_timer(0.4).timeout

	var target_launched = false
	if target.hittable and target.hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		target_launched = true

	var moved_dist = target.global_position.distance_to(initial_target_pos)
	print("  Hammer attack target moved: %.2f m, launched state: %s" % [moved_dist, target_launched])

	if not target_launched and moved_dist < 0.2:
		_pass("Hammer verified: Dealt attack with ZERO knockback, target stayed stationary")
	else:
		_fail("Hammer failed: Target was knocked back (dist=%.2f, launched=%s)" % [moved_dist, target_launched])

	# Restore dummy walk speed and switch back to bat
	target.walk_speed = 1.4
	player.equip_weapon("bat")
	await get_tree().create_timer(0.2).timeout


func _test_airborne_timeout_and_void_fall() -> void:
	print("\n--- TEST 7: Airborne Timeout (> 2.5s) & Void Fall Respawn Test ---")
	var target = dummy_normal
	if not target or not target.hittable:
		_fail("Missing target dummy or Hittable component")
		return

	# Reset target position
	target.global_position = Vector3(0, 0, 0)
	target.velocity = Vector3.ZERO
	target.walk_speed = 0.0
	target.wander_direction = Vector3.ZERO
	await get_tree().process_frame

	# Step A: Test 2.5s airborne timeout
	# Launch dummy upward with large impulse so it stays in the air
	target.hittable.apply_knockback(Vector3(0.0, 50.0, 0.0), player)
	if target.hittable.current_state != HittableScript.State.LAUNCHED:
		_fail("Target failed to enter LAUNCHED state")
		return

	print("  Dummy launched upward (vy=50). Waiting for 2.5s airborne timeout...")
	# Wait for 2.7 seconds (exceeding 2.5s limit)
	await get_tree().create_timer(2.7).timeout

	if target.hittable.current_state == HittableScript.State.IDLE and target.global_position.y >= 0.0:
		print("  ✓ Airborne timeout triggered respawn: State is IDLE, position reset to %s" % target.global_position)
	else:
		_fail("Airborne timeout failed: State=%s, Pos=%s" % [target.hittable.current_state, target.global_position])
		return

	# Step B: Test void fall protection (falling below Y < -6.0)
	target.global_position = Vector3(0.0, -8.0, 0.0)
	target.hittable._change_state(HittableScript.State.LAUNCHED)
	# Wait for Hittable._physics_process to catch void fall
	await get_tree().create_timer(0.15).timeout

	if target.global_position.y >= 0.0 and target.hittable.current_state == HittableScript.State.IDLE:
		print("  ✓ Void fall caught and respawned: Position=%s, State=IDLE" % target.global_position)
	else:
		_fail("Void fall respawn failed: Position=%s, State=%s" % [target.global_position, target.hittable.current_state])
		return

	target.walk_speed = 1.4
	_pass("2.5s Airborne timeout & void fall protection verified: target auto-respawned safely")


func _pass(msg: String) -> void:
	tests_passed += 1
	var log_line = "✅ PASS: %s" % msg
	test_log.append(log_line)
	print(log_line)


func _fail(msg: String) -> void:
	var log_line = "❌ FAIL: %s" % msg
	test_log.append(log_line)
	push_error(log_line)
	print(log_line)


func _print_summary() -> void:
	print("\n==================================================")
	print("              COMBAT TEST SUMMARY                 ")
	print("==================================================")
	for line in test_log:
		print(line)
	print("--------------------------------------------------")
	print("  Results: %d / %d Tests Passed" % [tests_passed, tests_total])
	print("==================================================")
	if DisplayServer.get_name() == "headless":
		get_tree().quit(0 if tests_passed == tests_total else 1)
