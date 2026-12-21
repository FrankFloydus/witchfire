extends SceneTree
## Drive Play's real picker, input routing, gesture marker and contact geometry at 60 Hz.
const EYE := Vector3(.92, 1.55, .63)
const SURFACES := [Vector3(-2., 1.33, -1.19), Vector3(.1, 0., -2.35), Vector3(-2., .105, -1.19)]
var game
var trial
var shots := []
var generic_hits := 0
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

func _key(key: Key, reverse := false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	event.shift_pressed = reverse
	if key == KEY_C:
		# The no-capture guard blocks C before it reaches Atelier.
		trial.shortcut(event)
	else:
		root.push_input(event)

func _launch(kind: StringName, origin: Vector3, aim: Vector3, _power: float) -> void:
	shots.append(kind)
	if kind in [&"rime_left", &"rime_right"]:
		var side := "left" if kind == &"rime_left" else "right"
		var eye: Camera3D = game.player.eye
		var anchor: Marker2D = trial.paint.get_node(side.capitalize() + "/Anchors/Push")
		_check((anchor.global_position.x < trial.paint.size.x * .5) == (side == "left"), "Crossed wrists")
		_check(origin.is_equal_approx(eye.project_position(anchor.global_position, .78)), "Push anchor " + side)
		_check(aim.is_equal_approx(-eye.global_basis.z), "Stable aim " + side)
		_check(trial.playback.sample(side).pose == "push", "Released off drawing " + side)
		_check(is_equal_approx(trial.playback.current(side).age, .115), "Released off marker " + side)

func _contacts() -> void:
	var book = game.spells
	var baseline: int = book.get_child_count()
	for i in SURFACES.size():
		var kind := &"rime_left" if i % 2 == 0 else &"rime_right"
		var spec = book._book[kind]
		_check(spec.damage == 1 and spec.speed == 19., "Unexpected Rimebind flight data")
		var aim := EYE.direction_to(SURFACES[i])
		# First launch has an obstructed source beyond the left wall.
		book.cast(kind, EYE + (Vector3.LEFT * 4. if i == 0 else aim * .63), aim, .33, EYE)
		await _ticks(1)
		_check(book._flights.size() == 1, "Missing flight")
		if i == 0 and not book._flights.is_empty():
			_check(book._flights.front().node.global_position.distance_to(EYE) < .4, "Launched through cover")
		await _ticks(14)
		var flash: Node3D
		for node in book.get_children():
			if node.scene_file_path == spec.impact.resource_path:
				flash = node
		_check(flash != null, "Missing ice impact at %d" % i)
		if flash:
			_check(flash.global_basis.z.dot(Vector3.UP if i == 1 else Vector3.RIGHT) > .84, "Ice impact axis")
			if i == 2:
				var plane = flash.get_node("Bloom").material_override.get_shader_parameter("rim_plane")
				_check(plane is Vector4 and plane.y > .84, "Corner ignored the floor")
		await _ticks(72)
		_check(not is_instance_valid(flash) and book.get_child_count() == baseline, "Ice impact cleanup")
	_check(book.get_node("Scorches")._active.is_empty() and generic_hits == 0, "Ice used fire contact")
	var sky := Vector3.UP * 100.
	book.cast(&"rime_right", sky, Vector3.FORWARD, .33, sky)
	await _ticks(90)
	_check(book._flights.is_empty() and book.get_child_count() == baseline, "Range miss left an effect")

func _pursuit() -> void:
	# Exercise the real Push clock against the moving entrance target.
	var hero = game.player
	var victim = game.dungeon.get_node("Entrance/Warden")
	var d: Vector3 = victim.get_node("Chest").global_position - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))
	trial.equip("right", trial.KINDS.find("rime"))
	await _ticks(8)
	hero.trigger(1, true)
	hero.trigger(1, false)
	await _ticks(55)
	_check(victim.hp == victim.max_hp - 1, "Rime passed through the advancing Warden")

	# Reproduce the start of a flight segment already inside the body, as
	# when a moving capsule crosses the previous endpoint between ticks.
	var chest: Vector3 = victim.get_node("Chest").global_position
	game.spells.cast(&"rime_left", chest, Vector3.FORWARD, .33, chest)
	await _ticks(1)
	_check(victim.hp == victim.max_hp - 2 and game.spells._flights.is_empty(),
		"Missed initial overlap or failed to consume the dart")

