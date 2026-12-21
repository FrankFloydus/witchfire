extends RefCounted
## Resolve immediately, in the caller's contact order. Delivery owns collision and timing.
const StatusEffect := preload("res://framework/combat/effects/apply_status_effect.gd")
const HitContext := preload("res://framework/combat/hits/hit_context.gd")
const HitResult := preload("res://framework/combat/hits/hit_result.gd")
const HISTORY_LIMIT := 128
signal resolved(result: HitResult)

## Training Ground lets practice targets display status effects.
var preview_statuses := false
var _sequence := 0
var _history: Array[Dictionary] = []
var _trace := "--trace-hits" in OS.get_cmdline_user_args()

func snapshot() -> Array[Dictionary]:
	return _history.duplicate(true)

func resolve(hit: HitContext) -> HitResult:
	var result := HitResult.new(hit)
	var target := hit.target
	var dummy := target.is_in_group(&"training_dummy")
	var enemy := target.is_in_group(&"enemies")
	if target.has_method(&"take_hit"):
		result.target_kind = "dummy" if dummy else ("enemy" if enemy else "other")
		var winding_up: bool = enemy and target.get("winding_up") == true
		result.was_frozen = target.get("frozen") == true
		if enemy:
			result.before_hp = target.hp
		_apply(hit, not dummy or preview_statuses)
		if dummy:
			result.dealt = hit.damage
		if enemy:
			result.after_hp = target.hp
			result.dealt = maxi(0, result.before_hp - result.after_hp)
			result.killed = result.before_hp > 0 and result.after_hp == 0
			result.interrupted = winding_up and result.after_hp > 0 and target.get("winding_up") == false
		result.frozen = result.after_hp != 0 and target.get("frozen") == true

	_sequence += 1
	result.sequence = _sequence
	var row := result.summary()
	_history.append(row)
	if _history.size() > HISTORY_LIMIT:
		_history.pop_front()
	if _trace:
		print("HIT ", JSON.stringify(row))
	resolved.emit(result)
	return result

func _apply(hit: HitContext, allow_status: bool) -> void:
	var target := hit.target
	var right := hit.side == "right"
	var combined: StatusEffect.Resolved
	if hit.damage > 0:
		# A receiver can consume the damage with one status to avoid a second
		# hurt reaction. Other statuses still apply to survivors.
		if allow_status:
			for effect in hit.effects:
				if effect is StatusEffect.Resolved and effect.status.apply_with_damage(
						target, hit.position, right, effect.duration, hit.damage):
					combined = effect
					break
		if not combined:
			target.take_hit(hit.damage, hit.position)
	if not allow_status:
		return
	for effect in hit.effects:
		if target.is_queued_for_deletion():
			return
		if effect is StatusEffect.Resolved and effect != combined and effect.status.supports(target):
			effect.status.apply(target, hit.position, right, effect.duration)
