@tool
extends "res://game/ui/hud/slider.gd"

func _update_label(_value: float = 0.0) -> void:
	super(_value)
	if is_node_ready() and suffix != "%":
		$Readout.text = String.num(value, step_decimals(step)) + suffix
