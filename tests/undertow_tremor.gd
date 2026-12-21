extends "res://tests/grasp.gd"
## Fixed 60 Hz. Follow the actual visible painting across three complete
## hold loops. Keep the aim fixed while the rendered lens and wrist move.
const TRIAL := preload("res://lab/fingers/undertow/play.tscn")

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	for left in [false, true]:
		game = TRIAL.instantiate()
		root.add_child(game)
		current_scene = game
		hero = game.player
		grab = game.grasp
		hero.awakened.disconnect(game._start)
		game.hud.set_aiming(true)
		if game.display.retro == left:
			game.request("retro")
		if game.left_grasp != left:
			game.swap_casts()
		warden = game.dungeon.get_node("Entrance/Warden")
		var aim: Vector3 = warden.get_node("Chest").global_position - hero.eye.global_position
		hero._turn(Vector2(hero.rotation.y - atan2(-aim.x, -aim.z), hero._pitch - atan2(aim.y, Vector2(aim.x, aim.z).length())))
		await _measure(left)
		game.queue_free()
		await process_frame
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Undertow tremor errors ", errors)
	quit(1 if errors else 0)

func _measure(left: bool) -> void:
	var video := "--video" in OS.get_cmdline_user_args()
	var bit := 2 if left else 1
	var cel: Sprite2D = grab.cels
	var previous := Vector2.ZERO
	var dy := 0.
	var reversals := 0
	var max_step := 0.
	var low := INF
	var high := -INF
	var wraps := 0
	var impact := -1
	var lens_travel := 0.
	var aim: Basis
	var last_jitter := Vector3.ZERO
	var base: float = hero.eye.fov
	for tick in 360:
		match tick:
			24: hero.trigger(bit, true)
			300: hero.trigger(bit, false)
		var before: float = grab.elapsed
		await process_frame
		_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
		if tick >= 56 and tick < 300:
			_check(grab.holding and grab.captive.target == warden, "Lost sustained lift")
			if tick == 56:
				aim = hero.eye.global_basis
			_check(aim.is_equal_approx(hero.eye.global_basis) and hero.eye.fov == base, "Hold moved the aiming ray")
			_check(game.camera.current and is_equal_approx(game.camera.fov, base - 3.), "Lost zoom during hold")
			var jitter: Vector3 = game.camera.jitter
			_check(not jitter.is_zero_approx() and jitter.length() < deg_to_rad(.24), "Missing or excessive grip shake")
			lens_travel += last_jitter.distance_to(jitter)
			last_jitter = jitter
			if grab.elapsed < before:
				wraps += 1
			if tick < 272:
				var pos := cel.position
				if tick > 56:
					max_step = maxf(max_step, pos.distance_to(previous))
					var step := pos.y - previous.y
					if step * dy < 0.:
						reversals += 1
					dy = step
				previous = pos
				low = minf(low, pos.y)
				high = maxf(high, pos.y)
				var fingers: Vector2 = cel.material.get_shader_parameter("strain")
				_check(not fingers.is_zero_approx(), "Fingertip strain missing")
			elif not video:
				if tick == 272:
					game.change_value(&"finger_noise", 0.)
				if tick > 273 and tick < 282:
					_check(cel.position.is_zero_approx() and is_zero_approx(cel.rotation), "Live zero kept tremor")
				if tick == 282:
					game.change_value(&"finger_noise", .60)
				if tick > 283:
					_check(not cel.position.is_zero_approx(), "Grip did not resume")
		if game.kills and impact < 0:
			impact = tick
			_check(cel.frame == 3 and cel.position.is_zero_approx() and is_zero_approx(cel.rotation), "Unsteady fist at Crush")
	_check(lens_travel > .08 and hero.eye.current and game.camera.jitter.is_zero_approx(), "Stalled lens or stale recovery")
	_check(wraps >= 3 and reversals >= 28 and high - low > 4., "Slow sway or frozen tremor")
	_check(max_step < 6., "Tremor jumped during hold")
	_check(impact >= 0 and game.kills == 1 and not grab.active, "Failed execution or recovery")
	print("Left ", left, " wraps ", wraps, " reversals ", reversals, " range ", high-low, " max step ", max_step, " impact ", impact, " lens travel ", lens_travel)
