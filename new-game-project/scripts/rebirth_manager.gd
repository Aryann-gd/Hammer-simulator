extends Node

## Rebirth Manager
## Coordinates rebirth milestones, multipliers, stat resets, and celebratory feedback.

signal rebirth_milestone_reached(total_rebirths: int)

func can_rebirth() -> bool:
	return GlobalScript.can_rebirth()

func get_next_threshold() -> int:
	return GlobalScript.get_next_rebirth_cost()

func execute_rebirth() -> bool:
	var success = GlobalScript.perform_rebirth()
	if success:
		rebirth_milestone_reached.emit(GlobalScript.rebirths)
	return success
