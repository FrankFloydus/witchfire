extends RefCounted
## One physical contact. The cast can end or switch hands before this happens.
const Snapshot := preload("res://framework/combat/effects/resolved_effect.gd")
const Damage := preload("res://framework/combat/effects/damage_effect.gd")
const DamageCalculator := preload("res://framework/combat/damage/damage_calculator.gd")
const CastContext := preload("res://framework/abilities/casting/cast_context.gd")

var source_id := 0
var cast_id := 0
var spell_id := ""
var side := ""
var payload: StringName
var marker := ""
var charge := 0.
var power := 0.
var session := -1
var delivery: String
var damage: int
var effects: Array[Snapshot] = []
var target: Node
var position: Vector3
var normal: Vector3
var direction: Vector3
var physics_frame := Engine.get_physics_frames()

func _init(cast: CastContext, hit: Dictionary, amount: int, mode: String, path: Vector3) -> void:
	target = hit.collider
	position = hit.position
	normal = hit.get("normal", Vector3.ZERO)
	direction = path
	delivery = mode
	if cast:
		source_id = cast.caster.get_instance_id() if is_instance_valid(cast.caster) else 0
		cast_id = cast.instance_id
		for effect in cast.effects:
			effects.append(effect.for_contact())
		spell_id = cast.spell_id
		side = cast.side
		payload = cast.payload
		marker = cast.marker
		charge = cast.charge_fraction
		power = cast.power
	else:
		# Raw payloads and legacy emitters still deliver their original damage.
		effects.append(Damage.Resolved.new(0))
	damage = DamageCalculator.contact(effects, amount)
