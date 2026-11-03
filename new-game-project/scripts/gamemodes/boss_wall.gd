extends StaticBody3D

## Boss Wall Forwarder
## Represents the giant Titan Wall in group "walls" and routes damage to the arena controller.

var is_dead: bool = false
var is_active: bool = true

func take_damage(dmg: int) -> void:
	var arena = get_parent()
	if arena:
		if arena.has_method("take_damage"):
			arena.take_damage(dmg)
		elif arena.has_method("take_boss_damage"):
			arena.take_boss_damage(dmg)

