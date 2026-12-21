extends SceneTree
## Real settings and renderer. A pair of save/load passes uses a disposable file.
const ATELIER := preload("res://game/atelier.tscn")
const CLASSIC := preload("res://game/main.tscn")
const OUT := "res://proof/hand_axes/game/"
const HEIGHT := 76.0
const ANGLE := 7.0
const SPACING := 40.0

var game
var panel: Control
var height: Range
var angle: Range
var spacing: Range
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
		_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")

func _open(scene: PackedScene) -> void:
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	panel = game.get_node("HUD/Play/HandSettings")
	height = panel.get_node("Height")
	angle = panel.get_node("Angle")
	spacing = panel.get_node("Spacing")
	await _wait(10)
	_check(not paused and not panel.is_visible_in_tree(), "Hand panel visible at startup")

func _close() -> void:
	paused = false
	game.queue_free()
	await _wait(3)

func _settings(open: bool) -> void:
	game.request(&"settings")
	_check(paused == open and panel.is_visible_in_tree() == open, "Hand settings visibility or pause")
	_check(game.get_node("HUD/Play/Settings").is_visible_in_tree() == open, "Retro panel out of sync")

func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(OUT + label + ".png") == OK, "Could not save " + label)

func _robe(id: String) -> void:
	var trial = game.atelier
	for item in trial._robes:
		if item.id == id:
			trial._wear(-1, item)
			return
	_check(false, "Missing robe " + id)

# Measure the actual wrist pivot. The classic hand rotates its parent around Wrist.
func _wrists() -> Array[Transform2D]:
	var result: Array[Transform2D] = []
	if game.atelier:
		for side in ["Left", "Right"]:
			var sprite: Node2D = game.atelier.paint.get_node(side)
			result.append(sprite.global_transform)
	else:
		for hand in [game.player.hands.left, game.player.hands.right]:
			var pivot: Node2D = hand.get_node("Wrist")
			result.append(Transform2D(hand.rotation, pivot.global_position))
	return result

func _compare(before: Array[Transform2D], after: Array[Transform2D], lift: float, turn: float, context: String, inward := 0.0) -> void:
	var view: Vector2 = game.atelier.paint.size if game.atelier else game.player.hands.size
	var unit := minf(view.x / 1280.0, view.y / 720.0)
	for i in 2:
		var delta := after[i].origin - before[i].origin
		var degrees := rad_to_deg(angle_difference(before[i].get_rotation(), after[i].get_rotation()))
		var label := context + (" right" if i else " left")
		_check(delta.distance_to(Vector2(-inward if i else inward, -lift) * unit) < 0.05, "%s displacement %s" % [label, delta])
		_check(absf(degrees - (-turn if i else turn)) < 0.01, "%s angle %.3f" % [label, degrees])

func _values(lift: float, turn: float, inward := 0.0) -> void:
	_check(height.value == lift and angle.value == turn and spacing.value == inward, "Sliders did not retain the hand settings")
	var saved: Dictionary = game.tuning.section("hands")
	_check(saved.get("height") == lift and saved.get("angle") == turn and saved.get("spacing") == inward, "Unexpected saved hand settings %s" % saved)

