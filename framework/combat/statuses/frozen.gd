@tool
extends "res://framework/combat/statuses/status_definition.gd"
## Enemies can combine damage and freeze to skip the ordinary hurt flash.
func supports(target: Node) -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion() and target.has_method(&"apply_freeze")

func apply(target: Node, point: Vector3, right: bool, duration: float) -> void:
	if supports(target) and is_finite(duration) and duration > 0.:
		target.apply_freeze(point, right, duration)

func apply_with_damage(target: Node, point: Vector3, right: bool, duration: float, damage: int) -> bool:
	if damage <= 0 or not is_finite(duration) or duration <= 0.:
		return false
	if not supports(target) or not target.has_method(&"take_rime_hit"):
		return false
	target.take_rime_hit(damage, point, right, duration)
	return true
