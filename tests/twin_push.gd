extends SceneTree
## F6 trial. Cast through the normal paired shortcut without capturing the desktop.
var game
var errors := 0
var launches := []
var pictures := false

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _aim(at: Vector3) -> void:
	var hero = game.player
	var d: Vector3 = at - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	_check(game.atelier.shortcut(event), "Unhandled " + event.as_text())

func _ticks(count: int, labels := {}) -> void:
	for i in range(1, count + 1):
		await physics_frame
		if pictures and labels.has(i):
			await RenderingServer.frame_post_draw
			var path := "res://proof/push-" + str(labels[i]) + ".png"
			_check(root.get_texture().get_image().save_png(path) == OK, "Save " + path)

func _result(id: String, hits: int, damage: int) -> void:
	var stats: Dictionary = game.telemetry.snapshot()
	print(id, " ", stats.both)
	_check(launches.size() == 1 and launches[0].spell_id == id and launches[0].marker == "Impact", "Expected one impact")
	_check(stats.total.casts == 1 and stats.both.casts == 1 and stats.both.hits == hits and stats.both.damage == damage, "Unexpected front damage " + id)
	_check(game.atelier.playback.active("both") == "" and game.spells._flights.is_empty(), "Incomplete recovery or lingering front")
	game._reset_meter()
	launches.clear()

func _mode(expected: int) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_Z
	key.pressed = true
	game._input(key)
	_check(game.gesture_mode == expected, "Unexpected comparison mode")

func _drive(slots: Array) -> void:
	var tap = slots[4].gesture.phases
	var hold = slots[5].gesture.phases
	_check(tap[0] == hold[0] and tap[1] == hold[2] and tap[2] == hold[3], "Different tap and hold stroke")
	_check(slots[3].gesture.phases[-2] != tap[1], "Seal must keep its own exit")
	var frames: Array = tap[1].source.data
	var start: Array = frames.front().hands
	_check(start == tap[0].source.data.back().hands and start == hold[1].source.data.front().hands, "Drive join")
	var contact := false
	for frame in frames:
		if frame.marker == "Impact":
			contact = true
			_check(is_equal_approx(frame.time, .167), "Impact missed arm lock")
		for i in 2:
			var hand = frame.hands[i]
			var m: Array = hand.matrix
			var a: Array = start[i].matrix
			var sign_x := 1 if i == 0 else -1
			# Track the finger bases rather than pinning the wrist in place.
			var dy: float = m[5] - a[5] + .49 * ((m[1] - a[1]) * 135 * sign_x - (m[3] - a[3]) * 315)
			_check(absf(dy) < 60., "Knuckles changed height on " + hand.side)
			if contact:
				_check(hand.pose == "push" and (m[4] - a[4]) * sign_x > 260 and a[5] - m[5] > 135,
					"Missing forearm travel on " + hand.side)
				_check(Vector2(m[0], m[1]).length() < .65 * Vector2(a[0], a[1]).length(), "Lost depth")
	_check(contact and frames.back().time >= .35, "Missing extended hold")
	for frame in slots[3].gesture.phases[0].source.data:
		var hand = frame.hands[0]
		if hand.pose == "turn_palm":
			var m: Array = hand.matrix
			_check(absf(m[4] - 157.) <= 3. and absf(Vector2(m[0], m[1]).length() - .782) < .001, "Seal palm drift")

func _drive_reel() -> void:
	_mode(1)
	game.atelier.toggle_jewelry()
	await _ticks(38)
	for mode in [1, 0]:
		if mode == 0:
			_mode(2)
			_mode(0)
		for key in [KEY_5, KEY_6]:
			_key(key, true)
			await _ticks(67 if key == KEY_6 else 3)
			_key(key, false)
			await _ticks(77)
			_check(launches.size() == (1 if mode == 0 else 0), "Drive reel emission count")
			launches.clear()

func _reel() -> void:
	if "--drive" in OS.get_cmdline_user_args():
		await _drive_reel()
		return
	_mode(1)
	await _ticks(22)
	for key in [KEY_5, KEY_6, KEY_4, KEY_3, KEY_1, KEY_2]:
		_key(key, true)
		if key in [KEY_6, KEY_2]:
			await _ticks(65)
		_key(key, false)
		await _ticks(88 if key in [KEY_3, KEY_4] else 67)
	_check(launches.is_empty(), "Unexpected rehearsal shot")

