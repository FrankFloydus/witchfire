extends RefCounted
## Per-emission snapshot. All events of a cast cycle share the same instance_id.
## No reference to the live Playback or mutable equip selection.
const Snapshot := preload("res://framework/combat/effects/resolved_effect.gd")
var instance_id: int
var caster: Node3D
var spell_id: String
var side: String
var motion_profile: String
var charge_fraction: float
var marker: String
var action: String
var age: float
var power: float
var effects: Array[Snapshot] = []
var payload: StringName
var origin: Vector3
var direction: Vector3

func _init(hero, take, event: Resource, charge: float, modify_effect := Callable()) -> void:
	instance_id = take.instance_id
	caster = hero
	spell_id = take.kind
	motion_profile = take.definition.presentation.motion_profile
	charge_fraction = charge
	side = take.side
	marker = event.marker
	action = event.action
	age = take.age
	payload = event.payload_for(side)
	power = charge if event.use_charge else event.power
	origin = hero.eye.global_position
	direction = -hero.eye.global_basis.z
	if action in ["projectile", "stream"]:
		for definition in take.definition.on_hit:
			var resolved: Snapshot = definition.resolve()
			if modify_effect.is_valid():
				modify_effect.call(self, resolved)
			effects.append(resolved)
