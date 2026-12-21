extends SceneTree
## Paired glove controls in both dungeon entry paths.
const IDS := ["linen", "kid", "lace", "scale", "chapel"]
const TITLES := ["Linen Wraps", "Kidskin Gloves", "Mourning Lace", "Serpent Gloves", "Chapel Gloves"]
const OUT := "res://proof/hand_axes/game/"
var errors := 0
var trial

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _key(code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo
	root.push_input(event)

func _expect(id: String) -> void:
	_check(trial.glove == id and trial.paint._glove == id, "Expected glove '%s'" % id)
	for wrist in ["Left", "Right"]:
		var ink: ShaderMaterial = trial.paint.get_node(wrist).material
		var art: Texture2D = ink.get_shader_parameter(&"glove_art")
		_check(ink.get_shader_parameter(&"gloved") == (id != ""), "Glove visibility on " + wrist)
		if id.is_empty():
			_check(art == null, "Lingering glove on " + wrist)
		else:
			_check(art != null and art.resource_path.get_file().begins_with("TEX_Glove_" + id.to_pascal_case() + "_"), "Wrong painting on " + wrist)
	var grid: GridContainer = trial.picker.gloves
	_check(grid.get_node("Toggle").button_pressed == (id != ""), "Glove switch out of sync")
	for model in IDS:
		_check(grid.get_node(model).button_pressed == (model == id), "Wrong highlight for " + model)

func _menu(game: Node) -> void:
	_key(KEY_TAB)
	await process_frame
	await process_frame
	var grid: GridContainer = trial.picker.gloves
	var panel: Control = trial.picker.wardrobe.get_parent()
	_check(paused and grid.is_visible_in_tree(), "Missing glove controls in spellbook")
	_check(panel.get_global_rect().encloses(trial.picker.wardrobe.get_global_rect()), "Wardrobe overflow")
	_check(grid.get_child_count() == IDS.size() + 1, "Unexpected glove count")
	for i in IDS.size():
		var button: Button = grid.get_child(i + 1)
		_check(button.text == TITLES[i], "Glove label for " + IDS[i])
		_check(button.name == IDS[i] and button.size.x >= button.get_combined_minimum_size().x, "Glove button layout")
		button.pressed.emit()
		_expect(IDS[i])
	grid.get_node("Toggle").pressed.emit()
	_expect("")
	_key(KEY_H)
	_expect("chapel")
	_key(KEY_Y)
	_expect("linen")
	trial.picker.wardrobe.get_node("Robe").pressed.emit()
	_key(KEY_Y)
	_expect("kid")
	_check(paused and grid.is_visible_in_tree(), "Glove shortcut did not return to wardrobe")
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		var saved: bool = game.display.retro
		for retro in [false, true]:
			game.display.post.set_shader_parameter("retro", retro)
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var name := "glove-menu-%s-%d.png" % ["retro" if retro else "native", frame.get_width()]
			_check(frame.save_png(OUT + name) == OK, "Could not capture menu")
		game.display.post.set_shader_parameter("retro", saved)
	_key(KEY_TAB)
	_check(not paused, "Cannot leave glove picker")

func _run() -> void:
	var game := preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	trial = game.atelier
	game.player.awakened.disconnect(game._start)
	_expect("")
	_key(KEY_H)
	_expect("linen")
	_key(KEY_H)
	_expect("")
	for model in IDS:
		_key(KEY_Y)
		_expect(model)
	_key(KEY_Y, true)
	_expect("chapel")
	_key(KEY_G)
	_key(KEY_1)
	_key(KEY_L)
	_key(KEY_J)
	_expect("chapel")
	var outfit := [trial.robe, trial.jewelry("left"), trial.jewelry("right")]
	trial.equip("left", trial.KINDS.find("ward"))
	trial.trigger("left", true)
	for i in 30:
		await physics_frame
	_expect("chapel")
	var ward: Texture2D = trial.paint.get_node("Left").material.get_shader_parameter(&"glove_art")
	_check(ward != null and ward.resource_path.ends_with("TEX_Glove_Chapel_Idle.png"), "Ward changed material")
	var cut = trial.paint.get_node("Left").material.get_shader_parameter(&"glove_cut")
	_check(cut == preload("res://game/characters/witch/atelier/gloves/glove_cuts.gd").mask_for("ward_seal"), "Ward retained idle cut")
	_key(KEY_H)
	_expect("")
	_key(KEY_H)
	_expect("chapel")
	_key(KEY_Y)
	_expect("linen")
	_check(trial.focus.left.guarding, "Gloves interrupted Ward")
	trial.trigger("left", false)
	await _menu(game)
	_check(outfit == [trial.robe, trial.jewelry("left"), trial.jewelry("right")], "Gloves changed gear")
	_key(KEY_B)
	_expect("kid")
	game.queue_free()
	await process_frame
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	trial = game.atelier
	_expect("")
	_key(KEY_Y)
	_expect("linen")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	await process_frame
	print("Atelier gloves. Errors ", errors)
	quit(1 if errors else 0)
