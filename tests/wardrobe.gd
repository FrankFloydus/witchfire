extends SceneTree
var errors := 0

func _initialize():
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
	game.get_node("Stage/Witch/Audio/Drone").stop()
	game.queue_free()
	for i in 10: await process_frame
	print("Wardrobe completed. Errors ",errors)
	quit(errors)
