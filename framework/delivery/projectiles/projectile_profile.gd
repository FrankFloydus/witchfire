extends Resource
## Edit a .tres file to change an existing spell, including its world effects.
const Defaults := preload("res://framework/delivery/projectiles/projectile_defaults.gd")
const ChargeResponse := preload("res://framework/combat/damage/charge_response.gd")

@export var id: StringName
@export var projectile: PackedScene
@export var impact: PackedScene
@export_range(0.0, 1.0, 0.01) var impact_offset := 0.027
@export_range(0.1, 10.0, 0.01) var impact_duration := 0.69
@export var defaults := Defaults.new():
	set(value):
		defaults = value if value else Defaults.new()
@export var charge: ChargeResponse
@export_group("Payload overrides (zero inherits)")
@export_range(0., 96., .1, "suffix:m/s") var speed_override := 0.
@export_range(0, 200) var damage_override := 0
@export_range(0., 60., .1, "suffix:m") var reach_override := 0.

## Writes stay local to the payload, even when both wrists share defaults.
var speed: float:
	get:
		return speed_override if speed_override > 0. else defaults.speed
	set(value):
		speed_override = value

var damage: int:
	get:
		return damage_override if damage_override > 0 else defaults.damage
	set(value):
		damage_override = value

var reach: float:
	get:
		return reach_override if reach_override > 0. else defaults.reach
	set(value):
		reach_override = value
