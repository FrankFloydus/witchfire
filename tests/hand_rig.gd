extends SceneTree
var scene
var issues := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		issues += 1
		push_error(label)

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := "res://proof/hand-" + name
	if name.begins_with("movie-"):
		path = "res://proof/left-frames/" + name.trim_prefix("movie-")
	check(img.save_png(path + ".png") == OK, "Could not capture " + name)

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	scene = load("res://lab/hand_rig/study.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var arm: Skeleton3D = scene.arm
	check(arm.get_bone_count()==16, "Expected wrist and 15 finger segments")
	check(arm.find_bone("Middle.01.L")>=0,"Missing middle phalanx")
	check(scene.clip.is_playing(), "Gather not playing")
	var motion = scene.clip.get_animation("Gather")
	check(motion.loop_mode==Animation.LOOP_LINEAR and is_equal_approx(motion.length,3.),"Check length and loop")
	scene.seek(0.)
	await capture("native")
	scene.get_node("Desk/Retro").button_pressed = true
	await capture("retro")
	scene.get_node("Desk/Retro").button_pressed = false
	scene.seek(43./30.)
	await capture("gather")
	scene.get_node("Desk/Clay").button_pressed = true
	await capture("clay")
	scene.spin.rotation.y = .79
	await capture("side")
	scene.get_node("Desk/Bind").button_pressed = true
	check(arm.show_rest_only and not scene.clip.is_playing(), "Cannot inspect neutral hand")
	await capture("bind")
	scene.spin.rotation.y = PI
	await capture("palm")
	scene.get_node("Desk/Clay").button_pressed = false
	check(scene.spin.rotation.is_zero_approx(), "Did not return to gallery view")
	scene.get_node("Desk/Ring").button_pressed = false
	check(not scene.ring.visible,"Cannot hide the ring")
	scene.get_node("Desk/Ring").button_pressed = true
	scene.seek(0)
	scene.get_node("Desk/Baked").button_pressed = true
	check(scene.sprites.visible and not scene.lens.visible, "Cannot switch to sprites")
	await capture("2d")
	scene.get_node("Desk/Retro").button_pressed = true
	await capture("2d-retro")
	scene.get_node("Desk/Retro").button_pressed = false
	for i in 36:
		scene.seek(float(i) / 12.)
		check(scene.sprites.get_node("Hand").frame == i and scene.sprites.get_node("Emerald").frame == i, "2D layers out of sync")
	scene.seek(scene.timeline.max_value)
	check(scene.sprites.get_node("Hand").frame == 35, "Rightmost scrub wrapped to first sprite")
	scene.get_node("Desk/Ring").button_pressed = false
	check(not scene.sprites.get_node("Emerald").visible, "2D emerald not removed")
	scene.get_node("Desk/Ring").button_pressed = true
	scene.get_node("Desk/Baked").button_pressed = false
	if OS.get_cmdline_user_args().has("--video"):
		DirAccess.make_dir_recursive_absolute("res://proof/left-frames")
		for i in 180:
			scene.get_node("Desk/Baked").button_pressed = true
			scene.get_node("Desk/Retro").button_pressed = i>=90
			scene.seek(float(i%90)/30.)
			await capture("movie-%03d"%i)
	scene.queue_free()
	await process_frame
	print("Left hand rig. Errors ", issues)
	quit(1 if issues else 0)
