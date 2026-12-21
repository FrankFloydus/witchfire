extends SceneTree
## Exercise the main scene with deterministic steps, even without --fixed-fps.
const STEP := 1. / 60.
const CHANNEL := {"fov_pull": 8., "shake": .36, "shake_rate": 17.}
const GRASP := {"fov_pull": 4., "shake": .2, "shake_rate": 7.}
var game
var hero
var hands
var camera
var shots: Array[StringName] = []
var failures := 0

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _step(count: int) -> void:
	for tick in count:
		hands._physics_process(STEP)
		camera._process(STEP)

func _zoom(amount: float) -> void:
	_check(camera.current and is_equal_approx(camera.fov, hero.eye.fov - amount), "Expected zoom %s" % amount)

func _launched(kind: StringName, _origin: Vector3, aim: Vector3, _power: float) -> void:
	_check(aim.is_equal_approx(-hero.eye.global_basis.z), "Launch followed render camera")
	shots.append(kind)

func _previews() -> void:
	var controls = game.controls
	game.request(&"settings")
	controls.get_node("Tabs/Preview").button_pressed = true
	_check(paused and hands.can_process() and camera.can_process() and not hero.can_process(), "Preview did not isolate the dungeon")
	for tick in 55:
		await physics_frame
	_zoom(5.)
	for key in CHANNEL:
		controls.fields[key].value = CHANNEL[key]
	_step(1)
	_zoom(8.)
	_check(not camera.jitter.is_zero_approx(), "Missing charge tremor")
	controls.get_node("Tabs/Grasp").pressed.emit()
	for tick in 34:
		await physics_frame
	_zoom(3.)
	for key in GRASP:
		controls.fields[key].value = GRASP[key]
	_step(1)
	_zoom(4.)
	_check(not hands.focus.right.captive.target and not hands.focus.right.get_node("Seize").playing, "Preview seized a target")
	controls.get_node("Tabs/Preview").button_pressed = false
	_check(paused and hero.eye.current and hands.paint._active[1] == "rest", "Preview left a frozen palm")
	controls.get_node("Tabs/Camera").pressed.emit()
	controls.get_node("Tabs/Preview").button_pressed = true
	for tick in 50:
		await physics_frame
	controls.get_node("Tabs/Preview").button_pressed = false
	_check(paused and hero.eye.current and hands.paint._active[0] == "rest" and hands.paint._active[1] == "rest", "Frozen charge")
	game.request(&"settings")
	_step(20)
	_check(not paused and not hero.awake and shots.is_empty() and hero.eye.current, "Preview affected gameplay")
	# --test-no-mouse-capture keeps these settings in the SceneTree only.
	var saved := preload("res://framework/core/tuning_store.gd").new()
	saved.load_settings(self)
	for key in CHANNEL:
		_check(saved.section("channel").get(key) == CHANNEL[key], "Lost charge " + key)
		_check(saved.section("grasp_camera").get(key) == GRASP[key], "Lost lift " + key)

func _single() -> void:
	var original: Transform3D = hero.eye.global_transform
	hands.equip("left", hands.KINDS.find("single"))
	hero.trigger(2, true)
	_step(30)
	_zoom(4.)
	var jitter: Vector3 = camera.jitter
	_step(1)
	_check(not jitter.is_zero_approx() and jitter != camera.jitter, "Missing continuous tremor")
	_step(38)
	_zoom(8.)
	_check(hero.eye.global_transform == original, "Moving aim")
	camera.configure({"fov_pull": 0., "shake": .2}, GRASP)
	_step(1)
	_zoom(0.)
	_check(not camera.jitter.is_zero_approx(), "Shake alone")
	camera.configure({"fov_pull": 0., "shake": 0.}, GRASP)
	_step(1)
	_check(hero.eye.current and camera.jitter.is_zero_approx(), "Both effects off")
	camera.configure({"fov_pull": 6., "shake": 0.}, GRASP)
	_step(1)
	_zoom(6.)
	_check(camera.jitter.is_zero_approx(), "Zoom alone")
	camera.configure(CHANNEL, GRASP)
	_step(1)
	hero.trigger(2, false)
	_step(6)
	_zoom(4.)
	_check(camera.jitter.is_zero_approx(), "Tremor persisted into launch")
	_step(24)
	_check(hero.eye.current and shots == [&"witchfire"], "Single release")
	hero.trigger(2, true)
	_step(45)
	game.request(&"settings")
	_check(paused and hero.eye.current and hands.paint._active[0] == "rest", "Settings froze live charge")
	game.request(&"settings")

func _combined() -> void:
	hands.equip("left", 0)
	hands.equip("right", 0)
	var event := InputEventKey.new()
	event.keycode = KEY_C
	event.pressed = true
	hands.shortcut(event)
	_step(56)
	_zoom(8.)
	event.pressed = false
	hands.shortcut(event)
	_step(48)
	_check(hero.eye.current and shots == [&"witchfire", &"combined"], "C release")
	event.pressed = true
	hands.shortcut(event)
	_step(68)
	_zoom(8.)
	game._release()
	_check(hero.eye.current and camera.jitter.is_zero_approx(), "Cancel failed to restore Eye")
	_step(30)
	_check(shots.size() == 2, "Dual cast launched after cancel")

func _mixed() -> void:
	hands.equip("left", hands.KINDS.find("undertow"))
	hands.equip("right", hands.KINDS.find("single"))
	hero.trigger(2, true)
	_step(8)
	_check(hero.eye.current, "Zoom before Catch")
	_step(10)
	_check(camera.current and camera.fov > hero.eye.fov - 4. and camera.fov < hero.eye.fov, "No progressive lift")
	_step(18)
	_zoom(4.)
	hero.trigger(1, true)
	_step(96)
	_zoom(8.)
	hero.trigger(1, false)
	_step(80)
	_zoom(4.)
	_check(shots.back() == &"void", "Mixed cast lost a launch")
	hero.trigger(2, false)
	_step(20)
	_check(hero.eye.current, "Undertow release")
	game._release()
	hands.equip("right", hands.KINDS.find("grasp"))
	hero.trigger(1, true)
	hero.trigger(1, false)
	_step(30)
	_zoom(4.)
	_step(32)
	_check(hero.eye.current, "Grasp tap never ended")

func _grip() -> void:
	var motion = hands.playback
	hands.preview_charge()
	_step(63)
	var base: Dictionary = motion.sample("left")
	motion.configure({"finger_speed": 2.5})
	_check(motion.sample("left") == base, "Speed jumped at slider change")
	_step(9)
	var changed: Dictionary = motion.sample("left")
	hands.preview_charge()
	motion.configure({})
	_step(72)
	var authored: Dictionary = motion.sample("left")
	_check(changed.matrix == authored.matrix and changed.bones != authored.bones, "Speed affected wrist or left fingers unchanged")
	motion.configure({"finger_noise": 0.})
	_check(motion.sample("left").bones != authored.bones, "No tremor adjustment")
	motion.configure({"motion": "original"})
	for angle in motion.sample("left").bones.values():
		_check(is_zero_approx(angle), "Original grip moved")
	motion.configure({"finger_speed": 1.65, "finger_noise": .6, "motion": "expressive"})
	_check(motion.sample("left") == authored, "Changed default grip")
	game._release()

func _run() -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	hero = game.player
	hands = game.atelier
	camera = game.get_node("CastCamera")
	hero.awakened.disconnect(game._start)
	hero.launch.connect(_launched)
	await physics_frame
	await _previews()
	_single()
	_combined()
	_mixed()
	_grip()
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Mouse capture")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Play camera. Errors ", failures)
	quit(1 if failures else 0)
