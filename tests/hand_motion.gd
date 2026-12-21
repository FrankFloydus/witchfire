extends SceneTree
## Exercise the two-hand trial at --fixed-fps 60, including real locomotion.
var game
var hero
var trial
var shots: Array[StringName] = []
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		if failures < 12:
			push_error(message)
		failures += 1

func _step(count: int) -> void:
	for i in count:
		await process_frame
		for hand in [trial.left, trial.right]:
			var pose: int = hand.ink.get_shader_parameter(&"pose")
			var layers := int(hand.paint.visible) + int(hand.gait.visible) + int(hand.channel.visible)
			_check(layers == 1, "Missing or doubled artwork")
			_check(hand.channel.visible == (pose == 3 and trial.mode != 0), "Channel at wrong time")
			_check(not hand.gait.visible or pose == 0, "Rest during cast")
			_check(hand.channel.get_node("Paint").material == hand.paint.material and hand.gait.paint.material == hand.paint.material, "Light or equipment detached")
			_check(hand.get_parent() == hand.paint.get_parent(), "Detached wrist")
		_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")

func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event)

func _launch(kind: StringName, origin: Vector3, _aim: Vector3, power: float) -> void:
	shots.append(kind)
	var point: Vector2 = hero.hands.get_launch_position(kind)
	_check(origin.distance_to(hero.eye.project_position(point, .78)) < .001, "Projectile missed marker")
	if kind == &"combined":
		_check(not hero.hands.plasma.get_parent().visible, "Held orb after launch")
		_check(is_equal_approx(power, 1.) if shots.size() == 1 else power < .6, "Unexpected charge")

func _charge(down: bool) -> void:
	hero.trigger(1, down)
	hero.trigger(2, down)

func _test_charge() -> void:
	_charge(true)
	await _step(26)
	_check(trial.left.flex.assigned_animation == &"gather" and trial.left.pressure > .2, "Gather missing")
	await _step(59)
	var l = trial.left
	var r = trial.right
	_check(l.pressure > .85 and r.pressure < -.35, "Left grip and right opening")
	_check(trial.plasma.rotation > .06, "Core does not respond")
	var angle: float = l.index.rotation
	var point: Vector2 = hero.hands.get_launch_position(&"combined")
	_key(KEY_1)
	_check(l.paint.visible and r.paint.visible and trial.plasma.scale == Vector2.ONE, "Original toggle")
	_key(KEY_2)
	_check(absf(l.index.rotation / angle - .46) < .001, "Subtle intensity")
	_key(KEY_3)
	_check(is_equal_approx(l.index.rotation, angle), "Gesture restarted")
	_key(KEY_K)
	_key(KEY_E)
	_check(not l.ink.get_shader_parameter(&"equipped") and not l.ink.get_shader_parameter(&"painted_set"), "Bare hand selection")
	_key(KEY_K)
	_key(KEY_V)
	_check(l.ink.get_shader_parameter(&"painted_set") and hero.hands.get_launch_position(&"combined") == point, "Gear or marker changed")
	await _step(66)
	_check(r.pressure > .85 and r.pressure > l.pressure, "Grip never passes to right")
	# Continue the same uninterrupted hold across both movement speeds.
	Input.action_press("walk_up")
	await _step(46)
	_check(l.channel.visible and r.channel.visible and hero._pace > .5, "Channel while walking")
	Input.action_press("run")
	await _step(22)
	_check(l.channel.visible and r.channel.visible and hero._pace > .96 and shots.is_empty(), "Channel while running")
	Input.action_release("walk_up")
	Input.action_press("walk_down")
	await _step(51)
	Input.action_release("walk_down")
	Input.action_release("run")
	await _step(6)
	_check(l.flex.current_animation_position < .2 and r.flex.current_animation_position > 3.5, "Channel loops linked")
	Input.action_press("jump")
	await _step(3)
	Input.action_release("jump")
	await _step(12)
	_check(not hero.is_on_floor() and l.channel.visible and r.channel.visible, "Air pose replaced Channel")
	_charge(false)
	await _step(5)
	_check(l.paint.visible and l.ink.get_shader_parameter(&"pose") == 2, "Missing Push")
	_check(is_zero_approx(trial.plasma.rotation) and trial.plasma.scale == Vector2.ONE, "Residual core transform")
	await _step(32)
	_check(shots == [&"combined"] and l.gait.visible and r.gait.visible, "Combined release")
	await _step(20)
	_charge(true)
	await _step(13)
	_charge(false)
	await _step(31)
	_check(shots == [&"combined", &"combined"], "Early release")
	_charge(true)
	await _step(80)
	game.request(&"map")
	await _step(3)
	_check(paused and l.gait.visible and r.gait.visible and is_zero_approx(l.gait.player.current_animation_position), "Channel cancel did not settle")
	game.request(&"map")
	await _step(20)

