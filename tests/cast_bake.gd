extends SceneTree

var failures := 0

func _initialize():
	run.call_deferred()

func check(cond, why):
	if not cond:
		failures += 1
		push_error(why)

func run():
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	var stage = load("res://lab/hand_rig/casts/studio.tscn").instantiate()
	var sheet = load("res://lab/hand_rig/casts/sprites.tscn").instantiate()
	var view = SubViewport.new()
	view.size = Vector2i(1152,576)
	view.disable_3d = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(stage)
	var bg = ColorRect.new()
	bg.color = Color("261c32")
	bg.size = Vector2(1152,576)
	view.add_child(bg)
	var native = Sprite2D.new()
	native.texture = stage.get_texture()
	native.centered = false
	view.add_child(native)
	sheet.position = Vector2(783,331)
	sheet.seek(&"Charged",0.76)
	view.add_child(sheet)
	check(sheet.frame == 38, "pre-tree seek")
	check(stage.bind_tips(),"failed claw fit")
	check(stage.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF,"interpolation")
	var render = DisplayServer.get_name() != "headless"
	var max_tip := 0.0
	var max_diff := 0.0
	var max_pixel := 0.0
	var seen := 0
	var poses := Image.create_empty(1728,1152,false,Image.FORMAT_RGBA8)
	var sample := 0
	for clip in [&"Witchfire",&"Charged"]:
		var count: int = sheet.WITCHFIRE_COUNT if clip == &"Witchfire" else sheet.CHARGED_PAGE*2
		stage.player.play(clip)
		stage.player.advance(0)
		stage.player.pause()
		sheet.seek(clip,-0.1)
		check(sheet.frame==0,"negative time")
		sheet.seek(clip,9999.0)
		check(sheet.frame==count-1,"end must not wrap")
		for i in count:
			var t = float(i)/sheet.FPS
			stage.player.seek(t,true)
			sheet.seek(clip,t)
			check(sheet.frame == i,"wrong frame")
			check(sheet.get_node("Hand").frame == sheet.get_node("Emerald").frame,"sync")
			check(sheet.get_node("Hand").get_rect().size == Vector2(576,576),"wrong base size")
			check(sheet.get_node("Emerald").get_rect().size == Vector2(96,96),"wrong ring size")
			await process_frame
			var fingers = sheet.fingertips()
			check(fingers.size()==5,"five tips")
			var actual = stage.fingertips()
			for j in 5:
				max_tip = maxf(max_tip, fingers[j].distance_to(actual[j]))
			seen += 1
			if not render:
				continue
			await RenderingServer.frame_post_draw
			var out = view.get_texture().get_image()
			out.convert(Image.FORMAT_RGBA8)
			var ref = out.get_region(Rect2i(0,0,576,576))
			var got = out.get_region(Rect2i(576,0,576,576))
			var md = ref.compute_image_metrics(got,false)
			max_diff = maxf(max_diff,md.mean)
			max_pixel = maxf(max_pixel,md.max)
			if (count == 16 and i in [0,2,6]) or (count == 60 and i in [14,42,47]):
				@warning_ignore("integer_division")
				poses.blit_rect(got,Rect2i(0,0,576,576),Vector2i((sample%3)*576,(sample/3)*576))
				sample += 1
		sheet.equipped = false
		check(not sheet.get_node("Emerald").visible,"not hidden")
		sheet.equipped = true
		check(sheet.get_node("Emerald").visible,"not shown")
	check(max_tip < 0.001,"drifting nail tip")
	check(max_diff < 0.01,"large visible difference")
	if render:
		check(poses.save_png("res://proof/cast-bake.png") == OK,"no compare")
	print("Verified ",seen," frames. Max tip distance ",max_tip," max mean diff ",max_diff," peak ",max_pixel," failures ",failures)
	quit(1 if failures else 0)
