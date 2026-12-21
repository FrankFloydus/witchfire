extends "res://lab/fingers/sustained/volley.gd"

func explode(at: Vector3) -> void:
	# The study lifts the chest above normal floor height before death.
	_effect(shatter, at, death_duration)
	slain.emit()
