extends "res://tests/channel_tuning.gd"
## Play both grips at 60 Hz. Keep the saved spell camera separate from
## Charged, but share the finger settings. The input guard isolates the file.
const TRIAL := preload("res://lab/fingers/undertow/play.tscn")
const CHARGED := preload("res://lab/fingers/motion/play.tscn")

func _open(scene: PackedScene) -> void:
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	panel = game.controls
	lens = game.camera
	hero.awakened.disconnect(game._start)
	await _wait(8)

func _close() -> void:
	game.queue_free()
	await _wait(3)

func _settings(fov: float, shake: float, hz: float) -> void:
	_check(is_equal_approx(lens.fov_pull, fov) and is_equal_approx(lens.shake, shake) and lens.shake_rate == hz, "Wrong lens profile")
	_check(panel.fields.fov_pull.value == fov and is_equal_approx(panel.fields.shake.value, shake) and panel.fields.shake_rate.value == hz, "Stale lens sliders")

func _lift() -> void:
	var target = game.dungeon.get_node("Entrance/Warden")
	var offset: Vector3 = target.get_node("Chest").global_position - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-offset.x, -offset.z), hero._pitch - atan2(offset.y, Vector2(offset.x, offset.z).length())))
	var center := root.get_visible_rect().get_center()
	var base: float = hero.eye.fov
	var button := MOUSE_BUTTON_LEFT
	_mouse(center, button, true)
	await _wait(18)
	_check(lens.current and lens.fov < base and lens.fov > base - 3., "No progressive pull during lift")
	await _wait(28)
	_check(game.grasp.holding and game.grasp.captive.target == target, "Missed lift")

func _tune() -> void:
	await _lift()
	var target = game.dungeon.get_node("Entrance/Warden")
	var center := root.get_visible_rect().get_center()
	var base: float = hero.eye.fov
	var button := MOUSE_BUTTON_LEFT
	var start: float = game.grasp.elapsed
	_key(KEY_R)
	_mouse(center, button, false)
	await _wait(5)
	_check(game.panel and not paused and game.grasp.holding and game.grasp.elapsed > start, "R interrupted hold")
	_check(game.grasp.captive.target == target and lens.current and is_equal_approx(lens.fov, base - 3.), "Lost grip or lens in tuning")
	await _snap("grasp")
	# Drag beyond the bar to ensure the actual pointer release is harmless.
	var fields: Dictionary = panel.fields
	var from: Vector2 = fields.fov_pull.get_global_rect().get_center()
	_mouse(from, button, true)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = center
	drag.global_position = center
	drag.relative = center - from
	root.push_input(drag, true)
	_mouse(center, button, false)
	await _wait(3)
	_check(lens.current and is_equal_approx(lens.fov, base) and not lens.jitter.is_zero_approx(), "Shake alone")
	fields.shake.value = 0.
	await _wait(3)
	_check(hero.eye.current and lens.jitter.is_zero_approx(), "Zero lens effects left a second camera")
	fields.fov_pull.value = 7.5
	fields.shake_rate.value = 19.
	await _wait(3)
	_check(lens.current and is_equal_approx(lens.fov, base - 7.5) and lens.jitter.is_zero_approx(), "Zoom alone")
	fields.shake.value = .28
	fields.finger_noise.value = .75
	_click(panel.get_node("Tabs/Retro"))
	await _wait(30)
	_check(game.grasp.holding and game.grasp.captive.target == target and not game.kills, "Tab or slider released victim")
	_check(not lens.jitter.is_zero_approx() and not game._unsaved, "Shake or autosave stopped")
	_check(game.tuning.section("grasp_camera").get("shake_rate") == 19., "Missing saved rate")
	_click(panel.get_node("Tabs/Camera"))
	_click(panel.get_node("Tabs/Close"))
	await _wait(20)
	_check(not game.grasp.active and not game.kills and hero.eye.current, "Unexpected execution on close")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	var path := "user://tuning-test-%d%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(path):
		quit(2)
		return
	set_meta(&"witchfire_tuning_test_file", path)
	await _open(CHARGED)
	panel.fields.fov_pull.value = 9.
	panel.fields.shake.value = .51
	panel.fields.shake_rate.value = 16.
	await _close()
	await _open(TRIAL)
	_settings(3., .14, 11.)
	await _tune()
	await _close()
	_check(FileAccess.file_exists(path), "No tuning file")
	await _open(CHARGED)
	_settings(9., .51, 16.)
	_check(is_equal_approx(game.trial.left.finger_noise, .75), "Lost shared fingers")
	await _close()
	await _open(TRIAL)
	_settings(7.5, .28, 19.)
	_key(KEY_R)
	_click(panel.get_node("Channel/Reset"))
	_settings(3., .14, 11.)
	_click(panel.get_node("Tabs/Preview"))
	await _wait(40)
	_check(game.grasp.rehearsing and lens.current and not lens.jitter.is_zero_approx(), "No camera in rehearsal")
	_key(KEY_R)
	await _wait(18)
	_check(hero.eye.current and not game.kills, "Rehearsal left the camera active")
	await _close()
	await _open(TRIAL)
	await _lift()
	_key(KEY_R)
	await _wait(2)
	_check(game.grasp.holding and game.panel, "Missing grip before defeat")
	hero.take_hit(hero.hp, Vector3.ZERO)
	await _wait(2)
	_check(game.ended and not game.grasp.active and not game.previewing and hero.eye.current, "Defeat kept the grip or camera")
	paused = false
	_mouse(root.get_visible_rect().get_center(), MOUSE_BUTTON_LEFT, false)
	await _close()
	_check(DirAccess.remove_absolute(path) == OK, "Could not remove temporary tuning profile")
	# Let the dummy mixer release the sounds played on defeat.
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	print("Grasp camera. Errors ", failures)
	quit(1 if failures else 0)
