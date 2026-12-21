extends RefCounted
## The immediate outcome. A frozen victim may shatter without receiving fresh ice.
const HitContext := preload("res://framework/combat/hits/hit_context.gd")

var context: HitContext
var target_id: int
var target_name: String
var sequence: int
var target_kind := "surface"
var attempted: int
var dealt := 0
var before_hp := -1
var after_hp := -1
var was_frozen := false
var frozen := false
var interrupted := false
var killed := false

func _init(hit: HitContext) -> void:
	context = hit
	target_id = hit.target.get_instance_id()
	target_name = hit.target.name
	attempted = hit.damage

## Keep the history independent of scene objects, even after queue_free.
func summary() -> Dictionary:
	return {
		"sequence": sequence, "physics_frame": context.physics_frame,
		"cast_id": context.cast_id, "source_id": context.source_id,
		"spell_id": context.spell_id, "payload": String(context.payload),
		"side": context.side, "delivery": context.delivery, "marker": context.marker,
		"session": context.session, "charge": context.charge, "power": context.power,
		"target_id": target_id, "target_name": target_name, "target_kind": target_kind,
		"attempted": attempted, "dealt": dealt, "before_hp": before_hp, "after_hp": after_hp,
		"was_frozen": was_frozen, "frozen": frozen, "interrupted": interrupted, "killed": killed,
	}
