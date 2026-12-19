extends SceneTree
# Original, undressed and equipped use the exact same animation time.
var game
var fitting
var faults := 0
var trial := trial_name()
var prefix := "res://proof/" + trial + "-"
var table := Image.create(4*234,3*190,false,Image.FORMAT_RGBA8)
var crop := Image.create(5*245,192,false,Image.FORMAT_RGBA8)

func trial_name() -> String:
	for name in ["band", "vesper", "domani"]:
		if ("--" + name) in OS.get_cmdline_user_args():
			return name
	return "ring"

func _initialize():
	run.call_deferred()

func wait_frames(n: int):
	for i in n: await process_frame

func check_fit():
	var paint: ShaderMaterial = game.player.hands.ink[0]
	if trial == "ring":
		assert(not fitting.setting and not paint.get_shader_parameter("fitted_band"))
		return
	var fit = load("res://lab/ring/middle_fit.tres")
	assert(fitting.setting.fit == fit and paint.get_shader_parameter("fitted_band"))
	assert(paint.get_shader_parameter("custom_face") == (trial != "band"))
	var bones: PackedVector4Array = paint.get_shader_parameter("finger_frames")
	var profiles: PackedVector3Array = paint.get_shader_parameter("profiles")
	assert(bones.size() == 4 and profiles.size() == 4)
	for i in 4:
		var bone: Transform2D = fit.frame(i)
		assert(bones[i].is_equal_approx(Vector4(bone.origin.x, bone.origin.y, bone.x.x, bone.x.y)))
		assert(profiles[i].is_equal_approx(fit.wrap(i)))
		assert(bone.x.is_normalized() and bone.y.is_normalized() and is_zero_approx(bone.x.dot(bone.y)))
		if i < 2:
			# The top of the ornament faces the bend above and right of the knuckle.
			assert(bone.x.x > 0.0 and bone.x.y < 0.0)

func frame() -> Image:
	await RenderingServer.frame_post_draw
	var view := root.get_texture().get_image()
	view.convert(Image.FORMAT_RGBA8)
	return view

func snap(id: String, expected_pose: int, column: int):
	var stage: Node = game.get_node("Stage")
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var rig = game.player.hands
	var pose: int = rig.ink[0].get_shader_parameter("pose")
	var wrist: Node2D = rig.left.get_node("Wrist")
	var loc: Vector2 = [Vector2(124,-177), Vector2(130,-185), Vector2(102,-187), Vector2(118,-177)][pose]
	var center := Vector2i(wrist.get_screen_transform()*loc)
	print(id," pose ",pose," focus ",center)
	if pose != expected_pose:
		push_error(id+" unexpected pose")
		faults += 1
	var worn := await frame()
	worn.save_png(prefix + id + ".png")
	if column >= 0:
		for paint in rig.ink: paint.set_shader_parameter("show_original",true)
		var source := await frame()
		for paint in rig.ink: paint.set_shader_parameter("show_original",false)
		fitting.get_node("Label/Equip").pressed.emit()
		var bare := await frame()
		if column == 0:
			bare.save_png(prefix+"bare.png")
			source.save_png(prefix+"original.png")
			crop.blit_rect(bare,Rect2i(center-Vector2i(135,90),Vector2i(245,192)),Vector2i.ZERO)
		fitting.toggle()
		for row in 3:
			table.blit_rect([source,bare,worn][row],Rect2i(center-Vector2i(128,87),Vector2i(234,190)),Vector2i(column*234,row*190))
		crop.blit_rect(worn,Rect2i(center-Vector2i(135,90),Vector2i(245,192)),Vector2i((column+1)*245,0))
		var bounds := Rect2i()
		var n := 0
		for y in range(center.y-35,center.y+35):
			for x in range(center.x-35,center.x+35):
				var a := worn.get_pixel(x,y)
				var b := bare.get_pixel(x,y)
				if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b) > .035:
					if n == 0: bounds = Rect2i(x,y,1,1)
					else: bounds = bounds.expand(Vector2i(x,y))
					n += 1
		print("	changed ",n," pixels. bounds ",bounds)
		if n < (20 if pose == 3 else 100) or center.distance_to(bounds.get_center()) > 20.:
			push_error("Missing or off-center middle finger ornament")
			faults += 1
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE

func run():
	game = load("res://lab/ring/" + trial + "_trial.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	fitting = game.get_node("Fitting")
	await wait_frames(8)
	check_fit()
	if game.display.retro: game.request("retro")
	if game.display.low: game.request("textures")
	if game.display.nearest: game.request("nearest")
	await wait_frames(4)
	fitting.get_node("Label/Equip").pressed.emit()
	await wait_frames(3)
	await snap("rest",0,0)
	var key := InputEventKey.new()
	key.keycode = KEY_I
	key.pressed = true
	Input.parse_input_event(key)
	await wait_frames(2)
	assert(not fitting.equipped)
	key.pressed = false
	Input.parse_input_event(key)
	await wait_frames(1)
	fitting.toggle()
	assert(fitting.equipped)
	game.player.trigger(2,true)
	game.player.trigger(2,false)
	await wait_frames(3)
	await snap("clasp",1,1)
	await wait_frames(7)
	await snap("push",2,2)
	await wait_frames(14)
	game.player.trigger(1,true)
	game.player.trigger(2,true)
	await wait_frames(36)
	await snap("channel",3,3)
	game.player.trigger(2,false)
	game.player.trigger(1,false)
	await wait_frames(9)
	await snap("release",2,-1)
	await wait_frames(16)
	game.request("retro")
	await wait_frames(7)
	await snap("retro",0,-1)
	fitting.toggle()
	assert(not game.player.hands.ink[0].get_shader_parameter("equipped"))
	table.save_png(prefix+"compare.png")
	crop.save_png(prefix+"poses.png")
	game.get_node("Stage/Witch/Audio/Drone").stop()
	game.queue_free()
	await wait_frames(15)
	quit(faults)
