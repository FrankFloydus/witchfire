extends SceneTree
## F6 proof. The only gameplay difference between 5 and 7 is a second on-hit resource.
const Calculator := preload("res://framework/combat/damage/damage_calculator.gd")
const Freeze := preload("res://data/combat/effects/EFF_ApplyFrozen.tres")
const Damage := preload("res://data/combat/effects/EFF_Damage.tres")
var game
var errors := 0
var launches := []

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

func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var mode := "retro" if game.display.retro else "native"
	var file := "res://proof/level-frost-%s-%s.png" % [mode, label]
	_check(root.get_texture().get_image().save_png(file) == OK, "Save " + file)

func _tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	for down in [true, false]:
		event.pressed = down
		_check(game.atelier.shortcut(event), "Unhandled " + event.as_text())

func _frozen() -> Array:
	return get_nodes_in_group(&"training_dummy").filter(func(body): return body.frozen)

func _aim(at: Vector3) -> void:
	var hero = game.player
	var d: Vector3 = at - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))

func _rules() -> void:
	var book = game.spells
	for sample in [[0., 1], [.539, 1], [.54, 2], [.994, 2], [.995, 4], [1., 4]]:
		_check(Calculator.projectile(book._book.combined, sample[0], book.half_power,
			book.full_power, book.half_damage) == sample[1], "Combined threshold")
	for sample in [[0., 2], [.09, 2], [.5, 4], [1., 5]]:
		_check(Calculator.projectile(book._book.pressure_wave, sample[0], book.half_power,
			book.full_power, book.half_damage) == sample[1], "Wave interpolation")
	var source = game.atelier.paired_slots[4]
	var variant = game.atelier.paired_slots[6]
	_check(source.gesture.phases == variant.gesture.phases and source.on_hit == [Damage]
		and variant.on_hit == [Damage, Freeze] and preload("res://data/abilities/AB_Rimebind.tres").on_hit[1] == Freeze,
		"Expected shared phase tracks and Rimebind freeze")
	var bad = variant.duplicate(true)
	bad.on_hit.append(Freeze)
	_check(not bad.effect_problem().is_empty() and variant.on_hit.size() == 2, "Duplicate status validation")

func _compare() -> void:
	var control := {}
	for key in [KEY_5, KEY_7]:
		var ice: bool = key == KEY_7
		game._reset_meter()
		launches.clear()
		var start: int = game.spells.combat.snapshot().size()
		_tap(key)
		await _ticks(27)
		_check(_frozen().is_empty(), "Freeze before physical contact")
		if ice:
			await _capture("release")
		await _ticks(49)
		var contacts: Array = game.spells.combat.snapshot().slice(start)
		var targets := {}
		for row in contacts:
			if row.target_kind == "dummy":
				targets[row.target_id] = row.dealt
				_check(row.frozen == ice and not row.was_frozen and row.dealt == 2, "Wrong status or damage")
		var stats: Dictionary = game.telemetry.snapshot().both
		_check(launches.size() == 1 and launches[0].marker == "Impact" and launches[0].payload == &"pressure_wave"
			and stats.damage == 6 and stats.hits == 3 and stats.casts == 1, "Changed launch or damage")
		if ice:
			_check(targets == control and _frozen().size() == 3, "Target set changed")
			await _capture("frozen")
		else:
			control = targets
			_check(_frozen().is_empty(), "Ordinary Level Push froze a target")
			await _capture("control")
		print("Level ", OS.get_keycode_string(key), " hits ", stats.hits, " damage ", stats.damage, " frozen ", _frozen().size())
	await _ticks(126)
	_check(_frozen().is_empty(), "Missing thaw")
	await _capture("thawed")

func _custom() -> void:
	# Override the test catalog only. Keep the same projectile, gesture and effect code.
	var catalog = game.atelier.playback.catalog.entries
	var original = catalog.level_frost
	var variant = original.duplicate(true)
	catalog.level_frost = variant
	var fixed = Damage.duplicate()
	fixed.fixed_damage = 9
	var brief = Freeze.duplicate()
	brief.duration = 1.
	variant.on_hit.assign([brief, fixed])
	game._reset_meter()
	_tap(KEY_7)
	await _ticks(33)
	_check(game.spells._flights.size() == 1, "Expected cast in flight")
	fixed.fixed_damage = 15
	brief.duration = 4.
	await _ticks(48)
	_check(game.telemetry.snapshot().both.damage == 27 and _frozen().size() == 3, "Lost launch snapshot")
	await _ticks(44)
	_check(_frozen().is_empty(), "In-flight duration was overwritten")
	# A temporary Warden in front of Quintet exercises the real survivor path.
	var enemy = preload("res://game/characters/enemies/warden/SCN_Warden.tscn").instantiate()
	enemy.position = Vector3(-4.5, 0, 4.5)
	game.get_node("Stage").add_child(enemy)
	enemy._windup = true
	var hp: int = enemy.hp
	variant.on_hit.assign([Freeze])
	game._reset_meter()
	_tap(KEY_7)
	await _ticks(83)
	_check(game.telemetry.snapshot().both.damage == 0 and _frozen().size() == 3, "Status-only spell dealt damage")
	_check(enemy.frozen and not enemy.winding_up and enemy.hp == hp, "Status-only wave failed to interrupt without damage")
	catalog.level_frost = original
	await _ticks(126)
	_check(_frozen().is_empty() and not enemy.frozen, "Status-only spell never thawed")
	# The ice projectile itself must not force Frozen on a damage-only definition.
	var rime = catalog.rime
	var dart = rime.duplicate(true)
	dart.on_hit.assign([Damage])
	catalog.rime = dart
	game.atelier.equip("right", game.atelier.KINDS.find("rime"))
	_aim(enemy.get_node("Chest").global_position)
	await _ticks(8)
	game.player.trigger(1, true)
	game.player.trigger(1, false)
	await _ticks(60)
	_check(enemy.hp == hp - 1 and not enemy.frozen, "Rime payload forced a missing effect")
	catalog.rime = rime
	enemy.queue_free()
	game._cycle_gestures()
	game._reset_meter()
	_tap(KEY_7)
	await _ticks(86)
	_check(game.spells._flights.is_empty() and _frozen().is_empty() and game.telemetry.snapshot().total.damage == 0,
		"Hands-only mode leaked gameplay")

func _run() -> void:
	var settings: Dictionary = (load("res://data/tuning/TUN_Game.json") as JSON).data.duplicate(true)
	settings.video.retro = true
	set_meta(&"witchfire_tuning_cache", settings)
	game = preload("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _ticks(12)
	game.atelier.casts.executed.connect(func(ctx): launches.append(ctx))
	_rules()
	_aim(Vector3(-9, 1.35, 9))
	await _ticks(10)
	await _compare()
	if DisplayServer.get_name() == "headless":
		await _custom()
	else:
		game.request(&"retro")
		await _ticks(12)
		await _compare()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Level Frost errors ", errors)
	quit(1 if errors else 0)
