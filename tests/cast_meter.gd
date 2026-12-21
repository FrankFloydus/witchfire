extends SceneTree
## Guarded live-dungeon check. Only this in-memory Warden has extra health.
var errors := 0
var game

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

func _run() -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _ticks(10)
	game.request(&"settings")
	var controls = game.controls
	controls._select_start("alternating")
	controls.get_node("Casting/Left").value = 1.5
	controls._toggle_overlay(true)
	game.request(&"settings")
	_check(game.cast_meter.visible and not paused, "Meter hidden on resume")
	var hero = game.player
	hero.awakened.disconnect(game._start)
	var enemy = game.dungeon.get_node("Entrance/Warden")
	enemy.hp = 100
	var d: Vector3 = enemy.get_node("Chest").global_position - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))
	for side in ["left", "right"]:
		game.atelier.equip(side, game.atelier.KINDS.find("cast"))
	await _ticks(5)
	hero.trigger(2, true)
	hero.trigger(1, true)
	await _ticks(156)
	var stats: Dictionary = game.telemetry.snapshot()
	_check(stats.left.casts == 13 and stats.right.casts == 9, "Unexpected per-wrist cadence " + str(stats.total))
	_check(stats.left.hits > stats.right.hits and stats.right.hits > 0, "Missing wrist attribution")
	_check(stats.total.damage == 100 - enemy.hp and stats.total.damage > 0, "Incorrect HP loss")
	_check(stats.both.casts == 0 and stats.total.casts == 22, "Mouse chord started a paired shot")
	_check(is_equal_approx(stats.total.dps, stats.total.damage / stats.elapsed), "Wrong denominator")
	print("Dual fire at 150% and 100% ", stats.left, stats.right)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := "res://proof/dual-live.png"
		_check(root.get_texture().get_image().save_png(path) == OK, "Could not save proof")
	hero.trigger(1, false)
	hero.trigger(2, false)
	await _ticks(48)
	var before: int = enemy.hp
	hero.trigger(1, true)
	hero.trigger(1, false)
	await _ticks(8)
	_check(not game.spells._flights.is_empty(), "Expected an airborne shot before reset")
	game.request(&"settings")
	var saved: Dictionary = game.telemetry.snapshot()
	await _ticks(15)
	_check(saved == game.telemetry.snapshot() and not game.cast_meter.visible, "Menu advanced telemetry")
	controls._select_start("independent")
	game.request(&"settings")
	await _ticks(35)
	_check(enemy.hp < before, "Reset interfered with flight")
	_check(game.telemetry.snapshot().total.damage == 0, "Old measurements after mode change")
	enemy.hp = 1
	var key := InputEventKey.new()
	key.keycode = KEY_C
	key.pressed = true
	game.atelier.shortcut(key)
	await _ticks(60)
	key.pressed = false
	game.atelier.shortcut(key)
	await _ticks(65)
	stats = game.telemetry.snapshot()
	_check(stats.total.casts == 1 and stats.both.casts == 1, "C counted more than once")
	_check(stats.total.damage == 1 and stats.both.hits == 1, "Overkill or missing combined hit")
	game.telemetry.advance(10.01)
	_check(game.telemetry.snapshot().total.hits == 0, "Expired samples still counted")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Live meter. Errors ", errors)
	quit(1 if errors else 0)
