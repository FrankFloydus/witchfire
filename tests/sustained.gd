extends SceneTree
## At 60 fps, send actual viewport clicks and let the dungeon resolve every hit.
const FIRE := MOUSE_BUTTON_RIGHT
const VOID := MOUSE_BUTTON_LEFT
var game
var hero
var warden
var flame
var bolts := 0
var zoomed_bolts := 0
var burns := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		if failures < 10:
			push_error(message)
		failures += 1

func _mouse(button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = root.get_visible_rect().get_center()
	event.global_position = event.position
	event.pressed = down
	root.push_input(event, true)

func _wait(frames: int, burning := false) -> void:
	for i in frames:
		# Compare the stream and wrist after both have sampled this frame's camera.
		await create_timer(0.).timeout
		_check(not hero.hands.plasma.get_parent().visible, "Combined orb appeared")
		_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
		if hero._buttons & 2:
			var wrist: AnimationPlayer = hero.hands.left.player
			var gate := wrist.get_animation(&"sustain/press").get_marker_time(&"Emit")
			_check(game.grip.emitting == (wrist.current_animation_position + .000001 >= gate), "Wrong Emit time")
		if burning:
			_check(game.grip.emitting and flame.jet.visible, "Interrupted jet")
			var mark: Vector2 = hero.hands.left.get_node("Wrist/ReleasePoint").global_position
			var origin: Vector3 = flame.jet.get_node("Stream").global_position
			_check(root.get_camera_3d().unproject_position(origin).distance_to(mark) < .5, "Jet left palm")

func _launch(kind: StringName, origin: Vector3, aim: Vector3, _power: float) -> void:
	bolts += 1
	_check(kind == &"void" and aim.is_equal_approx(-hero.eye.global_basis.z), "Unexpected shot or aim")
	var right = hero.hands.right
	var mark: Vector2 = right.get_node("Wrist/ReleasePoint").global_position
	var lens := root.get_camera_3d()
	var offset := lens.unproject_position(origin).distance_to(mark)
	_check(offset < .5, "Bolt missed wrist by %.2f px" % offset)
	if lens == game.camera and is_equal_approx(hero.eye.fov - lens.fov, 15.):
		zoomed_bolts += 1
	var gate: float = right.player.get_animation(&"cast").get_marker_time(&"Release")
	var elapsed: float = right.player.current_animation_position - gate
	_check(elapsed >= -.000001 and elapsed < 1. / 60., "Wrong Void release time")

func _scorched(target: Node, _at: Vector3) -> void:
	_check(target == warden and hero._buttons & 2, "Unintended flame hit")
	burns += 1

func _dual(first: MouseButton, second: MouseButton) -> void:
	var hp: int = warden.hp
	var start := Vector2i(burns, bolts)
	_mouse(first, true)
	await _wait(42)
	var solo := Vector2i(burns, bolts) - start
	_check(solo == (Vector2i(2, 0) if first == FIRE else Vector2i(0, 2)), "Single cast cadence")
	if first == FIRE:
		_check(hp - warden.hp == 2 * flame.damage, "Flame damage or overlapping rays")
	_mouse(second, true)
	await _wait(16, first == FIRE)
	var overlap := Vector2i(burns, bolts)
	await _wait(64, true)
	_check(burns >= overlap.x + 3 and bolts >= overlap.y + 3, "Dual cast stalled")
	_mouse(second, false)
	if second == FIRE:
		_check(not game.grip.emitting, "RMB release did not stop emission")
	await _wait(18, first == FIRE) # Allow an already armed Void marker to fire.
	var held := Vector2i(burns, bolts)
	await _wait(44, first == FIRE)
	if first == FIRE:
		_check(burns > held.x and bolts == held.y, "LMB release affected flame")
	else:
		_check(bolts > held.y and burns == held.x and not flame.jet.visible, "RMB release affected Void")
	_mouse(first, false)
	await _wait(34)
	var hits := Vector2i(burns, bolts) - start
	var damage: int = hits.x * flame.damage + hits.y * preload("res://spells/void.tres").damage
	_check(hp - warden.hp == damage, "Warden HP did not match hits")
	_check(not game.grip.active and not flame.jet.visible and not flame.get_node("Roar").playing, "Lingering flame")

func _cancel(preview: bool) -> void:
	_mouse(FIRE, true)
	await _wait(25)
	_mouse(VOID, true)
	await _wait(2, true)
	_check(hero.hands.right.player.release_pending, "No pending Void release to cancel")
	var hp: int = warden.hp
	var count := bolts
	var action := &"settings" if preview else &"map"
	game.request(action)
	_mouse(FIRE, false)
	_mouse(VOID, false)
	await _wait(45, preview)
	_check(game.previewing == preview and paused != preview, "Wrong preview or pause state")
	_check(flame.jet.visible == preview and hero._buttons == 0, "Held input survived cancellation")
	game.request(action)
	await _wait(40)
	_check(not game.grip.active and not flame.jet.visible and hero.eye.current, "Stuck preview or map")
	_check(hp == warden.hp and count == bolts, "Preview or pause leaked damage or a pending bolt")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	game = preload("res://lab/fingers/sustained/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	flame = game.flame
	hero.awakened.disconnect(game._start)
	hero.launch.connect(_launch)
	flame.scorched.connect(_scorched)
	warden = game.dungeon.get_node("Entrance/Warden")
	warden.hp = 100
	hero.look_at(warden.global_position)
	await _wait(30)
	_check(hero.targeting, "Warden outside line of sight")
	_mouse(FIRE, true)
	await _wait(4)
	_mouse(FIRE, false)
	await _wait(24)
	_check(not game.grip.active and bolts == 0 and warden.hp == 100, "Short tap fired")
	await _dual(FIRE, VOID)
	game.change_value(&"fov_pull", 15.)
	await _dual(VOID, FIRE)
	_check(zoomed_bolts > 0, "No Void release at maximum zoom")
	await _cancel(true)
	await _cancel(false)
	# The vestibule's left wall separates the eye and palm from the same target.
	warden.global_position = hero.global_position + Vector3.LEFT * 4.
	hero.look_at(warden.global_position)
	var hp: int = warden.hp
	_mouse(FIRE, true)
	await _wait(25)
	await _wait(36, true)
	_check(not hero.targeting and absf(flame.tip.x + 2.) < .2 and flame.normal.x > .9, "Jet missed wall")
	_check(warden.hp == hp, "Flame pierced wall")
	_mouse(FIRE, false)
	await _wait(30)
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Sustained. Burns ", burns, ", bolts ", bolts, ", at maximum zoom ", zoomed_bolts, ". Errors ", failures)
	quit(1 if failures else 0)
