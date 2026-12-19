extends SceneTree

var game
var trial
var rig
var launches := []
var failures := 0
var render := false
var sheet := Image.create_empty(1280,1440,false,Image.FORMAT_RGB8)
var largest := 0.0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func frames(count: int) -> void:
	for i in count:
		await process_frame

func compare(row: int, pose: int) -> void:
	var marker: Vector2 = rig.get_launch_position(&"combined")
	for side in 2:
		var paint: ShaderMaterial = rig.ink[side]
		check(paint.get_shader_parameter("pose") == pose, "Wrong pose "+str(row))
		check(paint.get_shader_parameter("right_hand") == (side == 1), "Hand reversed")
		check(paint.get_shader_parameter("illustration") != null,"Missing paint")
		var flex: PackedVector4Array = paint.get_shader_parameter("flexion")
		var joints: PackedVector4Array = paint.get_shader_parameter("hinges")
		var active := 0
		for i in trial.BONES[pose*2+side].size():
			var joint: Vector4 = trial.BONES[pose*2+side][i]
			var delta := Vector2(joint.z-joint.x,joint.w-joint.y)
			var point := Vector2(joints[i].x,joints[i].y)
			check(point.distance_to(Vector2(joint.x,joint.y)) < 0.01,"Wrong pivot")
			var c := flex[i].z+1.
			var s := flex[i].w
			var moved := c*delta+s*Vector2(-delta.y,delta.x)
			check(absf(delta.length()-moved.length()) < 0.001,"Stretched tip")
			var offset := delta.distance_to(moved)
			largest = maxf(largest,offset)
			if offset > 0.15: active += 1
			check(offset < 5.61,"Excess tip displacement")
		print("Pose ",pose," hand ",side," moving tips ",active)
		check(active > 0,"No motion at sample")
	paused = true
	var still: Image
	for mode in 2:
		trial.set_motion(mode == 1)
		check(rig.ink[0].get_shader_parameter("articulated") == (mode == 1),"Toggle failed")
		check(rig.get_launch_position(&"combined") == marker,"Launch drift")
		if render:
			await frames(2)
			await RenderingServer.frame_post_draw
			var view := root.get_texture().get_image()
			view.convert(Image.FORMAT_RGB8)
			check(view.get_size() == Vector2i(1280,720),"Expected 1280x720")
			if view.get_size() != Vector2i(1280,720):
				continue
			if mode == 0:
				still = view.duplicate()
			else:
				var count := 0
				for y in range(100,719,2):
					for x in range(0,1280,2):
						if view.get_pixel(x,y) != still.get_pixel(x,y): count += 1
				print("Changed samples ",count)
				if row == 0 and OS.get_cmdline_user_args().has("--isolated"):
					check(count < 6000, "Rest moved outside the finger area")
				check(count > 10,"No rendered difference")
			view.resize(640,360,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(view,Rect2i(0,0,640,360),Vector2i(mode*640,row*360))
	paused = false

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	var paint := load("res://lab/fingers/hand.gdshader") as Shader
	var original := load("res://player/hands/materials/hand.gdshader") as Shader
	var stripped := paint.code.replace("#include \"res://lab/fingers/joints.gdshaderinc\"\n","").replace("    claw = finger_source(claw);\n","")
	check(stripped.strip_edges() == original.code.strip_edges(),"Refresh the trial shader from live paint")
	check(paint.code.count("claw = finger_source(claw);") == 1, "Missing articulation pass")
	render = DisplayServer.get_name() != "headless"
	var isolated := OS.get_cmdline_user_args().has("--isolated")
	if isolated:
		game = Node.new()
		game.add_child(load("res://player/hands/hands.tscn").instantiate())
		var component = load("res://lab/fingers/articulation.tscn").instantiate()
		component.hands_path = ^"../Hands"
		game.add_child(component)
	else:
		game = load("res://lab/fingers/fingers.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	trial = game.get_node("Fingers")
	trial.get_node("Comparison").visible = false
	rig = trial.rig
	# Stop at the launch marker. Projectiles and their audio are outside the trial.
	if not isolated:
		rig.fired.disconnect(game.player._launch)
	rig.fired.connect(func(kind): launches.append(kind))
	if not isolated and game.display.retro: game.request("retro")
	if not isolated and game.display.low: game.request("textures")
	if not isolated and game.display.nearest: game.request("nearest")
	await frames(38)
	await compare(0,0)
	rig.play_cast(&"witchfire")
	rig.play_cast(&"void")
	await frames(3)
	await compare(1,1)
	await frames(5)
	await compare(2,2)
	await frames(15)
	check(launches.size()==2 and launches.has(&"witchfire") and launches.has(&"void"), "Single releases")
	if isolated: rig.set_retro(true)
	else: game.request("retro")
	rig.begin_charge()
	await frames(56)
	await compare(3,3)
	rig.release_charge()
	await frames(25)
	check(launches.size()==3 and launches.back()==&"combined","Combined release")
	rig.begin_charge()
	await frames(7)
	rig.cancel_charge()
	await frames(10)
	check(launches.size()==3 and rig.ink[0].get_shader_parameter("pose")==0,"Cancel")
	check(not load("res://player/hands/materials/hand.gdshader").code.contains("finger_source"),"Original shader changed")
	if render:
		check(sheet.save_png("res://proof/fingers-compare.png")==OK,"Save failed")
	print("Largest movement ",largest," releases ",launches," errors ",failures)
	if not isolated:
		game.player.get_node("Audio/Drone").stop()
	game.queue_free()
	await frames(16)
	quit(1 if failures else 0)
