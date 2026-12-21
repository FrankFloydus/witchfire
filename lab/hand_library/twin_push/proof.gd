extends SceneTree
## Inspect the cast phases on the actual Training Ground hands, without effects.
const Motion := preload("res://game/characters/witch/atelier/wrist_motion.gd")
const OUT := "res://proof/twin_hands/"

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		quit(3)
		return
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	set_meta(&"witchfire_tuning_cache", preload("res://data/tuning/TUN_Game.json").data.duplicate(true))
	var game = preload("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.get_node("Stage/Witch/Audio/Drone").stop()
	for i in 12:
		await physics_frame
	var atelier = game.atelier
	atelier.set_physics_process(false)
	# Use the live definitions, with a separate motion clock and no emission listeners.
	var motion := Motion.new()
	motion.catalog = atelier.playback.catalog
	for kind in ["twin_push", "twin_charge"]:
		if not motion.valid_cast("both", kind):
			push_error("Missing or invalid gesture " + kind)
			quit(2)
			return
	for retro in [false, true]:
		game.display.retro = retro
		game.display.post.set_shader_parameter("retro", retro)
		atelier.paint.set_retro(retro)
		for equipped in [true, false]:
			atelier.toggle_jewelry()
			if not equipped:
				atelier.paint.set_equipment("none", {}, {})
			var prefix := "%s%s-%s-" % [OUT, "retro" if retro else "native", "gear" if equipped else "bare"]
			if not await _take(motion, atelier.paint, prefix, "twin_charge", 960,
					[0, 55, 70, 97, 160, 235, 350, 760, 960, 995, 1007, 1028, 1048, 1070, 1110, 1182, 1210, 1224, 1252, 1292, 1380]):
				quit(2)
				return
			if not await _take(motion, atelier.paint, prefix + "tap-", "twin_push", 40, [40, 160, 207, 228, 270, 410, 452, 580]):
				quit(2)
				return
			if not await _take(motion, atelier.paint, prefix + "cancel-", "twin_charge", 423, [423, 483, 543], true):
				quit(2)
				return
	game.queue_free()
	for i in 3:
		await process_frame
	print("Paired proof ", OUT)
	quit()

func _take(motion: Motion, paint: Control, prefix: String, kind: String, exit_ms: int, shots: Array, cancel := false) -> bool:
	motion.cancel(true)
	motion.press("both", kind)
	var previous := 0
	for ms: int in shots:
		motion.advance((ms - previous) / 1000.)
		previous = ms
		if ms == exit_ms:
			if cancel:
				motion.cancel()
			else:
				motion.release("both")
		for side in ["left", "right"]:
			paint.show_hand(motion.sample(side), motion.active("both") != "")
		await RenderingServer.frame_post_draw
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or root.get_texture().get_image().save_png(prefix + "%04d.png" % ms) != OK:
			return false
	return true
