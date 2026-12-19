extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var board = load("res://lab/ring/a6.tscn").instantiate()
	root.add_child(board)
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png("res://proof/a6.png")
	quit(status)
