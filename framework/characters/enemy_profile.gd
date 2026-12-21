extends Resource

const PursuitProfile := preload("res://framework/characters/pursuit_profile.gd")
const AttackProfile := preload("res://framework/characters/attack_profile.gd")

@export_range(1, 100, 1) var max_hp := 4
## Minimum ordinary damage in one hit to cancel windup. Freeze cancels independently.
@export_range(1, 100, 1) var interrupt_threshold := 2
@export var pursuit: PursuitProfile = PursuitProfile.new()
@export var attack: AttackProfile = AttackProfile.new()
