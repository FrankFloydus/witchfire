extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var book = load("res://lab/ring/marks.tscn").instantiate()
	root.add_child(book)
	if book.boxes.size()!=81 or book.code(Vector2i(8,8))!="I9":
		quit(1)
		return
	for i in 2:
		book.print_layout = i==1
		book.queue_redraw()
		for j in 4: await process_frame
		await RenderingServer.frame_post_draw
		var file := "res://proof/marks-grid.png" if i==1 else "res://proof/marks-book.png"
		if root.get_texture().get_image().save_png(file)!=OK:
			quit(1)
			return
	print("81 marks, 9 families. A1 to I9.")
	quit()
