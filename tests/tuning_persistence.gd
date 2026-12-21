extends SceneTree
## Use --test-no-mouse-capture. Add --save-pass=ID and --load-pass=ID on
## separate invocations to test a real process exit. ID is a fresh number.
class RecordingSession extends "res://game/environments/catacombs/play.gd":
	var copied := ""
	func _copy_text(text: String) -> bool:
		copied = text
		return true

var failures := 0
var path := ""
var game

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Mouse captured")

func _open(motion := true) -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	if motion:
		# Exercise the real button without changing the owner's clipboard.
		game.set_script(RecordingSession)
	root.add_child(game)
	current_scene = game
	await _wait(8)

func _close() -> void:
	paused = false
	game.queue_free()
	await _wait(4)

func _snap(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var filename := "res://proof/tuning-%s-%d.png" % [name, root.size.x]
	_check(root.get_texture().get_image().save_png(filename) == OK, "Render failed")

func _click(control: Control) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = down
		root.push_input(event, true)

func _save() -> void:
	await _open()
	_check(not FileAccess.file_exists(path), "Defaults created a file")
	game.request("settings")
	var fields: Dictionary = game.controls.fields
	_click(game.controls.get_node("Tabs/CameraMotion"))
	var page = game.controls.get_node("CameraMotion")
	_check(page.visible, "Motion tab failed")
	page.fields.amount.value = .75
	page.fields.yaw.value = -.62
	page.select_profile("push")
	page.select_group("Hit")
	page.fields.impact.value = .48
	page.select_profile("charged")
	page.select_group("Lens")
	page.fields.pull.value = 6.4
	page.select_group("Shake")
	page.fields.shake.value = 1.22
	_click(game.controls.get_node("Tabs/Camera"))
	game.controls._select_start("alternating")
	game.controls.get_node("Casting/Left").value = 1.65
	game.controls.get_node("Casting/Right").value = .85
	_click(game.controls.get_node("Casting/Overlay"))
	fields.fov_pull.value = 8.5
	fields.shake.value = .42
	fields.shake_rate.value = 14.
	fields.finger_speed.value = 1.8
	fields.finger_noise.value = .77
	game.controls._cycle_motion()
	game.controls._cycle_motion()
	var retro = game.hud.get_node("Play/Settings")
	retro._preset(4., 13., .37)
	for key in ["nearest", "textures", "retro"]:
		game.request(key)
	_check(game.controls.get_node("Footer/Status").text == "Saving…", "Missing pending status")
	await _wait(28)
	_check(FileAccess.file_exists(path) and game.controls.get_node("Footer/Status").text == "Saved", "Autosave")
	_click(game.controls.get_node("Tabs/Preview"))
	await _wait(68)
	await _snap("camera")
	fields.finger_noise.value = .83
	_click(game.controls.get_node("Footer/Copy"))
	_check(game.controls.get_node("Footer/Copy").text == "Copied", "Copy feedback")
	_check(game.copied != "" and game.copied == FileAccess.get_file_as_string(path), "Copy missed pending values")
	_check(game.previewing and game.atelier.playback.held("both"), "Copy interrupted preview")
	_click(game.controls.get_node("Tabs/Retro"))
	await _wait(4)
	await _snap("copied")
	_click(game.controls.get_node("Tabs/Preview"))
	# Retire the summoning audio before the last slider move and immediate exit.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	# Quit with one change still waiting for the debounce timer.
	fields.shake_rate.value = 17.
	_check(game._unsaved, "Missing pending change on exit")

func _load() -> void:
	await _open()
	var r = game.hud.get_node("Play/Settings")
	var profiles: Dictionary = game.controls.camera_motion
	var expected := {"amount": .75, "quick.yaw": -.62, "push.impact": .48, "charged.pull": 6.4, "charged.shake": 1.22}
	for key in expected:
		_check(is_equal_approx(profiles[key], expected[key]), "Lost camera setting across restart " + key)
	_check(not game.panel and not game.previewing and not game.atelier.playback.held("both"), "Restored transient UI")
	_check(game.controls.channel.motion == "subtle", "Motion mode")
	_check(game.controls.channel.fov_pull == 8.5 and is_equal_approx(game.controls.channel.shake,.42) and game.controls.channel.shake_rate == 17., "Lens or immediate exit")
	_check(is_equal_approx(game.controls.channel.finger_speed,1.8) and is_equal_approx(game.controls.channel.finger_noise,.83), "Grip")
	_check(not game.display.low and not game.display.nearest and not game.display.retro, "Video switches")
	_check(r.get_node("Pixels").value == 4. and r.get_node("Levels").value == 13. and is_equal_approx(r.get_node("Dither").value, .37), "Retro UI")
	_check(game.display.post.get_shader_parameter("levels") == 13 and not game.display.post.get_shader_parameter("retro"), "Inactive filter parameters")
	_check(game.controls.fields.shake_rate.value == 17. and not game._unsaved, "Startup altered settings")
	var timing: Dictionary = game.controls.casting
	_check(timing.mode == "alternating" and is_equal_approx(timing.left_speed, 1.65)
			and is_equal_approx(timing.right_speed, .85) and timing.overlay
			and game.cast_meter.visible, "Lost dual casting profile")
	game.request("settings")
	_click(game.controls.get_node("Tabs/Retro"))
	_click(game.controls.get_node("Footer/Copy"))
	_check(game.copied == FileAccess.get_file_as_string(path), "Restored share differs from file")
	print("Reloaded ", game.copied)
	# A second running instance updates Retro. Tuning fingers here must
	# preserve that edit on disk, while Copy describes this window's sliders.
	var other := preload("res://framework/core/tuning_store.gd").new()
	other.load_settings(self)
	var video := other.section("video")
	video["levels"] = 21
	other.set_section("video", video)
	_check(other.save() == OK, "Second instance could not save")
	for speed in [1.35, 1.65]:
		game.controls.fields.finger_speed.value = speed
		_click(game.controls.get_node("Footer/Copy"))
		var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var copied: Dictionary = JSON.parse_string(game.copied)
		_check(disk.video.levels == 21 and disk.channel.finger_speed == speed, "Stale window replaced external settings")
		_check(copied.video.levels == 13 and copied.channel.finger_speed == speed, "Copy lost local values")
	await _close()
	# Changing video settings must preserve camera tuning.
	await _open(false)
	_check(not game.display.retro and not game.display.nearest and not game.display.low, "Main game video settings")
	game.request("settings")
	game.hud.get_node("Play/Settings")._preset(3.,10.,.55)
	await _wait(25)
	_check(paused and not game._unsaved, "Paused settings prevented saving")
	await _close()
	await _open()
	_check(game.controls.channel.shake_rate == 17. and game.controls.channel.motion == "subtle", "Main game replaced channel")
	_check(game.display.retro and game.hud.get_node("Play/Settings/Classic").button_pressed, "Shared preset")
	game.request("settings")
	_click(game.controls.get_node("Channel/Reset"))
	await _close()
	await _open()
	_check(game.controls.channel.shake_rate == 11. and game.display.retro and game.controls.channel.motion == "expressive", "Reset persistence")
	await _close()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":1,"video":{"retro":"yes","pixels":6,"levels":128},"channel":{"shake":0,"finger_speed":-1,"motion":false}}')
	file.close()
	await _open()
	_check(game.display.retro and game.display.post.get_shader_parameter("pixels") == 6 and game.display.post.get_shader_parameter("levels") == 20, "Video fallback")
	_check(game.controls.channel.motion == "expressive" and game.controls.channel.shake == 0. and game.controls.channel.finger_speed == 1.65, "Channel fallback")
	await _close()
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"video":')
	file.close()
	await _open()
	_check(game.display.retro and game.controls.channel.fov_pull == 5., "Damaged file")
	_check(game.tuning.save() == ERR_PARSE_ERROR and FileAccess.get_file_as_string(path) == '{"video":', "Replaced malformed profile")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":2}')
	file.close()
	_check(game.tuning.save() == ERR_INVALID_DATA and FileAccess.get_file_as_string(path) == '{"version":2}', "Replaced newer profile")
	await _close()
	_check(DirAccess.remove_absolute(path) == OK, "Temporary profile cleanup")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--test-no-mouse-capture"):
		quit(2)
		return
	var id := "%d%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var save := true
	var load_pass := true
	for arg in args:
		if arg.begins_with("--save-pass=") or arg.begins_with("--load-pass="):
			save = arg.begins_with("--save-pass=")
			load_pass = not save
			id = arg.get_slice("=", 1)
	if not id.is_valid_int():
		quit(2)
		return
	path = "user://tuning-test-" + id + ".json"
	if FileAccess.file_exists(path) == save:
		quit(2)
		return
	set_meta(&"witchfire_tuning_test_file", path)
	if save:
		await _save()
		if not load_pass:
			print("Exiting with pending changes. Errors ", failures)
			quit(1 if failures else 0)
			return
		await _close()
	await _load()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Tuning persistence. Errors ", failures)
	quit(1 if failures else 0)
