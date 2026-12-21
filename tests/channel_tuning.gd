extends SceneTree
## Use --fixed-fps 60 and --test-no-mouse-capture. All input stays in the viewport.
var game
var hero
var lens
var panel
var shots: Array[StringName] = []
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Mouse captured")

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)

func _mouse(at: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.global_position = at
	event.pressed = down
	root.push_input(event, true)

func _charge(down: bool) -> void:
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_mouse(root.get_visible_rect().get_center(), button, down)

func _click(control: Control) -> void:
	for down in [true, false]:
		_mouse(control.get_global_rect().get_center(), MOUSE_BUTTON_LEFT, down)

func _snap(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var filename := "res://proof/channel-%s-%d.png" % [label, root.size.x]
	_check(root.get_texture().get_image().save_png(filename) == OK, "Could not save " + filename)

func _launch(kind: StringName, origin: Vector3, aim: Vector3, _power: float) -> void:
	shots.append(kind)
	_check(aim.is_equal_approx(-hero.eye.global_basis.z), "Shake moved the shot")
	var point: Vector2 = hero.hands.get_launch_position(kind)
	_check(origin.distance_to(hero.eye.project_position(point, .78)) < .001, "Launch moved")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	game = preload("res://lab/fingers/motion/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	panel = game.controls
	lens = game.camera
	hero.awakened.disconnect(game._start)
	hero.launch.connect(_launch)
	await _wait(106)
	var eye: Camera3D = hero.eye
	var base := eye.fov
	var aim := eye.global_basis
	var retro = game.hud.get_node("Play/Settings")
	_check(eye.current and not panel.visible and not retro.visible, "Start")
	# Stretch this cast to 1.6 s. Halfway zoom must follow gameplay time.
	hero.full_charge = 1.6
	_charge(true)
	await _wait(48)
	var halfway: float = lens.fov
	_check(lens.current and absf(halfway - (base - 2.5)) < .10, "Half charge " + str(halfway))
	var power: float = hero.charge
	_key(KEY_R)
	_charge(false)
	await _wait(3)
	_check(game.previewing and panel.visible and not paused and hero.charge > power, "Charge lost on R")
	await _wait(56)
	_check(lens.current and is_equal_approx(lens.fov, base - 5.) and hero.charge == 1., "Full FoV")
	await _snap("camera")
	var travel := 0.
	for i in 65:
		var old: Vector3 = lens.jitter
		await _wait(1)
		travel += old.distance_to(lens.jitter)
		_check(eye.global_basis.is_equal_approx(aim) and eye.fov == base, "Shake reached aim")
	_check(travel > .03 and shots.is_empty(), "Hold stopped or fired")
	print("Lens ", base, " -> ", halfway, " -> ", lens.fov, ". Hold travel ", travel)
	_click(panel.get_node("Tabs/Retro"))
	await _wait(3)
	_check(retro.visible and not panel.get_node("Channel").visible, "Retro page")
	if game.display.retro:
		_key(KEY_V)
	_click(retro.get_node("Fine"))
	await _wait(4)
	_check(game.display.retro and game.display.post.get_shader_parameter("pixels") == 2, "Retro preset")
	_check(not paused and game.previewing and hero._charging, "Retro froze or dropped preview")
	await _snap("retro")
	_click(panel.get_node("Tabs/Camera"))
	var fields: Dictionary = panel.fields
	# Start a real slider drag, leave the panel, then release over the world.
	var start: Vector2 = fields.fov_pull.get_global_rect().get_center()
	_mouse(start, MOUSE_BUTTON_LEFT, true)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = root.get_visible_rect().get_center()
	drag.global_position = drag.position
	drag.relative = drag.position - start
	root.push_input(drag, true)
	_mouse(drag.position, MOUSE_BUTTON_LEFT, false)
	await _wait(3)
	_check(fields.fov_pull.value == 0. and lens.fov == base, "Slider lost drag")
	_check(game.previewing and hero._charging and shots.is_empty(), "Drag triggered a cast")
	fields.fov_pull.value = 11.
	fields.shake.value = 0.
	fields.shake_rate.value = 19.
	fields.finger_noise.value = 1.
	fields.finger_speed.value = 2.
	var position: float = game.trial.left._hold_time
	await _wait(3)
	_check(is_equal_approx(lens.fov, base - 11.) and lens.jitter == Vector3.ZERO, "Live zoom or shake")
	_check(lens.shake_rate == 19. and game.trial.left.finger_noise == 1. and game.trial.right.finger_speed == 2., "Slider routing")
	_check(absf(game.trial.left._hold_time - position - .1) < .001, "Rate jumped grip phase")
	fields.fov_pull.value = 0.
	await _wait(2)
	_check(eye.current, "Camera did not turn off")
	_click(panel.get_node("Channel/Reset"))
	await _wait(3)
	_check(lens.current and lens.shake == .26 and lens.shake_rate == 11. and lens.fov_pull == 5., "Camera reset")
	_check(game.trial.right.finger_noise == .6 and game.trial.left.finger_speed == 1.65, "Finger reset")
	var preview_button: Button = panel.get_node("Tabs/Preview")
	_click(preview_button)
	await _wait(3)
	var before_recast: float = lens.fov
	_click(preview_button)
	await _wait(1)
	_check(lens.current and lens.fov < before_recast + .5, "FoV jumped on rapid recast")
	_click(panel.get_node("Tabs/Close"))
	await _wait(17)
	_check(eye.current and not hero._charging and not panel.visible and shots.is_empty(), "Preview fired")
	# A fresh charge started by the UI has no attack even if clicked in the world.
	_key(KEY_R)
	_click(panel.get_node("Tabs/Preview"))
	var start_at: Vector3 = hero.global_position
	Input.action_press("walk_up")
	await _wait(11)
	Input.action_release("walk_up")
	_check(panel.visible and hero.global_position.distance_to(start_at) > .3, "Panel blocked movement")
	await _wait(24)
	_charge(true)
	_charge(false)
	_check(hero._charging and game.previewing and hero._buttons == 0, "Manual preview")
	_key(KEY_ESCAPE)
	await _wait(3)
	_check(not game.previewing and not panel.visible and eye.current and shots.is_empty(), "Esc cancel")
	hero.full_charge = .83
	_charge(true)
	await _wait(76)
	_charge(false)
	await _wait(4)
	_check(lens.current and lens.fov > base - 5. and lens.fov < base, "No eased recovery")
	await _wait(32)
	_check(eye.current and lens.jitter == Vector3.ZERO and shots == [&"combined"], "Normal release")
	_key(KEY_R)
	_click(panel.get_node("Tabs/Preview"))
	await _wait(23)
	game.request(&"map")
	_check(paused and eye.current and not game.previewing and not panel.visible, "Map cancel")
	game.request(&"map")
	_key(KEY_R)
	_click(panel.get_node("Tabs/Preview"))
	await _wait(20)
	fields.shake_rate.value = 16.
	fields.finger_speed.value = 1.25
	hero.take_hit(hero.hp, Vector3.ZERO)
	_check(game.ended and paused and not game.previewing and not panel.visible and eye.current, "Defeat during preview")
	for action in [&"retry", &"new"]:
		game.request(action)
		await _wait(10)
		game = current_scene
		_check(not paused and not game.panel and not game.previewing and game.player.eye.current, "Stuck preview on reload")
		_check(game.camera.shake_rate == 16. and game.trial.left.finger_speed == 1.25, "Tuning lost on reload")
		_check(game.controls.fields.finger_speed.value == 1.25 and game.display.post.get_shader_parameter("pixels") == 2, "HUD preference lost")
	game.queue_free()
	# Give the dummy audio driver time to release the defeat and cast streams.
	for frame in 15:
		await process_frame
		OS.delay_msec(10)
	print("Channel tuning. Launches ", shots, ". Errors ", failures)
	quit(1 if failures else 0)
