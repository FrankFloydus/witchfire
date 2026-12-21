extends SceneTree
const WRISTS := preload("res://lab/ring/bench/plate.gd").WRISTS
const BASE := [preload("res://player/hands/materials/left.tres"),
		preload("res://player/hands/materials/right.tres")]
const ROW := [0,500,1000,1540,2120]
# Tips of the original marks closest to each cuff, at the sheet's test scale.
const INK_END := [
	[Vector2i(233,221),Vector2i(823,234)], [Vector2i(237,218),Vector2i(814,238)],
	[Vector2i(230,276),Vector2i(826,289)], [Vector2i(143,336),Vector2i(884,349)]
]
var errors := 0

func _initialize():
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.unfocusable = true
	run.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		errors += 1

func capture(label: String, wait := 4) -> Image:
	for i in wait: await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if label: check(im.save_png("res://proof/"+label+".png")==OK,label)
	return im

func press(k):
	var event := InputEventKey.new()
	event.keycode = k
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

# Render all four poses at fixed light and scale. The reference uses the
# live hand shader, independently of the trial shader and its layer switches.
func sheet(view: SubViewport, materials: Array, classic := false) -> Image:
	for pose in 4:
		for side in 2:
			var rect := view.get_child(pose*2+side) as ColorRect
			var paint := materials[side].duplicate() as ShaderMaterial
			for param in ["points","radiance"]:
				paint.set_shader_parameter(param,BASE[side].get_shader_parameter(param))
			paint.set_shader_parameter("pixel_scale",1.)
			paint.set_shader_parameter("heat",0.)
			paint.set_shader_parameter("pose",pose)
			paint.set_shader_parameter("classic",classic)
			rect.material = paint
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func same(a: Image, b: Image, area: Rect2i) -> bool:
	return a.get_region(area).get_data()==b.get_region(area).get_data()

func check_layers(kit) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1024,ROW[4])
	view.transparent_bg = true
	view.disable_3d = true
	root.add_child(view)
	for pose in 4:
		for side in 2:
			var rect := ColorRect.new()
			var pivot: Vector2 = WRISTS[side][pose]
			if side: pivot.x = 1024.-pivot.x
			rect.size = Vector2(800,840)
			rect.position = pivot + Vector2(-400,ROW[pose]-550)
			view.add_child(rect)
	var empty := await sheet(view,BASE)
	var clear := await sheet(view,kit.rig.ink)
	check(clear.get_data()==empty.get_data(),"Unequipped hands differ from the live bare materials")
	var retro := await sheet(view,BASE,true)
	clear = await sheet(view,kit.rig.ink,true)
	check(clear.get_data()==retro.get_data(),"Retro unequipped hands differ from the live bare materials")
	var original := [BASE[0].duplicate(),BASE[1].duplicate()]
	for paint in original:
		for i in 4:
			var file: String = ["hands","hands-relief","channel","channel-relief"][i]
			paint.set_shader_parameter(["illustration","relief","cupped","cupped_relief"][i],
					load("res://player/hands/art/"+file+".png"))
	var painted := await sheet(view,original)
	for key in 8:
		await press(KEY_1+key)
		check(kit.active==1<<key,"Single key "+str(key+1))
		var single := await sheet(view,kit.rig.ink)
		var side := key/4
		var slot := key%4
		var loadout = kit.right if side else kit.left
		for pose in 4:
			var label := "Key %d, pose %d " % [key+1,pose]
			var center: Vector2 = WRISTS[side][pose]
			var span := 108
			if slot!=3:
				var socket = [loadout.index_fit,loadout.middle_fit,loadout.thumb_fit][slot]
				var scale := 1024./1672. if pose==3 else 1.
				center = socket.frame(pose).origin*scale
				span = ceili(socket.wrap(pose).x*2.35*scale)
			if side: center.x = 1024.-center.x
			center.y += ROW[pose]
			var zone := Rect2i(Vector2i(center.round()),Vector2i.ZERO).grow(span)
			check(not same(single,empty,zone),label+"inactive")
			if slot==3:
				var jewel := Rect2i(Vector2i(center),Vector2i.ZERO).grow(11)
				check(same(single,painted,jewel),label+"painted cuff missing")
				var tip: Vector2i = INK_END[pose][side]+Vector2i(0,ROW[pose])
				var ink := Rect2i(tip-Vector2i(2,5),Vector2i(5,5))
				check(same(single,empty,ink),label+"ink restored above cuff")
			# Check the entire row except this socket, including the opposite hand.
			for area in [Rect2i(0,ROW[pose],1024,zone.position.y-ROW[pose]),
					Rect2i(0,zone.end.y,1024,ROW[pose+1]-zone.end.y),
					Rect2i(0,zone.position.y,zone.position.x,zone.size.y),
					Rect2i(zone.end.x,zone.position.y,1024-zone.end.x,zone.size.y)]:
				check(same(single,empty,area),label+"changed pixels outside its socket")
		await press(KEY_1+key)
		check(kit.active==0,"Remove individual piece "+str(key+1))
	await press(KEY_4)
	await press(KEY_8)
	var cuffs := await sheet(view,kit.rig.ink)
	check(cuffs.save_png("res://proof/kit-wrists.png")==OK,"Save isolated cuffs")
	await press(KEY_4)
	await press(KEY_8)
	view.queue_free()

