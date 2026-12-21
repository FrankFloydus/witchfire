@tool
@abstract
class_name StatusDefinition
extends Resource
## Shared status behavior. Each receiver owns its active state and clock.
@export var id: StringName
@export_range(.01, 60., .01, "or_greater", "suffix:s") var default_duration := 1.

func problem() -> String:
	if String(id).strip_edges().is_empty():
		return "missing status id"
	if not is_finite(default_duration) or default_duration <= 0.:
		return "invalid default status duration"
	return ""

@abstract func supports(target: Node) -> bool

@abstract func apply(target: Node, point: Vector3, right: bool, duration: float) -> void

## Return true only if the receiver handled damage and the survivor effect together.
func apply_with_damage(_target: Node, _point: Vector3, _right: bool, _duration: float, _damage: int) -> bool:
	return false