func _compare() -> void:
	var playback = game.atelier.playback
	var slots: Array = game.atelier.paired_slots
	var orb = playback.catalog.get_spell("charge")
	_check(slots.size() == 9, "Expected nine paired shortcuts")
	_drive(slots)
	_mode(1)
	_check(not game.cast_meter.visible, "DPS obscures the hand study")
	for slot in slots:
		var definition = playback.catalog.get_spell(slot.id)
		_check(definition.emissions.is_empty() and not slot.emissions.is_empty(), "Mutated live emissions")
		_check(definition.gesture.speed == slot.gesture.speed, "Real time mode")
		if slot.id in ["double_crush", "stretch"]:
			_check(definition.gesture.phases == slot.gesture.phases, "Trial changed the live gesture")
			continue
		var reference = slots[4] if slot.id in ["level_push", "level_charge", "level_frost"] else slots[0]
		if slot.id == "seal_push":
			reference = slots[3]
		_check(definition.gesture.phases[-2] == reference.gesture.phases[-2]
				and definition.gesture.phases[-1] == reference.gesture.phases[-1], "Different release or recovery")
		if slot.id in ["grasp_push", "seal_push"]:
			var phases = definition.gesture.phases
			_check(phases[0].source.data.back().hands == phases[1].source.data.front().hands, "Brace pose mismatch")
	_key(KEY_1, true)
	_key(KEY_1, false)
	_mode(1)
	await _ticks(58, {9: "ready", 17: "forward", 27: "return"})
	_key(KEY_2, true)
	await _ticks(74, {50: "brace"})
	_key(KEY_2, false)
	await _ticks(58)
	_key(KEY_3, true)
	_key(KEY_3, false)
	await _ticks(79, {9: "grasp-open", 29: "grasp-fist", 37: "grasp-curl", 46: "grasp-push"})
	_key(KEY_4, true)
	_key(KEY_4, false)
	await _ticks(80, {5: "seal-turn", 13: "seal-sign", 26: "seal-join", 32: "seal-curl", 40: "seal-push"})
	_key(KEY_5, true)
	_key(KEY_5, false)
	await _ticks(64, {15: "level-ready", 21: "level-mid", 27: "level-front", 45: "level-return"})
	_key(KEY_6, true)
	await _ticks(61, {51: "level-hold"})
	_key(KEY_6, false)
	await _ticks(54, {11: "level-release"})
	_mode(2)
	_key(KEY_4, true)
	_key(KEY_4, false)
	await _ticks(72, {71: "slow"})
	_check(playback.active("both") == "seal_push" and absf(playback.current("both").age - .48) < .02, "40% timing")
	await _ticks(90)
	_check(launches.is_empty() and game.telemetry.snapshot().total.damage == 0, "Preview dealt damage")
	_mode(0)
	_check(game.cast_meter.visible, "Meter did not return in Live")
	for slot in slots:
		_check(playback.catalog.get_spell(slot.id) == slot, "Lost live resource")
	_check(playback.catalog.get_spell("charge") == orb, "Orb binding changed")

func _run() -> void:
	pictures = DisplayServer.get_name() != "headless"
	if pictures:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://proof"))
	var saved: Dictionary = (load("res://data/tuning/TUN_Game.json") as JSON).data.duplicate(true)
	saved.video.retro = true
	set_meta(&"witchfire_tuning_cache", saved)
	game = load("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _ticks(14)
	game.atelier.casts.executed.connect(func(ctx):
		if ctx.action == "projectile":
			launches.append(ctx))
	_aim(Vector3(-9, 1.35, 9))
	await _ticks(6)
	if "--reel" in OS.get_cmdline_user_args():
		await _reel()
		await _finish()
		return
	await _compare()
	_key(KEY_3, true)
	_key(KEY_3, false)
	await _ticks(100)
	_result("grasp_push", 3, 6)
	_key(KEY_4, true)
	_key(KEY_4, false)
	await _ticks(98, {13: "seal-live"})
	_result("seal_push", 3, 6)
	_key(KEY_5, true)
	_key(KEY_5, false)
	await _ticks(76, {28: "level-live"})
	_result("level_push", 3, 6)
	_key(KEY_6, true)
	await _ticks(70)
	_key(KEY_6, false)
	await _ticks(70, {13: "level-charged"})
	_result("level_charge", 5, 25)
	_key(KEY_1, true)
	await _ticks(14, {9: "contract"})
	_check(launches.is_empty(), "Early tap impact")
	await _ticks(56, {3: "strike", 10: "flight", 30: "hit"})
	_key(KEY_1, false)
	_check(launches.size() == 1 and is_equal_approx(launches[0].age, .27), "Tap must fire at full extension")
	_result("twin_push", 3, 6)
	_key(KEY_2, true)
	await _ticks(38)
	_key(KEY_1, true)
	_key(KEY_1, false)
	_key(KEY_C, false)
	await _ticks(81, {58: "hold"})
	_check(launches.is_empty() and game.atelier.playback.held("both"), "Interfering release during hold")
	_check(game.player.charge >= .99 and not game.atelier.orbs.both.visible, "Charged hands without a sphere")
	var release_time: float = game.atelier.playback.current("both").age
	_key(KEY_2, false)
	await _ticks(70, {7: "full", 13: "wave", 33: "five"})
	_check(launches.size() == 1 and is_equal_approx(launches[0].age, release_time + .11), "Held thrust duration")
	_result("twin_charge", 5, 25)
	if pictures:
		game.request(&"retro")
		_mode(1)
		_key(KEY_4, true)
		_key(KEY_4, false)
		await _ticks(70, {13: "native-seal", 40: "native-seal-front"})
		_key(KEY_5, true)
		_key(KEY_5, false)
		await _ticks(66, {15: "native-ready", 27: "native-front"})
		_mode(2)
		_mode(0)
	_key(KEY_2, true)
	_key(KEY_2, false)
	await _ticks(70, {17: "native", 23: "native-wave"})
	_result("twin_charge", 3, 6)
	_key(KEY_2, true)
	await _ticks(55)
	_key(KEY_2, false)
	await _ticks(70, {13: "native-full", 45: "native-hit"})
	_result("twin_charge", 5, 25)
	_aim(Vector3(0, 1.4, -15))
	_key(KEY_1, true)
	_key(KEY_1, false)
	await _ticks(70)
	_result("twin_push", 0, 0)
	_key(KEY_2, true)
	await _ticks(24)
	game.request(&"settings")
	game.request(&"settings")
	_key(KEY_2, false)
	await _ticks(40)
	_check(launches.is_empty() and game.atelier.playback.active("both") == "", "Menu must cancel without firing")
	await _finish()

func _finish() -> void:
	game.get_node("Stage/Witch/Audio/Drone").stop()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Twin Push errors ", errors)
	quit(1 if errors else 0)
