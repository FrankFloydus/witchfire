extends SceneTree
## Run at --fixed-fps 60 with -- --test-no-mouse-capture.

var errors := 0
var shots: Array[StringName] = []
var trial
var left: ShaderMaterial
var right: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _layers(held_rest = null) -> void:
	for hand in [trial.left, trial.right]:
		var ink := left if hand == trial.left else right
		var idle: bool = hand.player.assigned_animation == &"idle" and ink.get_shader_parameter(&"pose") == 0
		var skinned: bool = (idle or held_rest == hand) and trial.mode != 0
		_check(hand.skin.is_visible_in_tree() == skinned, "Wrong idle layer")
		_check(hand.paint.is_visible_in_tree() != skinned, "Missing or doubled painting")
		_check(hand.skin.paint.material == ink and hand.paint.material == ink, "Detached material")


func _frames(count: int) -> void:
	for i in count:
		await process_frame
		_layers()


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)
	_layers()


func _single(hero, hand, other, button: int) -> void:
	# Sample the first frame in two 120 Hz steps to catch a snap before Clasp.
	var ink: ShaderMaterial = hand.paint.material
	var index: Bone2D = hand.skin.get_node("Flex/Skeleton2D/Palm/Index")
	var flex: AnimationPlayer = hand.skin.player
	var other_flex: AnimationPlayer = other.skin.player
	var other_phase := other_flex.current_animation_position
	var phase := flex.current_animation_position
	var curled := index.rotation
	_check(absf(curled) > 0.05, "Expected a curled finger at launch")
	hero.trigger(button, true)
	hero.trigger(button, false)
	for step in 2:
		_layers(hand)
		_check(ink.get_shader_parameter(&"pose") == 0, "Rest key during windup")
		_check(index.rotation == curled and flex.current_animation_position == phase, "Lost the last idle bend")
		hand.player.advance(1.0 / 120.0)
	_layers()
	_check(hand.paint.visible and ink.get_shader_parameter(&"pose") == 1, "Clasp handoff")
	await _frames(6)
	_check(ink.get_shader_parameter(&"pose") == 2 and other.skin.visible, "Independent Push")
	await _frames(10)
	hand.player.seek(0.296, true, true)
	_layers()
	_check(hand.paint.visible and ink.get_shader_parameter(&"pose") == 0, "Rest key during cast recovery")
	await _frames(3)
	_check(hand.skin.visible and flex.current_animation_position < 0.06, "Single cast recovery")
	var expected := fposmod(other_phase + 19.0 / 60.0, other_flex.current_animation_length)
	_check(is_equal_approx(other_flex.current_animation_position, expected), "Other hand paused or restarted")


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	var game := preload("res://lab/fingers/idle/play.tscn").instantiate()
	var hands := game.get_node("Stage/Witch/Foreground/Hands")
	left = hands.get_node("Frame/Rig/LeftHand/Wrist/Paint").material
	right = hands.get_node("Frame/Rig/RightHand/Wrist/Paint").material
	var original := right.shader
	var violet: Vector3 = right.get_shader_parameter(&"tint")
	root.add_child(game)
	current_scene = game
	trial = game.get_node("IdleTrial")
	var left_flex: AnimationPlayer = trial.left.skin.player
	var right_flex: AnimationPlayer = trial.right.skin.player
	var left_index: Bone2D = trial.left.skin.get_node("Flex/Skeleton2D/Palm/Index")
	var right_index: Bone2D = trial.right.skin.get_node("Flex/Skeleton2D/Palm/Index")
	var casts := game.get_node("CastTrial")
	var hero = game.player
	# Freeze enemies only in this test. All launches still go to the spellbook.
	_check(hero.awakened.is_connected(game._start), "Combat disabled")
	hero.awakened.disconnect(game._start)
	hands.fired.connect(func(kind): shots.append(kind))
	await _frames(105)
	_check(trial.left.skin.get_parent() == hands.left.get_node("Wrist"), "Detached left wrist")
	_check(trial.right.skin.get_parent() == hands.right.get_node("Wrist"), "Detached right wrist")
	_check(trial.left.skin.position == Vector2(-175, -275), "Left Rest atlas origin")
	_check(trial.right.skin.position == Vector2(-337, -275) and trial.right.skin.scale == Vector2.ONE, "Right Rest atlas orientation")
	_check(left == hands.ink[0] and left == casts.ink, "Lost gameplay material")
	_check(left.get_shader_parameter(&"painted_set") and not casts.enabled, "Expected full set")
	_check(trial.mode == 2 and left_flex.assigned_animation == &"expressive" and right_flex.assigned_animation == &"expressive", "Default idle motion")
	_check(is_equal_approx(left_flex.current_animation_length, 6.0) and is_equal_approx(right_flex.current_animation_length, 7.37), "Independent gesture lengths")
	var phase := left_flex.current_animation_position
	var curled := left_index.rotation
	_check(absf(curled) > 0.05 and absf(right_index.rotation) < 0.02, "Right index mirrored the first left curl")
	for cycle in 2:
		await _frames(360)
		_check(is_equal_approx(left_flex.current_animation_position, phase), "Left gesture followed the shorter wrist loop")
		var expected := fposmod(phase + 6.0 * (cycle + 1), 7.37)
		_check(is_equal_approx(right_flex.current_animation_position, expected), "Right gesture restarted with left")
	_key(KEY_1)
	_check(trial.mode == 0 and casts.hint.text.contains("Original"), "Original toggle")
	_key(KEY_2)
	_check(trial.mode == 1 and left_flex.assigned_animation == &"subtle" and right_flex.assigned_animation == &"subtle", "Subtle toggle")
	_check(absf(left_index.rotation) > 0.0 and absf(left_index.rotation) < absf(curled), "Subtle index amplitude")
	_key(KEY_3)
	_check(trial.mode == 2 and casts.hint.text.contains("Expressive"), "Expressive toggle")
	_key(KEY_K)
	_key(KEY_E)
	_check(casts.enabled and not left.get_shader_parameter(&"equipped"), "Single emerald toggle")
	_key(KEY_K)
	_check(left.get_shader_parameter(&"painted_set"), "Full set toggle")
	var retro: bool = left.get_shader_parameter(&"classic")
	_key(KEY_V)
	await _frames(2)
	_check(left.get_shader_parameter(&"classic") != retro and right.get_shader_parameter(&"classic") != retro, "Retro switch")

	await _single(hero, trial.left, trial.right, 2)
	# Cross the second right loop and fire Void at the next index curl.
	await _frames(roundi((7.37 + 3.15 - right_flex.current_animation_position) * 60.0))
	_check(absf(right_flex.current_animation_position - 3.15) < 0.01, "Right loop drift")
	_check(absf(left_index.rotation) < 0.02 and absf(right_index.rotation) > 0.05, "Left index mirrored the right curl")
	await _single(hero, trial.right, trial.left, 1)

	hero.trigger(1, true)
	hero.trigger(2, true)
	await _frames(55)
	_check(left.get_shader_parameter(&"pose") == 3 and right.get_shader_parameter(&"pose") == 3 and hero.charge >= 0.99, "Held Channel")
	var origin: Vector2 = hands.get_launch_position(&"combined")
	_key(KEY_1)
	_key(KEY_2)
	_check(not trial.left.skin.visible and not trial.right.skin.visible and hands.get_launch_position(&"combined") == origin, "Changed Channel")
	hero.trigger(2, false)
	hero.trigger(1, false)
	await _frames(18)
	for hand in [trial.left, trial.right]:
		_check(hand.paint.visible and hand.paint.material.get_shader_parameter(&"pose") == 0, "Rest key during release")
	await _frames(6)
	for flex in [left_flex, right_flex]:
		_check(flex.assigned_animation == &"subtle" and flex.current_animation_position < 0.08, "Charge recovery")
	hero.trigger(1, true)
	hero.trigger(2, true)
	await _frames(7)
	game.request(&"map")
	_layers()
	_check(paused and trial.left.skin.visible and trial.right.skin.visible, "Cancel to Rest")
	await _frames(5)
	for flex in [left_flex, right_flex]:
		_check(is_zero_approx(flex.current_animation_position), "Gesture left neutral during pause")
	game.request(&"map")
	await _frames(90)
	_check(shots == [&"witchfire", &"void", &"combined"], "Wrong release sequence")
	_check(hands.ink[1] == right and right.shader == original and right.get_shader_parameter(&"tint") == violet, "Right painting changed")
	_check(not casts.hint.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Hint or pointer")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Idle play. Launches ", shots, ". Errors ", errors)
	quit(1 if errors else 0)