func _atelier() -> void:
	await _open(ATELIER)
	_values(0, 0)
	var bare := _wrists()
	_robe("vest119")
	for slot in [3, 7]:
		game.atelier.choose_piece(slot, false)
	for side in ["left", "right"]:
		_check(game.atelier.jewelry(side).cuff != "", "Missing preview cuff on " + side)
	_compare(bare, _wrists(), 0, 0, "Vigil changed neutral pose")
	await _shot("hands-neutral")
	_settings(true)
	var neutral := _wrists()
	height.value = HEIGHT
	_compare(neutral, _wrists(), HEIGHT, 0, "Atelier height while paused")
	angle.value = ANGLE
	_compare(neutral, _wrists(), HEIGHT, ANGLE, "Atelier angle while paused")
	spacing.value = -30
	_compare(neutral, _wrists(), HEIGHT, ANGLE, "Apart", -30.0)
	spacing.value = SPACING
	var tuned := _wrists()
	_compare(neutral, tuned, HEIGHT, ANGLE, "Closer", SPACING)
	_robe("none")
	_compare(tuned, _wrists(), 0, 0, "Removing Vigil changed tuning")
	_robe("vest119")
	await _wait(25)
	_compare(tuned, _wrists(), 0, 0, "Paused preview drifted")
	_values(HEIGHT, ANGLE, SPACING)
	_check(panel.get_node("Status").text == "Saved", "Missing save feedback")
	await _shot("hands-panel")
	_settings(false)
	_values(HEIGHT, ANGLE, SPACING)
	await _shot("hands-tuned")
	if DisplayServer.get_name() != "headless":
		game.request(&"retro")
		await _shot("hands-native")
		game.request(&"retro")
		await _limits("atelier")
		_robe("none")
		await _limits("bare")
	# The close handler must also flush a change before the save timer fires.
	spacing.value = 0
	spacing.value = SPACING
	await _close()

func _classic() -> void:
	await _open(CLASSIC)
	_check(game.atelier == null and game.player.hands.visible, "Classic hands unavailable")
	_values(HEIGHT, ANGLE, SPACING)
	_settings(true)
	var restored := _wrists()
	# Flip the existing option to catch a reset that also restores video defaults.
	game.request(&"retro")
	var retro: bool = game.display.retro
	var video: Dictionary = game.tuning.section("video")
	panel.get_node("Reset").pressed.emit()
	var neutral := _wrists()
	_compare(neutral, restored, HEIGHT, ANGLE, "Classic restored settings", SPACING)
	_values(0, 0)
	_check(game.display.retro == retro and game.tuning.section("video") == video, "Reset changed Retro")
	height.value = HEIGHT
	_compare(neutral, _wrists(), HEIGHT, 0, "Classic height while paused")
	angle.value = ANGLE
	_compare(neutral, _wrists(), HEIGHT, ANGLE, "Classic angle while paused")
	spacing.value = SPACING
	_compare(neutral, _wrists(), HEIGHT, ANGLE, "Classic spacing while paused", SPACING)
	_settings(false)
	if DisplayServer.get_name() != "headless":
		await _limits("classic")
	var key := InputEventKey.new()
	key.keycode = KEY_B
	key.pressed = true
	root.push_input(key, true)
	await _wait(5)
	_check(game.atelier != null and game.atelier.enabled, "B failed to load Atelier")
	_settings(true)
	var trial := _wrists()
	panel.get_node("Reset").pressed.emit()
	_compare(_wrists(), trial, HEIGHT, ANGLE, "B restored settings", SPACING)
	_settings(false)
	await _close()
	await _open(ATELIER)
	_values(0, 0)
	_check(game.display.retro == retro, "Video lost on reload")
	await _close()

func _limits(label: String) -> void:
	height.value = height.max_value
	spacing.value = spacing.max_value
	angle.value = angle.max_value
	await _shot("hands-" + label + "-in")
	angle.value = angle.min_value
	await _shot("hands-" + label + "-out")
	height.value = HEIGHT
	spacing.value = SPACING
	angle.value = ANGLE

func _run() -> void:
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var path := ""
	var saving := false
	for arg in OS.get_cmdline_user_args():
		if not (arg.begins_with("--save-pass=") or arg.begins_with("--load-pass=")):
			continue
		saving = arg.begins_with("--save-pass=")
		var id := arg.get_slice("=", 1)
		path = "user://tuning-test-hands-" + id + ".json"
		if not id.is_valid_int() or FileAccess.file_exists(path) == saving:
			quit(2)
			return
		set_meta(&"witchfire_tuning_test_file", path)
	if path.is_empty() or saving:
		await _atelier()
	if not saving:
		await _classic()
		if not path.is_empty() and not errors:
			_check(DirAccess.remove_absolute(path) == OK, "Could not remove test profile")
	# Allow the dummy audio mixer to release queued sounds.
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	print("Hand settings. Errors ", errors)
	quit(1 if errors else 0)
