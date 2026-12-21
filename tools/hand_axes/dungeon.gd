extends SceneTree
## Native entrance backdrop for Hand Atelier, before hand compositing and Retro.
const SIZE := Vector2i(1920, 1080)
const OUTPUT := "res://proof/hand_axes/retro/dungeon.png"


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture") or DisplayServer.get_name() == "headless" \
			or RenderingServer.get_current_rendering_method() != "forward_plus":
		push_error("Use Forward+ and -- --test-no-mouse-capture")
		quit(2)
		return
	root.unfocusable = true
	_capture.call_deferred()


func _capture() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.canvas_cull_mask = 0
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	view.add_child(game)
	game.hud.hide()
	game.display.hide()
	game.display.retro = false
	game.display.refresh()
	game.player.process_mode = Node.PROCESS_MODE_DISABLED
	game.player.get_node("Audio/Drone").stop()
	game.player.get_node("Foreground").hide()
	game.player.eye.get_node("Sorcery").hide()
	game.player.eye.get_node("GreenFlame").hide()
	var ambience = game.get_node("Stage/Ambience")
	ambience.casting = 0.0
	ambience.frozen_time = 0.0
	# Freeze shader time too. Let the deferred light setup populate the scene.
	Engine.time_scale = 0.0
	for i in 12:
		await RenderingServer.frame_post_draw
	if view.get_camera_3d() != game.player.eye or not game.display.low or not game.display.nearest:
		push_error("Unexpected entrance camera or texture settings")
		quit(1)
		return
	var frame := view.get_texture().get_image()
	if not frame or frame.get_size() != SIZE or DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir()) != OK \
			or frame.save_png(OUTPUT) != OK:
		push_error("Could not save " + OUTPUT)
		quit(1)
		return
	print(OUTPUT, " ", frame.get_size(), " seed ", game.dungeon.layout_seed)
	view.queue_free()
	await process_frame
	quit(0)