func _locomotion() -> void:
	Input.action_press("walk_up")
	for running in [false, true]:
		if running:
			Input.action_release("walk_up")
			Input.action_press("walk_down")
			Input.action_press("run")
		await _step(22)
		var peak := 0.
		var low := INF
		var samples := 30 if running else 66
		for i in samples:
			# process_frame fires after physics and before the hand is sampled.
			var phase: float = hero._stride / TAU
			await _step(1)
			for hand in [trial.left, trial.right]:
				var player: AnimationPlayer = hand.gait.gait
				_check(player.assigned_animation == (&"run" if running else &"walk"), "Wrong stride")
				_check(is_equal_approx(player.current_animation_position, phase), "Stride drift")
			var finger: Bone2D = trial.left.gait.get_node("Flex/Skeleton2D/Palm/Index")
			peak = maxf(peak, finger.rotation)
			low = minf(low, finger.rotation)
		print("Run " if running else "Walk ", low, " .. ", peak)
		_check(peak - low > .02 and (peak > .074 if running else peak < .071), "Missing gait contrast")
	Input.action_release("walk_down")
	Input.action_release("run")
	await _step(35)
	Input.action_press("jump")
	await _step(4)
	Input.action_release("jump")
	_check(trial.left.gait.gait.assigned_animation == &"takeoff", "Lift")
	await _step(14)
	var l: Bone2D = trial.left.gait.get_node("Flex/Skeleton2D/Palm/Index")
	var r: Bone2D = trial.right.gait.get_node("Flex/Skeleton2D/Palm/Index")
	_check(trial.right.gait.gait.assigned_animation == &"airborne" and l.rotation < -.02 and r.rotation > .02, "Extension at apex")
	await _step(24)
	_check(hero.is_on_floor() and trial.left.gait.gait.assigned_animation == &"land", "Contact")
	_check(l.rotation > .07 and r.rotation < -.07, "Landing compression")
	await _step(32)
	for button in [1, 2]:
		var free = trial.left if button == 1 else trial.right
		var active = trial.right if button == 1 else trial.left
		var phase: float = free.gait.player.current_animation_position
		hero.trigger(button, true)
		hero.trigger(button, false)
		await _step(7)
		_check(free.gait.visible and active.paint.visible and free.gait.player.current_animation_position != phase, "Single cast paused other hand")
		await _step(21)
	_check(shots == [&"combined", &"combined", &"void", &"witchfire"], "Single release sequence")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	game = preload("res://lab/fingers/motion/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	trial = game.get_node("MotionTrial")
	hero.awakened.disconnect(game._start)
	hero.launch.connect(_launch)
	await _step(105)
	_check(trial.mode == 2 and trial.left.gait.visible and trial.right.gait.visible, "Expressive idle")
	# Sample the original keyed timings. channel_tuning covers the live defaults.
	game.change_value(&"finger_speed", 1.)
	game.change_value(&"finger_noise", 0.)
	await _test_charge()
	await _locomotion()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Hand motion. Launches ", shots, ". Errors ", failures)
	quit(1 if failures else 0)
