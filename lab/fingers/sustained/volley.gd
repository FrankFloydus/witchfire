extends "res://game/abilities/shared/spellbook.gd"
## Only impacts that take health from an enemy count toward sight rewards.
signal void_hit(target: Node)

func _contact(flight: Flight, hit: Dictionary) -> void:
	var target: Node = hit.collider
	var direct: bool = flight.spell.id == &"void" and target.is_in_group(&"enemies")
	var before: int = target.hp if direct else 0
	super._contact(flight, hit)
	if direct and is_instance_valid(target) and target.hp < before:
		void_hit.emit(target)
