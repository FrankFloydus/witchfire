extends SceneTree
## Deterministic side-by-side clip tests. Add --video after the no-capture
## argument for a normal-speed and quarter-speed review at 60 fps.
var bench
var failures := 0
var frame := 0
const OUT := "res://proof/cast-frames/"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	bench._input(event)

func _assert_frame(clip: StringName, t: float, pose: int) -> void:
	bench.seek(t)
	var source = bench.original
	var replica = bench.trial
	var cel := roundi(t * bench.sprites.FPS)
	check(source.hands.ink[0].get_shader_parameter(&"pose") == pose, "Wrong painted pose at %f" % t)
	check(bench.sprites.clip == clip and bench.sprites.frame == cel, "Wrong bake at %f" % t)
	var src := source.wrist.global_transform as Transform2D
	var dst := bench.sprites.global_transform as Transform2D
	src.origin.x += 624.0
	check(src.is_equal_approx(dst), "Wrist drift at %f" % t)
	check(source.spark.visible == replica.spark.visible, "Unsynchronised release")
	check(source.orb.visible == replica.orb.visible, "Unsynchronised charge")
	check(bench.sprites.get_node("Emerald").visible, "Unexpected missing ring")
	check(source.wrist.get_node("Paint").visible and not replica.wrist.get_node("Paint").visible, "Double hand")
	check(bench.original.other.visible and bench.trial.other.visible, "Lost off-hand")

func _grab(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(file + ".png") == OK, "Could not capture " + file)

func _reel(dual: bool, retro: bool, slow: bool, wide: bool, fx: bool, repeats: int) -> void:
	bench.get_node("Desk/Slow").button_pressed = slow
	bench.get_node("Desk/Effects").button_pressed = fx
	bench.get_node("Desk/Retro").button_pressed = retro
	bench.get_node("Desk/Wide").button_pressed = wide
	for loop in repeats:
		bench.select(dual)
		for index in ceili(60.0 * bench.original.length / bench.speed) + 32:
			# One exact sample per frame including the lead and tail.
			bench.elapsed = (index-12) * bench.speed / 60.0
			bench._draw_pose()
			await _grab(OUT + "%04d" % frame)
			frame += 1

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	bench = load("res://lab/hand_rig/casts/compare.tscn").instantiate()
	root.add_child(bench)
	await process_frame
	check(bench.playing and not bench.combined, "Default clip")
	check(is_equal_approx(bench.original.length,.30), "Witchfire length")
	check(is_equal_approx(bench.original.release,.115), "Witchfire marker")
	for sample in [[0.,0],[.04,1],[.08,2],[.115,2],[.23,2],[.25,1],[.3,0],[.11,2],[.021,1]]:
		_assert_frame(&"Witchfire",sample[0],sample[1])
	_key(KEY_M)
	check(bench.trial.spark.visible and not bench.playing, "Release jump")
	await _grab("res://proof/cast-witchfire")
	_key(KEY_F)
	check(not bench.sleeve.fire.visible and not bench.original.spark.visible, "Extinguish")
	await _grab("res://proof/cast-push")
	_key(KEY_F)
	check(bench.sleeve.fire.visible, "Reignite paused flames")
	_key(KEY_E)
	check(not bench.sprites.get_node("Emerald").visible, "Cannot remove gem")
	_key(KEY_E)
	_key(KEY_2)
	check(bench.combined and bench.playing, "Charged selection")
	check(is_equal_approx(bench.original.length,1.18), "Charged length")
	check(is_equal_approx(bench.original.release,.945), "Charged release")
	for sample in [[.1,3],[.58,3],[.60,3],[.83,3],[.911,2],[.945,2],[1.14,0],[1.18,0],[.928,2],[.78,3]]:
		_assert_frame(&"Charged",sample[0],sample[1])
	bench.seek(bench.original.gather)
	check(bench.original.orb.visible and not bench.trial.spark.visible,"Full power")
	await _grab("res://proof/cast-channel")
	_key(KEY_V)
	await _grab("res://proof/cast-wide")
	_key(KEY_R)
	check(bench.get_node("Display").material.get_shader_parameter("retro"),"No Retro")
	await _grab("res://proof/cast-retro")
	_key(KEY_M)
	check(not bench.original.orb.visible and bench.trial.spark.visible, "Charged handoff")
	await _grab("res://proof/cast-dual")
	_key(KEY_V)
	_key(KEY_END)
	check(bench.sprites.frame == 59,"End wrapping")
	_key(KEY_LEFT)
	check(bench.sprites.frame == 58,"Backward step")
	_key(KEY_RIGHT)
	check(bench.sprites.frame == 59,"Forward step")
	_key(KEY_HOME)
	check(bench.sprites.frame == 0,"Home")
	_key(KEY_1)
	_key(KEY_S)
	check(bench.speed == .25 and not bench.combined,"Slow motion")
	_key(KEY_SPACE)
	check(not bench.playing, "Pause")
	check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().has("--video"):
		bench.set_process(false)
		DirAccess.make_dir_recursive_absolute(OUT)
		await _reel(false,false,false,false,true,2)
		await _reel(true,false,false,true,true,1)
		await _reel(false,false,true,false,false,1)
		await _reel(true,false,true,false,false,1)
		await _reel(false,true,false,false,true,2)
		await _reel(true,true,false,true,true,1)
		await _reel(true,true,true,false,true,1)
	bench.queue_free()
	await process_frame
	print("Cast comparison. Frames ",frame,", failures ",failures)
	quit(1 if failures else 0)