func run():
	var game = load("res://lab/ring/wardrobe_trial.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await capture("kit-retro",10)
	var kit = game.get_node("Fitting")
	if game.display.retro: game.request("retro")
	if game.display.low: game.request("textures")
	if game.display.nearest: game.request("nearest")
	var stage = game.get_node("Stage")
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	await capture("kit-rest")
	# Show the same cut stone on each finger, without mutating the shared resources.
	var saved_left = kit.left
	var saved_right = kit.right
	kit.left = saved_left.duplicate()
	kit.right = saved_right.duplicate()
	for hand in [kit.left,kit.right]:
		hand.index = load("res://lab/ring/domani.tres")
		hand.middle = hand.index
		hand.thumb = hand.index
	kit.refresh()
	await capture("kit-match")
	kit.left = saved_left
	kit.right = saved_right
	kit.refresh()
	# Hide the time-varying scene behind the hands for pixel comparisons.
	var matte := CanvasLayer.new()
	matte.layer = 1
	var cloth := ColorRect.new()
	cloth.color = Color("21202b")
	cloth.size = Vector2(1280,720)
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	matte.add_child(cloth)
	root.add_child(matte)
	game.get_node("HUD").visible = false
	var original := await capture("")
	var right := Rect2i(700,300,580,420)
	var left := Rect2i(0,300,580,420)
	for n in 8:
		await press(KEY_1+n)
		check(kit.active==(255^(1<<n)),"Toggle "+str(n))
		var without := await capture("")
		var zone := left if n < 4 else right
		var other := right if n < 4 else left
		check(original.get_region(zone).get_data() != without.get_region(zone).get_data(),"No effect "+str(n))
		check(original.get_region(other).get_data() == without.get_region(other).get_data(),"Other hand changed "+str(n))
		kit.get_node("Label/Pieces").get_child(n).pressed.emit()
		check(kit.active==255,"Re-equip "+str(n))
	await press(KEY_I)
	check(kit.active==0,"Remove set")
	await capture("kit-off")
	await check_layers(kit)
	await press(KEY_I)
	check(kit.active==255,"Restore set")
	matte.queue_free()
	game.get_node("HUD").visible = true
	stage.process_mode=Node.PROCESS_MODE_PAUSABLE
	game.player.trigger(2,true)
	game.player.trigger(2,false)
	await capture("kit-clasp",3)
	check(kit.rig.ink[0].get_shader_parameter("pose")==1,"Clasp")
	await capture("kit-left",7)
	check(kit.rig.ink[0].get_shader_parameter("pose")==2 and kit.rig.ink[1].get_shader_parameter("pose")==0,"Left hand only")
	for i in 16: await process_frame
	game.player.trigger(1,true)
	game.player.trigger(2,true)
	await capture("kit-channel",38)
	check(kit.rig.ink[0].get_shader_parameter("pose")==3,"Charged")
	game.player.trigger(2,false)
	game.player.trigger(1,false)
	await capture("kit-push",9)
	check(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,"Mouse captured")
	game.get_node("Stage/Witch/Audio/Drone").stop()
	game.queue_free()
	for i in 10: await process_frame
	print("Wardrobe completed. Errors ",errors)
	quit(errors)
