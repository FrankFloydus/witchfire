extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := load("res://world/props/showcase.tscn").instantiate() as Node
	root.add_child(scene)
	var camera := scene.get_node("Camera") as Camera3D
	for id in ["front", "angle", "side", "skulls"]:
		match id:
			"front":
				camera.global_position = Vector3(0.0,1.3,1.93)
				camera.look_at(Vector3(0.0,0.5,-0.05))
			"angle":
				camera.global_position = Vector3(1.38,1.25,1.47)
				camera.look_at(Vector3(0.0,0.53,0.05))
			"side":
				camera.global_position = Vector3(2.6,1.36,0.08)
				camera.look_at(Vector3(0.2,0.45,0))
			"skulls":
				camera.global_position = Vector3(0.53,0.77,0.68)
				camera.look_at(Vector3(-0.49,0.32,0.28))
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://proof/props-"+id+".png")
	quit()
