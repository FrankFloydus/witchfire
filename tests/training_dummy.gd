extends SceneTree
## Exercise the live entrance and actual damage paths, without writing tuning.
var errors := 0

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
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
	_check(root.get_texture().get_image().save_png("res://proof/dummy-" + label + ".png") == OK, "Save " + label)

func _run() -> void:
	var game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	await _ticks(10)
	var hero = game.player
	var dummy = game.practice
	var warden = game.dungeon.get_node("Entrance/Warden")
	game.request(&"settings")
	game.controls._select_start("independent")
	for slider in ["Left", "Right"]:
		game.controls.get_node("Casting/" + slider).value = 1.
	game.controls.get_node("Casting/Overlay").button_pressed = true
	await _ticks(24)
	await _capture("settings")
	game.request(&"settings")
	await _ticks(10)
	await _capture("entrance")
	var d: Vector3 = dummy.get_node("Chest").global_position - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))
	await _ticks(12)
	await _capture("target")
	if DisplayServer.get_name() != "headless":
		game.request(&"retro")
		await _ticks(4)
		await _capture("native")
		game.request(&"retro")
	_check(hero.targeting and not warden.active, "Entrance aim")
	hero.trigger(2, true)
	hero.trigger(1, true)
	await _ticks(678)
	var stats: Dictionary = game.telemetry.snapshot()
	print("Practice total ", dummy.total_damage, " last ten seconds ", stats.total)
	_check(stats.elapsed == 10. and dummy.total_damage > stats.total.damage, "Window did not roll")
	_check(stats.left.hits > 30 and stats.right.hits > 30 and stats.both.casts == 0, "Training cadence")
	_check(game._practicing and not warden.active and hero.hp == hero.max_hp, "Combat interrupted practice")
	await _capture("live")
	var key := InputEventKey.new()
	key.keycode = KEY_BACKSPACE
	key.pressed = true
	root.push_input(key, true)
	_check(game.telemetry.snapshot().total.damage == 0 and game.cast_meter._stats.elapsed == 0., "Live reset")
	key.pressed = false
	root.push_input(key, true)
	await _ticks(72)
	stats = game.telemetry.snapshot()
	_check(stats.left.hits > 0 and stats.right.hits > 0 and stats.elapsed < 1.3, "Reset interrupted held casts")
	hero.trigger(1, false)
	hero.trigger(2, false)
	await _ticks(48)
	if "--compare-rhythms" in OS.get_cmdline_user_args():
		# Use the same nonzero offset in each mode. Measure after startup
		# for a whole number of Quick Cast cycles, including flight time.
		for mode in ["independent", "alternating", "synchronized"]:
			game.controls._select_start(mode)
			hero.trigger(2, true)
			await _ticks(2)
			hero.trigger(1, true)
			await _ticks(58)
			var start_damage: int = dummy.total_damage
			await _ticks(1800)
			var dealt: int = dummy.total_damage - start_damage
			print("Practice 30s ", mode, " damage ", dealt, " DPS ", dealt / 30.)
			_check(dealt == 200, "Unexpected sustained rate in " + mode)
			hero.trigger(1, false)
			hero.trigger(2, false)
			await _ticks(48)
	for kind in ["sustained", "grasp", "undertow", "rime"]:
		game.telemetry.advance(10.1)
		var before: int = dummy.total_damage
		game.atelier.equip("left", game.atelier.KINDS.find(kind))
		hero.trigger(2, true)
		await _ticks(92)
		hero.trigger(2, false)
		await _ticks(72)
		stats = game.telemetry.snapshot()
		print(kind, " ", stats.left)
		_check(stats.left.damage == dummy.total_damage - before and stats.left.damage > 0, "Wrong practice amount " + kind)
		if kind == "sustained":
			_check(stats.left.hits in [3, 4, 5], "Beam spread stacked on target")
	_check(game.kills == 0 and not warden.active and not dummy.is_in_group(&"enemies"), "Practice reward or wake")
	game.atelier.equip("left", game.atelier.KINDS.find("undertow"))
	hero.trigger(2, true)
	await _ticks(64)
	var held_damage: int = dummy.total_damage
	hero._turn(Vector2(hero.rotation.y + deg_to_rad(8.), hero._pitch))
	await _ticks(5)
	_check(warden.active and not game._practicing, "Dungeon did not wake on return")
	hero.trigger(2, false)
	await _ticks(60)
	_check(held_damage == dummy.total_damage, "Stray grip on the abandoned dummy")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Practice errors ", errors)
	quit(1 if errors else 0)
