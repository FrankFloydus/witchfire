extends SceneTree
## Verify the requested pointer mode without touching the desktop cursor.
class Session extends "res://game/environments/catacombs/play.gd":
	var wanted := false
	func _set_capture(capture: bool) -> void:
		wanted = capture

var game
var failures := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _state(captured: bool, label: String) -> void:
	_check(game.wanted == captured and paused != captured, label)
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Desktop pointer changed")

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)

func _run() -> void:
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	game = load(main).instantiate()
	game.set_script(Session)
	root.add_child(game)
	current_scene = game
	await process_frame
	_state(true, "Startup")
	_check(game.atelier.left_spell == "cast" and game.atelier.right_spell == "cast", "Both Quick Cast")
	_check(not InputMap.has_action("mouselook"), "Middle drag binding")
	for key in [KEY_R, KEY_M, KEY_TAB, KEY_K, KEY_ESCAPE, KEY_F]:
		_key(key)
		_state(false, "Open " + str(key))
		_key(key)
		_state(true, "Close " + str(key))
	_key(KEY_ESCAPE)
	_key(KEY_R)
	_key(KEY_ESCAPE)
	_state(false, "Keep explicitly released cursor")
	_key(KEY_ESCAPE)
	_state(true, "Resume")
	_key(KEY_K)
	await process_frame
	var tile := root.gui_get_focus_owner()
	_key(KEY_RIGHT)
	await process_frame
	_check(tile != null and tile != root.gui_get_focus_owner() and game.sights.choosing, "Crosshair navigation")
	_key(KEY_ESCAPE)
	_state(true, "Return from sights")
	var hero = game.player
	var yaw: float = hero.rotation.y
	for button in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = true
		event.position = root.get_visible_rect().size * .5
		root.push_input(event)
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(90, 15)
	root.push_input(motion)
	_key(KEY_C)
	await physics_frame
	_check(hero.rotation.y == yaw and not hero.awake, "Visible pointer aimed or cast")
	hero.awakened.disconnect(game._start)
	hero.trigger(1, true)
	hero.trigger(2, true)
	var wrists = game.atelier.playback
	_check(wrists.held("left") and wrists.held("right") and not wrists.held("both"), "Mouse wrists linked")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_state(false, "Lost focus")
	_check(not wrists.held("left") and not wrists.held("right") and hero.eye.current, "Stuck hold")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_state(true, "Regained focus")
	game._finish(false)
	_state(false, "Defeat")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Play input. Errors ", failures)
	quit(1 if failures else 0)
