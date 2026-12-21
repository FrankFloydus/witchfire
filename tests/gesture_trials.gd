extends SceneTree
## F6 reference gestures. Optional --reel records clean motion, then Live.
const TRIALS := [
	[KEY_U, "alt_cast", "left", 395],
	[KEY_I, "alt_cast", "right", 395],
	[KEY_8, "double_crush", "both", 450],
	[KEY_9, "stretch", "both", 522],
]
const OUT := "res://proof/gestures/"
var game
var errors := 0
var shots := []
var pictures := false
var reel := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--test-no-mouse-capture" not in args:
		quit(3)
		return
	pictures = DisplayServer.get_name() != "headless"
	reel = pictures and "--reel" in args
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _tap(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	if code == KEY_Z:
		game._input(event)
		return
	_check(game.atelier.shortcut(event), "Unhandled " + event.as_text())
	event.pressed = false
	_check(game.atelier.shortcut(event), "Unhandled release")

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame

func _pose(clip, id: String, side: String, at: float) -> void:
	var hand: Dictionary = clip.hand(side, at)
	match id:
		"alt_cast":
			var top: Dictionary = clip.hand(side, .462)
			_check(hand.pose == "turn_palm" and top.pose == "turn_palm", "Early turnover")
			_check(hand.matrix[5] - top.matrix[5] > 90. and clip.hand(side, .627).bones.get("Flex", 0.) > .5, "Lost underhand arc")
		"double_crush":
			_check(clip.hand(side, .24).pose == "grasp_curl" and clip.hand(side, .36).pose == "grasp_curl", "Double Crush grip")
			for key in clip.frames:
				_check(key.hands[0].pose != "channel" and key.hands[1].pose != "channel", "Double Crush sign")
			_check(hand.pose == "grasp_crush" and clip.hand(side, at - .01).pose == "grasp_squeeze", "Early fist")
		"stretch":
			for frame in clip.frames:
				var basis: Array = frame.hands[0].matrix
				_check(absf(Vector2(basis[0], basis[1]).length() - .862) < .035, "Stretch scale drift")
			var dx: float = hand.matrix[4] - clip.hand(side, clip.marks.Thrust).matrix[4]
			_check(hand.pose == "grasp_crush" and dx * (1 if side == "right" else -1) > 250., "Missing tear")

func _wide(atelier) -> void:
	# Check the actual placement, including the ultrawide transition between
	# shoulder-relative idle and a sign at the center. Sample between keys.
	var paint = atelier.paint
	var old_size: Vector2 = paint.size
	var name := "double_crush"
	var spell = atelier.playback.catalog.get_spell(name)
	var clip = atelier.playback._clip_for("both", spell)
	for ms in [215, 357, 450]:
		for viewport in [Vector2(1280,720), Vector2(1720,720), Vector2(2560,720), Vector2(1280,960)]:
			paint.size = viewport
			for side in ["left", "right"]:
				var hand = clip.hand(side, ms / 1000.)
				var sprite = paint.get_node(side.capitalize())
				paint.show_hand(hand, true)
				var expected: float = hand.matrix[4] + (viewport.x - 1280.) / 2.
				_check(absf(sprite.position.x - expected) < .1, "Widescreen split " + name)
	paint.size = old_size

func _take(trial: Array, live: bool) -> void:
	var id: String = trial[1]
	var side: String = trial[2]
	var at: float = trial[3] / 1000.
	var marker := "Cast" if side != "both" else "Impact"
	var motion = game.atelier.playback
	shots.clear()
	_tap(trial[0])
	var take = motion.current(side)
	if not take or take.kind != id:
		_check(false, "Missing " + id + side)
		return
	_check(is_equal_approx(take.clip.marks[marker], at), "Wrong marker " + id)
	for wrist in (["left", "right"] if side == "both" else [side]):
		_pose(take.clip, id, wrist, at)
	if side != "both":
		_check(not motion.active("right" if side == "left" else "left"), "Moved other wrist")
	var frames := ceili(at * 60.)
	for i in range(1, 84):
		await physics_frame
		if pictures and i in [frames - 5, frames + 1, frames + 8, frames + 17]:
			await RenderingServer.frame_post_draw
			var path := OUT + ("%s-%s-%s-%02d.png" % ["live" if live else "native", id, side, i])
			_check(root.get_texture().get_image().save_png(path) == OK, "Save " + path)
	_check(not motion.active(side) and not motion.held(side), "Did not return " + id)
	_check(shots.size() == int(live), "Launch count " + id)
	if live and shots.size() == 1:
		var ctx = shots[0]
		_check(ctx.spell_id == id and ctx.side == side and ctx.marker == marker and absf(ctx.age - at) < .017, "Wrong launch " + id)

func _run() -> void:
	var saved: Dictionary = preload("res://data/tuning/TUN_Game.json").data.duplicate(true)
	saved.video.retro = false
	set_meta(&"witchfire_tuning_cache", saved)
	game = preload("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	if pictures:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await _ticks(16)
	var atelier = game.atelier
	var unused := InputEventKey.new()
	unused.keycode = KEY_0
	unused.pressed = true
	_check(atelier.trial_action(unused) == null, "0 must stay free in Training")
	if not reel:
		_wide(atelier)
	atelier.playback.configure_casting({"mode":"independent", "left_speed":1., "right_speed":1.})
	atelier.casts.executed.connect(func(ctx):
		if ctx.action == "projectile":
			shots.append(ctx))
	_tap(KEY_Z)
	atelier.paint.set_equipment("none", {}, {})
	for trial in TRIALS:
		await _take(trial, false)
	_tap(KEY_Z)
	if not reel:
		_tap(KEY_U)
		_tap(KEY_I)
		_tap(KEY_Z)
		await _ticks(62)
		for side in ["left", "right"]:
			var take = atelier.playback.current(side)
			_check(take and take.kind == "alt_cast" and absf(take.speed - .4) < .001, "Slow isolated throw")
		await _ticks(92)
		_check(shots.is_empty(), "Preview fired")
	_tap(KEY_Z)
	game.display.retro = true
	game.display.post.set_shader_parameter("retro", true)
	atelier.paint.set_retro(true)
	atelier.toggle_jewelry()
	atelier.paint.set_equipment("ragged", atelier.jewelry("left"), atelier.jewelry("right"))
	await _ticks(15)
	_check(not game.cast_meter.get_global_rect().intersects(game.get_node("HUD/GestureTrial").get_global_rect()),
		"DPS meter covers a shortcut")
	for trial in TRIALS:
		await _take(trial, true)
	if not reel:
		shots.clear()
		for code in [KEY_U, KEY_8, KEY_9]:
			_tap(code)
			await _ticks(6)
			game.request(&"settings")
			game.request(&"settings")
			await _ticks(35)
			_check(shots.is_empty(), "Interrupted cast fired")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Mouse capture")
	game.get_node("Stage/Witch/Audio/Drone").stop()
	game.queue_free()
	for i in 10:
		await process_frame
		OS.delay_msec(10)
	print("Gesture trial errors ", errors)
	quit(1 if errors else 0)
