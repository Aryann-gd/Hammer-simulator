class_name BatConfig
extends Resource

## Tunable configuration for the Baseball Bat Combat System.
## All combat balance values, timings, speeds, and gameplay constants live here.

@export_group("Launch & Knockback")
## Horizontal launch speed multiplier relative to player's run speed (default: 3.0x).
@export var launch_speed_horizontal_multiplier: float = 3.0

## Vertical launch speed multiplier relative to player's run speed (default: 1.5x).
@export var launch_speed_vertical_multiplier: float = 1.5

## Gravity multiplier while launched/airborne (default: 1.0).
@export var gravity_multiplier: float = 1.0

## Minimum upward launch angle in degrees (default: 35.0°).
@export var launch_angle_min_deg: float = 35.0

## Maximum upward launch angle in degrees (default: 45.0°).
@export var launch_angle_max_deg: float = 45.0

## Random angular spread in degrees (+/- spread, default: 5.0°).
@export var launch_angle_spread_deg: float = 5.0

## Launch immunity duration in seconds after landing to prevent chain-launches (default: 0.5s).
@export var launch_immunity_time: float = 0.5

@export_group("Timings & Range")
## Swing cooldown time in seconds; attacks cannot spam-hit (default: 0.6s).
@export var swing_cooldown: float = 0.6

## Maximum reach / hit distance of the baseball bat in meters (default: 2.0m).
@export var hit_range: float = 2.0

## Stun time added after the victim lands on the ground in seconds (default: 0.4s).
@export var stun_time_post_land: float = 0.4

## Hard cap on total victim control lock time in seconds (default: 3.0s).
@export var stun_time_max: float = 3.0

## Input buffer window in seconds (default: 0.15s).
@export var input_buffer_window: float = 0.15

@export_group("Game Feel & Cosmetics")
## Freeze duration on impact in seconds (default: 0.06s).
@export var hitstop_duration: float = 0.06

## Duration of camera shake in seconds (default: 0.15s).
@export var camera_shake_duration: float = 0.15

## Trauma/intensity of camera shake (default: 0.25).
@export var camera_shake_intensity: float = 0.25

## White flash duration on the struck victim in seconds (default: 0.1s).
@export var hit_flash_duration: float = 0.1

## Whether to spawn comic floating "BONK!" popups on hit.
@export var show_floating_bonk_text: bool = true
