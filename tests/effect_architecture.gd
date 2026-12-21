extends SceneTree
## Exercise the same Rimebind resource on two wrists and across several contacts.
const Damage := preload("res://framework/combat/effects/damage_effect.gd")
const Apply := preload("res://framework/combat/effects/apply_status_effect.gd")
const Hit := preload("res://framework/combat/hits/hit_context.gd")
const Freeze := preload("res://data/combat/effects/EFF_ApplyFrozen.tres")
const Frozen := preload("res://data/combat/statuses/STS_Frozen.tres")
const Rime := preload("res://data/abilities/AB_Rimebind.tres")
var errors := 0
var casts := []
var modifications := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

func _authoring() -> void:
	_check(Rime.effect_problem().is_empty() and Rime.on_hit[0] is Damage
		and Rime.on_hit[1] == Freeze and Freeze is Apply and Freeze.status == Frozen, "Authored resource types")
	var entry = Freeze.duplicate()
	entry.duration_override = 1.25
	var saved = entry.resolve()
	entry.duration_override = 0.
	_check(saved.duration == 1.25 and entry.duration == 2.4, "Override must be local and captured at launch")
	for bad in [-1., NAN, INF]:
		entry.duration_override = bad
		_check(not entry.problem().is_empty(), "Invalid duration accepted")
	entry.duration_override = 0.
	entry.status = null
	_check(not entry.problem().is_empty(), "Missing status accepted")
	entry.status = Frozen.duplicate()
	var copy = Rime.duplicate(true)
	copy.on_hit.append(entry)
	_check(not copy.effect_problem().is_empty(), "Duplicate status id accepted")
	entry.status.id = &"another"
	_check(copy.effect_problem().is_empty(), "Distinct ids should be independent")

func _modify(cast, effect) -> void:
	modifications += 1
	if cast.side == "left" and cast.spell_id == "rime":
		if effect is Apply.Resolved:
			effect.duration *= 2.
		if effect is Damage.Resolved:
			effect.fixed_damage = 3

func _capture(cast) -> void:
	if cast.action == "projectile":
		casts.append(cast)

func _run() -> void:
	_authoring()
	var game = preload("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _ticks(14)
	for side in ["left", "right"]:
		game.atelier.equip(side, game.atelier.KINDS.find("rime"))
	var driver = game.atelier.casts
	driver.executed.connect(_capture)
	driver.modify_effect = _modify
	for button in [2, 1, 2]:
		game.player.trigger(button, true)
		game.player.trigger(button, false)
		await _ticks(85)
		if casts.size() == 2:
			driver.modify_effect = Callable()
	var rows = game.spells.combat.snapshot()
	_check(modifications == 4 and casts.size() == 3 and rows.size() == 3, "Expected two modified emissions and one default")
	if casts.size() == 3 and rows.size() == 3:
		for i in 3:
			var side := "right" if i == 1 else "left"
			_check(rows[i].side == side and rows[i].frozen and rows[i].dealt == (3 if i == 0 else 1),
				"Unexpected hit from " + side)
			_check(casts[i].effects[1].duration == (4.8 if i == 0 else 2.4), "Duration leaked across casts")
		var sample := {"collider": game.get_node("Stage/Practice"), "position": Vector3.ZERO}
		var first := Hit.new(casts[0], sample, 1, "projectile", Vector3.FORWARD)
		first.effects[1].duration = .25
		first.effects[0].fixed_damage = 9
		var second := Hit.new(casts[0], sample, 1, "projectile", Vector3.FORWARD)
		_check(second.damage == 3 and second.effects[1].duration == 4.8, "Contact changed another target")
		var shared = Rime.on_hit[0]
		var original = shared.fixed_damage
		shared.fixed_damage = 10
		var raw := Hit.new(null, sample, 2, "projectile", Vector3.FORWARD)
		shared.fixed_damage = original
		_check(raw.damage == 2, "A raw delivery inherited an unrelated ability override")
	_check(Freeze.duration == 2.4 and Frozen.default_duration == 2.4 and Rime.on_hit[0].fixed_damage == 0,
		"Modifier changed a shared definition")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Effect architecture errors ", errors)
	quit(1 if errors else 0)