func _run() -> void:
	game = load("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	trial = game.atelier
	var hero = game.player
	hero.awakened.disconnect(game._start)
	hero.launch.connect(_launch)
	game.spells.struck.connect(func(): generic_hits += 1)
	await _ticks(8)
	await _contacts()
	_check(trial.left_spell == "cast" and trial.right_spell == "cast", "Changed starting spells")
	_key(KEY_Q, true)
	_key(KEY_E, true)
	_check(trial.left_spell == "rime" and trial.right_spell == "rime", "Reverse cycle from Quick Cast")
	_key(KEY_Q)
	_key(KEY_E)
	_key(KEY_TAB)
	await process_frame
	var panel: Control = trial.picker.get_node("Shade/Panel")
	for side in ["Left", "Right"]:
		var button: Button = panel.get_node("Body/Hands/" + side + "/Rimebind")
		button.pressed.emit()
		_check(button.button_pressed and button.is_visible_in_tree(), side + " picker choice")
	_check(panel.get_global_rect().encloses(panel.get_node("Body/Resume").get_global_rect()), "Spellbook overflow")
	_key(KEY_TAB)
	_check(trial.left_spell == "rime" and trial.right_spell == "rime" and not paused, "Loadout")
	await physics_frame
	var prep = trial.rime_preparation
	for control in [KEY_X, KEY_TAB, KEY_C]:
		hero.trigger(1, true)
		hero.trigger(2, true)
		await _ticks(5)
		_check(prep.left.visible and prep.right.visible, "Missing preparation")
		_key(control)
		_check(not prep.left.visible and not prep.right.visible, "Preparation survived cancel")
		_check(not trial.auras.left.visible and not trial.auras.right.visible, "Gesture light survived cancel")
		if control == KEY_TAB:
			_key(KEY_TAB)
		if control == KEY_C:
			_check(trial.playback.active("both") == "charge", "C did not replace Rimebind")
			trial.cancel()
		await _ticks(14)
	_check(shots.is_empty(), "Cancelled gesture launched")
	hero.trigger(2, true)
	hero.trigger(1, true)
	hero.trigger(2, false)
	await _ticks(6)
	_check(shots.is_empty(), "Fired before Release")
	await _ticks(1)
	_check(shots == [&"rime_left", &"rime_right"], "Independent tap and hold")
	await _ticks(10)
	_check(trial.playback.active("left") == "rime" and trial.playback.active("right") == "rime", "Cut recovery")
	await _ticks(1)
	_check(not trial.playback.active("left") and not trial.playback.active("right"), "Overlong recovery")
	await _ticks(24)
	_check(shots.size() == 2 and not prep.left.visible and not prep.right.visible, "Repeated or stale Rimebind")
	_check(not trial.auras.left.visible and not trial.auras.right.visible, "Lingering Rimebind light")
	hero.trigger(1, false)
	shots.clear()
	hero.trigger(1, true)
	hero.trigger(2, true)
	await _ticks(5)
	_key(KEY_Q)
	_check(not prep.left.visible and prep.right.visible, "Q cancelled wrong hand")
	hero.trigger(1, false)
	await _ticks(24)
	_check(shots == [&"rime_right"], "Other hand lost its shot")
	shots.clear()
	hero.trigger(1, true)
	hero.trigger(2, true)
	await _ticks(26)
	_check(shots == [&"rime_right", &"witchfire", &"witchfire"], "Mixed Quick Cast did not repeat independently")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	await process_frame
	game = load("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	trial = game.atelier
	await _ticks(12)
	await _pursuit()
	game.queue_free()
	# Dummy audio runs in real time even when the physics clock advances faster.
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	print("Rimebind casting errors ", errors)
	quit(1 if errors else 0)
