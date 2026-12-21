@tool
class_name DamageEffect
extends "res://framework/combat/effects/effect_definition.gd"

## Zero uses the projectile's charge curve or the live beam tick.
@export_range(0, 10000, 1, "or_greater") var fixed_damage := 0

func problem() -> String:
	return "negative damage override" if fixed_damage < 0 else ""

func key() -> StringName:
	return &"damage"

func resolve() -> Snapshot:
	return Resolved.new(fixed_damage)

class Resolved extends Snapshot:
	var fixed_damage: int

	func _init(amount: int) -> void:
		fixed_damage = amount

	func for_contact() -> Snapshot:
		return Resolved.new(fixed_damage)
