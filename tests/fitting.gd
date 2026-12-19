extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var board = load("res://lab/ring/guide.tscn").instantiate()
	root.add_child(board)
	for key in [KEY_1, KEY_2, KEY_3]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		board._unhandled_key_input(event)
		for i in 4:
			var frame: Transform2D = board.fit.frame(i)
			var w: Vector3 = board.fit.wrap(i)
			if not is_equal_approx(frame.determinant(),1.) or frame.x.y >= 0. or w.x <= 0. or abs(w.y)>=90. or abs(w.z)>=90.:
				push_error("Check the left middle anchor for "+str(i))
				quit(1)
				return
		for j in 5: await process_frame
		await RenderingServer.frame_post_draw
		var output := "res://proof/fitting-" + str(board.setting.item_name).to_lower().replace(" ","-") + ".png"
		if root.get_texture().get_image().save_png(output) != OK:
			quit(1)
			return
		print(output)
	quit()
