extends SceneTree
## Exercise the Play shortcuts through the viewport without taking the desktop pointer.
const FITS := preload("res://game/characters/witch/atelier/paint/BAKE_Wardrobe.json")
const OUT := "res://proof/hand_axes/game/"
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		if errors < 8:
			push_error(message)
		errors += 1

func _key(code: Key, shift := false) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = down
		root.push_input(event)

func _wheel(button: MouseButton, shift := true) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.shift_pressed = shift
		event.position = root.get_visible_rect().size * .5
		event.pressed = down
		root.push_input(event)

func _proof(game: Node, name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var saved: bool = game.display.retro
	for retro in [false, true]:
		game.display.post.set_shader_parameter("retro", retro)
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		var path := OUT + "robe-hud-%s-%s-%d.png" % [name, "retro" if retro else "native", frame.get_width()]
		_check(frame.save_png(path) == OK, "Could not capture " + path)
	game.display.post.set_shader_parameter("retro", saved)

func _run() -> void:
	var game := preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var trial = game.atelier
	var label: Label = trial.picker.equipped_robe
	var catalog := {}
	for item in FITS.data.catalog.robes:
		catalog[item.id] = item
	var seen: Array[String] = []
	var legends: Array[String] = []
	var level := 0
	_check(trial.robe == "ragged" and catalog[trial.robe].level == 1, "Start with Ragged Violet")
	_check(label.is_visible_in_tree() and "Ragged Violet" in label.text, "Missing starting robe label")
	await _proof(game, "base")
	_wheel(MOUSE_BUTTON_WHEEL_UP, false)
	_check(trial.robe == "ragged", "Wheel without Shift changed the robe")
	for i in catalog.size():
		var id: String = trial.robe
		_check(id in catalog and id not in seen, "Unexpected robe " + id)
		if not id in catalog:
			break
		seen.append(id)
		var item: Dictionary = catalog[id]
		_check(item.name in label.text and "Level %d" % item.level in label.text, "Incorrect label for " + id)
		_check(("LEGENDARY" in label.text) == (item.rarity == "legendary"), "Incorrect rarity for " + id)
		_check((label.get_theme_color("font_color") == Color("#ffc071")) == (item.rarity == "legendary"), "Incorrect color for " + id)
		_check(not label.get_global_rect().intersects(game.hud.get_node("Play/Health").get_global_rect()), "Label overlaps health " + id)
		if item.rarity == "legendary":
			if legends.is_empty():
				_check(level == 100, "Skipped highest base level")
				level = 0
			legends.append(id)
		else:
			_check(legends.is_empty(), "Base after legendary " + id)
		_check(item.level >= level, "Out of order " + id)
		level = int(item.level)
		_wheel(MOUSE_BUTTON_WHEEL_UP)
	_check(seen.size() == 154 and legends.size() == 30, "Incomplete robe cycle")
	_check(trial.robe == "ragged", "Forward wrap")
	seen.reverse()
	for id in seen:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
		_check(trial.robe == id, "Expected previous robe " + id)
	for id in legends:
		_key(KEY_L)
		_check(trial.robe == id, "Expected legendary " + id)
	_key(KEY_L)
	_check(trial.robe == "vest128", "Legendary wrap")
	_check("The Last Sheaf" in label.text and "LEGENDARY" in label.text, "Missing legendary label")
	await _proof(game, "legendary")
	_key(KEY_L, true)
	_check(trial.robe == "none" and label.text.is_empty(), "Hide robe")
	_key(KEY_L, true)
	_check(trial.robe == "vest128" and "The Last Sheaf" in label.text, "Restore robe")
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_check(trial.robe == "vest117", "Back to highest base from legendary shortcut")
	for code in [KEY_TAB, KEY_R, KEY_M, KEY_K, KEY_ESCAPE]:
		_key(code)
		_wheel(MOUSE_BUTTON_WHEEL_UP)
		_check(paused and trial.robe == "vest117", "Wheel leaked through menu " + str(code))
		_key(code)
	_key(KEY_TAB)
	_check(not label.is_visible_in_tree(), "Robe label leaked through spellbook")
	trial.picker.wardrobe.get_node("Robe").pressed.emit()
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_check(trial.picker.catalog.visible and trial.robe == "vest117", "Scrolling changed catalog selection")
	var option := trial.picker.items.get_node_or_null("vest116") as Button
	if option:
		option.pressed.emit()
	_key(KEY_TAB)
	_check(label.is_visible_in_tree() and catalog.vest116.name in label.text, "Label ignored Tab selection")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_check(trial.robe == "vest117", "Wheel ignored Tab selection")
	_check(not game.player.awake and trial.left_spell == "cast" and trial.right_spell == "cast", "Wheel triggered combat or changed spells")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	await process_frame
	print("Play robe cycle. Robes ", seen.size(), ", legendary ", legends.size(), ", errors ", errors)
	quit(1 if errors else 0)
