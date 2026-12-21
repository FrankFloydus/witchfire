extends SceneTree
## Capture the real paired gestures in Training Ground's Hands only mode.
## Save only current footage. Keep the pre-change baseline untouched.
const Motion := preload("res://game/characters/witch/atelier/wrist_motion.gd")
const OFFSETS_MS := [0, 40, 70, 100, 130, 170, 240, 340, 450, 600]
const OUTPUT := "res://proof/drive/after/"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--test-no-mouse-capture" not in args or DisplayServer.get_name() == "headless":
		quit(3)
		return
	if "--before" in args:
		push_error("The original reference is archived. Omit --before for current playback.")
		quit(3)
		return
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	set_meta(&"witchfire_tuning_cache", preload("res://data/tuning/TUN_Game.json").data.duplicate(true))
	var game = preload("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.get_node("Stage/Witch/Audio/Drone").stop()
	for i in 12:
		await physics_frame
	game._cycle_gestures()
	var atelier = game.atelier
	atelier.set_physics_process(false)
	for retro in [false, true]:
		game.display.retro = retro
		game.display.post.set_shader_parameter("retro", retro)
		atelier.paint.set_retro(retro)
		for equipped in [true, false]:
			atelier.toggle_jewelry()
			if not equipped:
				atelier.paint.set_equipment("none", {}, {})
			var prefix := "%s%s-%s-" % [OUTPUT, "retro" if retro else "native", "gear" if equipped else "bare"]
			for slot in [6, 5]:
				if not await _take(atelier, slot, prefix + str(slot) + "-"):
					quit(2)
					return
	game.queue_free()
	for i in 3:
		await process_frame
	print("Level Push proof ", OUTPUT)
	quit()

func _take(atelier, slot: int, prefix: String) -> bool:
	# Restart the clock so the idle wrist also matches in all eight takes.
	var motion := Motion.new()
	motion.catalog = atelier.playback.catalog
	var kind: String = atelier.paired_slots[slot - 1].id
	motion.press("both", kind)
	var take := motion.current("both")
	if not take or not take.definition.emissions.is_empty():
		push_error("Missing or active effects on slot %d" % slot)
		return false
	var marks := take.clip.marks
	var zero: float = marks.Thrust / take.speed
	print(kind, " markers ", marks, " release ", zero)
	if not await _capture(atelier.paint, motion, prefix + "start"):
		return false
	if slot == 6:
		# Release after one complete Hold cycle, not at the earlier Charged cue.
		var hold: float = marks.Hold / take.speed
		motion.advance(hold)
		if not await _capture(atelier.paint, motion, prefix + "hold"):
			return false
		motion.advance((marks.Charged - marks.Hold) / take.speed)
		if not await _capture(atelier.paint, motion, prefix + "charged"):
			return false
		motion.advance(zero - marks.Charged / take.speed)
		motion.release("both")
	else:
		# A tap continues through contraction. Align both takes to Thrust.
		motion.advance(.04)
		motion.release("both")
		motion.advance(zero - .04)
	var previous := 0
	for ms: int in OFFSETS_MS:
		motion.advance((ms - previous) / 1000.)
		previous = ms
		if not await _capture(atelier.paint, motion, prefix + "%04d" % ms):
			return false
	return true

func _capture(paint: Control, motion: Motion, path: String) -> bool:
	for side in ["left", "right"]:
		paint.show_hand(motion.sample(side), motion.active("both") != "")
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or frame.get_size() != Vector2i(1280, 720):
		push_error("Use an uncaptured 1280 × 720 window")
		return false
	return frame.save_png(path + ".png") == OK
