extends SceneTree
## Exercise per-robe settings and physical flask response in an isolated profile.
const FITS := preload("res://game/characters/witch/atelier/paint/BAKE_Wardrobe.json")
var game
var trial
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

func _wear(id: String) -> void:
	trial._wear(-1, trial._robes.filter(func(item): return item.id == id).front())

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)

func _amount(expected: float) -> void:
	for wrist in trial.paint._wardrobes:
		_check(is_equal_approx(wrist.material.get_shader_parameter("robe_glow"), expected), trial.robe + " glow")

func _run() -> void:
	for item in FITS.data.catalog.robes:
		if item.rarity != "legendary" or item.id in ["vest119", "ossuary"]:
			continue
		var track: Dictionary = FITS.data.relics[item.id]
		for index in track.glow.size():
			var a: Array = track.motion[index]
			var b: Array = track.glow[index]
			_check(a.slice(1) == b.slice(1) and b[0] == a[0] + a[2] + 4, item.id + " unmatched cel")
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	trial = game.atelier
	game.player.awakened.disconnect(game._start)
	for i in 12:
		await physics_frame
	_wear("vest142")
	_key(KEY_TAB)
	trial.picker.glow.value = .18
	_amount(.18)
	_key(KEY_TAB)
	_key(KEY_PLUS)
	_amount(.23)
	_wear("vest127")
	_amount(.45)
	_key(KEY_MINUS)
	_amount(.4)
	_wear("vest142")
	_amount(.23)
	_key(KEY_J)
	_amount(0)
	_check(trial.paint._wardrobes[0]._moving.is_empty(), "Original contains robe motion")
	_key(KEY_J)
	_amount(0)
	_check(not trial.paint._wardrobes[0]._moving.is_empty(), "No animation with glow disabled")
	_key(KEY_J)
	_amount(.23)
	game._flush_tuning()
	var saved := preload("res://framework/core/tuning_store.gd").new()
	saved.load_settings(self)
	_check(saved.section("robe_glow") == {"vest142": .23, "vest127": .4}, "Lost settings")
	_wear("vest144")
	for wrist in trial.paint._wardrobes:
		_check(wrist._moving.front().has("flask"), "Missing live glass coordinates on wrist")
	await process_frame
	await process_frame
	for wrist in trial.paint._wardrobes:
		_check(wrist.material.get_shader_parameter("fluid_clock") > 0., "Missing fluid clock")
	trial._update_flask(1./60.)
	game.player.rotation.y += .52
	for i in 6:
		trial._update_flask(1./60.)
	_check(trial._lean > .4, "No turn response")
	for i in 150:
		trial._update_flask(1./60.)
	_check(absf(trial._lean) < .02, "Flask did not settle")
	game.player.velocity = game.player.global_basis.x * 5.
	for i in 6:
		trial._update_flask(1./60.)
	_check(trial._lean < -.4, "No strafe response")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	print("Robe tuning errors ",errors)
	game.queue_free()
	await process_frame
	quit(1 if errors else 0)
