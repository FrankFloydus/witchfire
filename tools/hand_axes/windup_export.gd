extends SceneTree
## The actual Wardrobe trial, stopped before Open. Only the cast player advances.
const OUT := "res://proof/hand_axes/windup/"
const SIZE := Vector2i(1280, 720)
const TIMES := [0, 14, 15, 32, 50, 66, 75]

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless" \
			or RenderingServer.get_current_rendering_method() != "forward_plus":
		push_error("Use Forward+ at 1280x720 with -- --test-no-mouse-capture")
		quit(2)
		return
	root.unfocusable = true
	run.call_deferred()

func run() -> void:
	if root.size != SIZE or DirAccess.make_dir_recursive_absolute(OUT) != OK:
		push_error("Check output directory and 1280x720 viewport, got " + str(root.size))
		quit(2)
		return
	var game = load("res://lab/ring/wardrobe_trial.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var kit = game.get_node("Fitting")
	var light = game.get_node("Stage/Ambience")
	light.frozen_time = 0.0
	light.casting = 0.0
	game.player.get_node("Audio/Drone").stop()
	game.display.low = false
	game.display.nearest = false
	for i in 10: await process_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.get_node("Stage").process_mode = Node.PROCESS_MODE_DISABLED
	kit.process_mode = Node.PROCESS_MODE_DISABLED
	game.hud.hide()
	kit.get_node("Label").hide()
	# Also stop shader TIME on torches and mist.
	Engine.time_scale = 0.0
	var arms := [kit.rig.left, kit.rig.right]
	for arm in arms:
		arm.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for side in 2:
		arms[1 - side].rest()
		arms[side].player.start_clip(&"cast")
		for mode in ["native", "retro"]:
			game.display.retro = mode == "retro"
			game.display.refresh()
			light._process(0.0)
			for set_name in ["clean", "gear"]:
				kit.active = 255 if set_name == "gear" else 0
				kit.refresh()
				for ms in TIMES:
					var file := "%s-%s-%s-%d.png" % [["left", "right"][side], mode, set_name, ms]
					if not await capture(arms, kit, side, ms, file):
						push_error("Windup failed at " + file)
						quit(1)
						return
	game.queue_free()
	for i in 5: await process_frame
	print("Windup complete, 56 frames in ", OUT)
	quit()

func capture(arms: Array, kit, side: int, ms: int, file: String) -> bool:
	var player: AnimationPlayer = arms[side].player
	var wrist: Node2D = arms[side].get_node("Wrist")
	var ink: Array = kit.rig.ink
	var clip := player.get_animation(&"cast")
	var t := ms / 1000.0
	player.seek(t, true)
	ink[side].set_shader_parameter("heat", 0.0)
	await RenderingServer.frame_post_draw
	if kit.get_node("Label").visible or kit.game.hud.visible or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return false
	var pose: int = ink[side].get_shader_parameter("pose")
	print(file, " pose ", pose, " wrist ", wrist.global_position)
	if pose != int(ms >= 15) or ink[1 - side].get_shader_parameter("pose") != 0:
		return false
	for prop in ["position", "rotation", "scale"]:
		var track := clip.find_track(NodePath("Wrist:" + prop), Animation.TYPE_VALUE)
		if track < 0:
			return false
		var expected: Variant = clip.value_track_interpolate(track, t)
		if prop == "rotation":
			if not is_equal_approx(wrist.rotation, expected): return false
		elif not wrist.get(prop).is_equal_approx(expected):
			return false
	var image := root.get_texture().get_image()
	return image.get_size() == SIZE and image.save_png(OUT + file) == OK
