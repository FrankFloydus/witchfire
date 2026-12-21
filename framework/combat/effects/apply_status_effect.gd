@tool
class_name ApplyStatusEffect
extends "res://framework/combat/effects/effect_definition.gd"
const Status := preload("res://framework/combat/statuses/status_definition.gd")

@export var status: Status
## Zero inherits the status default. Override on a unique application resource.
@export_range(0., 60., .01, "or_greater", "suffix:s") var duration_override := 0.

## Also used by direct callers such as the Performance Lab.
var duration: float:
	get:
		return status.default_duration if status and duration_override == 0. else duration_override
	set(value):
		duration_override = value

func problem() -> String:
	if not status:
		return "missing status definition"
	if not is_finite(duration_override) or duration_override < 0.:
		return "invalid status duration override"
	return status.problem()

func key() -> StringName:
	return StringName("status/" + String(status.id))

func resolve() -> Snapshot:
	return Resolved.new(status, duration)

class Resolved extends Snapshot:
	var status: Status
	var duration: float

	func _init(definition: Status, seconds: float) -> void:
		status = definition
		duration = seconds

	func for_contact() -> Snapshot:
		return Resolved.new(status, duration)
