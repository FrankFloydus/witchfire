extends SceneTree
## Run at --fixed-fps 60 with -- --test-no-mouse-capture.

var errors := 0
var shots: Array[StringName] = []
var powers: Array[float] = []
var trial
var left: ShaderMaterial
var right: ShaderMaterial
var original: Shader


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
		_check(left.get_shader_parameter(&"show_original") == false, "Raw painting bypassed the ring correction")
		_check(left.get_shader_parameter(&"painted_set") == (not trial.enabled), "Ring selection drifted")


func _check_set(full: bool, equipped: bool, pose: int) -> void:
	_check(trial.enabled == (not full) and trial.equipped == equipped, "Wrong ring selection")
	_check(left.get_shader_parameter(&"show_original") == false, "Raw painting on toggle")
	_check(left.get_shader_parameter(&"painted_set") == full, "Full set mismatch")
	_check(left.get_shader_parameter(&"equipped") == equipped, "Middle emerald choice lost")
	_check(left.get_shader_parameter(&"pose") == pose, "Expected pose %d" % pose)
	_check(right.shader == original, "Right shader changed")


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)


func _check_lights() -> void:
	var points: PackedVector4Array = left.get_shader_parameter(&"points")
	var radiance: PackedVector3Array = left.get_shader_parameter(&"radiance")
	_check(points.size() == 23 and points[3].w > 0, "Room lamps missing")
	_check(points == right.get_shader_parameter(&"points"), "Different lamp positions")
	_check(radiance.size() == 23 and radiance == right.get_shader_parameter(&"radiance"), "Different light colours")
	_check(left.get_shader_parameter(&"clock") == right.get_shader_parameter(&"clock"), "Clock drift")


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	var scene := preload("res://lab/painted_casts/play.tscn")
	var alias := preload("res://lab/hand_rig/casts/play.tscn")
	_check(alias.get_state().get_node_instance(0) == scene, "Old play link")
	var game := scene.instantiate()
	var hands := game.get_node("Stage/Witch/Foreground/Hands")
	left = hands.get_node("Frame/Rig/LeftHand/Wrist/Paint").material
	right = hands.get_node("Frame/Rig/RightHand/Wrist/Paint").material
	original = right.shader
	var art := {}
	for key in [&"illustration", &"relief", &"cupped", &"cupped_relief", &"fire", &"tint"]:
		art[key] = left.get_shader_parameter(key)
	root.add_child(game)
	current_scene = game
	trial = game.get_node("CastTrial")
	var hero = game.player
	# Keep opponents still in this test only. Leave both spell paths intact.
	_check(hero.awakened.is_connected(game._start), "The trial disabled combat")
	hero.awakened.disconnect(game._start)
	hands.fired.connect(func(kind): shots.append(kind))
	hero.launch.connect(func(_kind, _origin, _aim, power): powers.append(power))
	await _frames(5)
	_check(trial.hands == hands and trial.ink == left and hands.ink[0] == left, "Left material was replaced")
	_check(left.shader == preload("res://lab/ring/hand.gdshader"), "Missing painted ring shader")
	for key in art:
		_check(art[key] != null and left.get_shader_parameter(key) == art[key], "Lost " + key)
	for key in [&"bare_sheet", &"bare_cupped", &"bare_detail", &"bare_cupped_detail"]:
		_check(left.get_shader_parameter(key) is Texture2D, "Missing " + key)
	_check(not left.get_shader_parameter(&"wardrobe") and not left.get_shader_parameter(&"fitted_band"), "Extra fitting mode")
	_check_set(false, true, 0)
	_check_lights()

	_key(KEY_E)
	_check_set(false, false, 0)
	_key(KEY_K)
	_check_set(true, false, 0)
	_key(KEY_E)
	_check_set(true, false, 0)
	_key(KEY_K)
	_check_set(false, false, 0)
	_key(KEY_E)
	_check_set(false, true, 0)
	var classic: bool = left.get_shader_parameter(&"classic")
	_key(KEY_V)
	await _frames(2)
	_check(left.get_shader_parameter(&"classic") != classic and right.get_shader_parameter(&"classic") != classic, "Retro switch")

	hero.trigger(2, true)
	hero.trigger(2, false)
	await _frames(3)
	_check_set(false, true, 1)
	_key(KEY_K)
	_check_set(true, true, 1)
	await _frames(3)
	_check_set(true, true, 2)
	_check(left.get_shader_parameter(&"heat") > 0.0, "Witchfire heat")
	var point: Vector2 = hands.get_launch_position(&"witchfire")
	_key(KEY_K)
	_check_set(false, true, 2)
	_check(hands.get_launch_position(&"witchfire") == point, "Launch moved on comparison")
	await _frames(19)
	_check(shots == [&"witchfire"] and left.get_shader_parameter(&"pose") == 0, "Witchfire launch")
	hero.trigger(1, true)
	hero.trigger(1, false)
	await _frames(7)
	_check(right.get_shader_parameter(&"pose") == 2 and left.get_shader_parameter(&"pose") == 0, "Independent right hand")
	await _frames(18)
	_check(shots == [&"witchfire", &"void"], "Void launch")

	# Start Channel in the full set with the single emerald unequipped.
	_key(KEY_E)
	_key(KEY_K)
	_check_set(true, false, 0)
	hero.trigger(1, true)
	hero.trigger(2, true)
	_check_set(true, false, 3)
	await _frames(15)
	var charge: float = hero.charge
	var time: float = hands.left.player.current_animation_position
	point = hands.get_launch_position(&"combined")
	_key(KEY_K)
	_check_set(false, false, 3)
	_key(KEY_K)
	_check_set(true, false, 3)
	_key(KEY_E)
	_check_set(true, false, 3)
	_check(charge == hero.charge and time == hands.left.player.current_animation_position, "Charge restarted")
	_check(point == hands.get_launch_position(&"combined"), "Combined launch moved")
	await _frames(40)
	_check_set(true, false, 3)
	_check(right.get_shader_parameter(&"pose") == 3 and hero.charge >= 0.99, "Held Channel")
	_check_lights()
	hero.trigger(1, false)
	hero.trigger(2, false)
	_check_set(true, false, 3)
	await _frames(6)
	_check_set(true, false, 2)
	_check(shots.size() == 2, "Combined release fired too soon")
	await _frames(1)
	_check(shots == [&"witchfire", &"void", &"combined"] and powers.back() >= 0.99, "Full release")
	await _frames(20)
	_check_set(true, false, 0)
	_key(KEY_K)
	_check_set(false, false, 0)

	# A quick release may enter Channel and leave it within a few ticks.
	_key(KEY_E)
	hero.trigger(1, true)
	hero.trigger(2, true)
	await _frames(6)
	_check_set(false, true, 3)
	_key(KEY_K)
	_check_set(true, true, 3)
	charge = hero.charge
	hero.trigger(2, false)
	hero.trigger(1, false)
	await _frames(7)
	_check_set(true, true, 2)
	_check(shots.size() == 4 and shots.back() == &"combined" and is_equal_approx(powers.back(), charge), "Early release")
	await _frames(85)
	_check_set(true, true, 0)
	_check(shots.size() == 4, "Duplicate shot")
	_check(hands.ink[1] == right and right.shader == original, "Right shader changed")
	_check(not trial.hint.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "HUD or pointer")
	game.queue_free()
	# Let the real-time audio mixer finish after fast headless ticks.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Painted casts. Launches ", shots, ". Errors ", errors)
	quit(1 if errors else 0)
