extends SceneTree
## F6 rendered trial and headless checks use the same live casts and camera.
var game
var view
var errors := 0
var launches := 0
var last_charge := -1.
var peak := Vector3.ZERO
var low := Vector3.ZERO
var fov_min := 0.
var fov_max := 0.
var near_z := 0.
var far_z := 0.

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _reset() -> void:
	peak = Vector3.ZERO
	low = Vector3.ZERO
	fov_min = 0.
	fov_max = 0.
	near_z = 0.
	far_z = 0.

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		var m = view.motion
		peak = peak.max(m.rotation)
		low = low.min(m.rotation)
		fov_min = minf(fov_min, m.fov)
		fov_max = maxf(fov_max, m.fov)
		far_z = maxf(far_z, m.depth)
		near_z = minf(near_z, m.depth)
		_check(absf(game.player.eye.rotation.y) < .00001 and absf(game.player.eye.rotation.z) < .00001
				and is_equal_approx(game.player.eye.rotation.x, game.player._pitch), "Camera fed back into aim")

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	_check(game.atelier.shortcut(event), "Unhandled " + event.as_text())

func _quick(side: String) -> void:
	_reset()
	for wrist in ["right", "left"]:
		if side == wrist or side == "both":
			game.atelier.trigger(wrist, true)
			game.atelier.trigger(wrist, false)
	await _ticks(45)
	print(side, " yaw ", low.y, " to ", peak.y)
	if side == "right":
		_check(peak.y > .45 and low.y < -.04, "Right shoulder and return")
	elif side == "left":
		_check(low.y < -.45 and peak.y > .04, "Left shoulder and return")
	else:
		_check(maxf(-low.y, peak.y) < .01, "Matched throws should cancel yaw")
	_check(view.motion.rotation.is_zero_approx() and game.player.eye.current, "Stale impulse")

func _run() -> void:
	var settings: Dictionary = preload("res://data/tuning/TUN_Game.json").data.duplicate(true)
	settings.camera_motion = {}
	settings.casting = {"mode": "independent"}
	settings.video.retro = not "--native" in OS.get_cmdline_user_args()
	set_meta(&"witchfire_tuning_cache", settings)
	game = preload("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	view = game.camera
	game.atelier.casts.executed.connect(func(ctx):
		if ctx.action == "projectile":
			launches += 1
			last_charge = ctx.charge_fraction
			_check(ctx.direction.is_equal_approx(-game.player.eye.global_basis.z), "Direction followed animation"))
	var hero = game.player
	await _ticks(12)
	var d: Vector3 = Vector3(-9, 1.35, 9) - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))
	await physics_frame
	await _ticks(20)
	await _quick("right")
	await _quick("left")
	await _quick("both")
	_reset()
	_key(KEY_5, true)
	_key(KEY_5, false)
	await _ticks(75)
	print("push cm ", near_z, " to ", far_z, ", peak ", peak, ", fov ", fov_min, " to ", fov_max)
	_check(near_z < -2. and far_z > 3. and fov_max > 1., "No forward stroke")
	var tap_pitch := peak.x
	_reset()
	_key(KEY_6, true)
	await _ticks(85)
	_check(fov_min < -4.9 and view.current and not view.jitter.is_zero_approx(), "Hold lost tension")
	_key(KEY_6, false)
	await _ticks(80)
	print("charged cm ", near_z, " to ", far_z, ", peak ", peak, ", fov ", fov_min, " to ", fov_max)
	_check(fov_max > 2.5 and peak.x > tap_pitch and game.player.eye.current, "Charged release or recovery")
	_check(launches == 6, "Unexpected number of shots")
	if "--reel" not in OS.get_cmdline_user_args():
		await _interruptions()
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Mouse capture")
	game.get_node("Stage/Witch/Audio/Drone").stop()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Cast motion errors ", errors)
	quit(1 if errors else 0)

func _interruptions() -> void:
	# A physical impact belongs to the launch that created it. Simulate its
	# return after a long flight, outside range and after losing focus.
	var feedback := {"generation": view.motion._generation, "profile": "push", "strength": 1.}
	view.contact(game.player.eye.global_position + Vector3.RIGHT * 18., feedback)
	_check(view.motion._pulses.is_empty(), "Distant contact shook camera")
	view.contact(game.player.eye.global_position + Vector3.RIGHT * 2., feedback)
	_check(view.motion._pulses.size() == 1, "Nearby hit missed")
	view.cancel()
	view.contact(game.player.eye.global_position, feedback)
	_check(view.motion._pulses.is_empty(), "Stale contact after cancellation")
	_key(KEY_6, true)
	await _ticks(40)
	game.request(&"settings")
	_check(game.player.eye.current and view.motion.rotation.is_zero_approx(), "Menu left a camera offset")
	var page = game.controls.get_node("CameraMotion")
	page.fields.amount.value = 0.
	game.request(&"settings")
	_reset()
	_key(KEY_6, true)
	await _ticks(18)
	_key(KEY_6, false)
	await _ticks(65)
	_check(launches == 7 and peak == Vector3.ZERO and low == Vector3.ZERO and fov_min == 0.
			and fov_max == 0. and near_z == 0. and far_z == 0., "Zero global amount")
	page.fields.amount.value = 1.
	_key(KEY_6, true)
	_key(KEY_6, false)
	await _ticks(66)
	_check(is_zero_approx(last_charge) and launches == 8, "Minimum projectile power affected camera strength")
	game._cycle_gestures()
	_reset()
	_key(KEY_5, true)
	_key(KEY_5, false)
	await _ticks(68)
	_check(launches == 8 and peak == Vector3.ZERO and low == Vector3.ZERO and fov_min == fov_max, "Hands only leaked feedback")
