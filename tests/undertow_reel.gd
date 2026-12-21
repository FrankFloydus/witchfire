extends SceneTree
## Capture the actual dungeon and both wrists. Run at 60 fps, with the
## mouse guard. Add --video after the guard when using --write-movie.
const TRIAL := preload("res://lab/fingers/undertow/play.tscn")
const SHOTS := [41, 44, 47, 93, 146, 151, 152, 153, 164, 251, 280, 281, 282]
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	var capture := "--video" not in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	for retro in [true, false]:
		var game := TRIAL.instantiate()
		root.add_child(game)
		current_scene = game
		var hero = game.player
		if game.display.retro != retro:
			game.request("retro")
		game.hud.set_aiming(true)
		# First show the empty palm. Swap at rest, then also fire the other wrist.
		if game.left_grasp == retro:
			game.swap_casts()
		var bit := 1 if retro else 2
		var mode := "retro" if retro else "native"
		var warden = game.dungeon.get_node("Entrance/Warden")
		var cantor = game.dungeon.get_node("Entrance/Cantor")
		var yaw := 0.
		var pitch := -.055
		for frame in range(-26, 335):
			var first := frame < 183
			var target = warden if first else cantor
			if is_instance_valid(target) and target.hp > 0:
				var pos: Vector3 = target.get_node("Chest").global_position - hero.eye.global_position
				var rate := .135 * smoothstep(2.,33.,frame) if first else .109 * smoothstep(183.,206.,frame)
				yaw = lerp_angle(yaw, atan2(-pos.x,-pos.z), rate)
				pitch = lerp_angle(pitch, atan2(pos.y,Vector2(pos.x,pos.z).length()), rate * .52)
			elif frame > 300:
				yaw = lerp(yaw, 0., .04)
				pitch = lerp(pitch, -.038, .04)
			hero._turn(Vector2(hero.rotation.y - yaw, hero._pitch - pitch))
			match frame:
				37, 223: hero.trigger(bit, true)
				143, 272: hero.trigger(bit, false)
				190:
					game.swap_casts()
					bit = 3 - bit
				237: hero.trigger(3 - bit, true)
				253: hero.trigger(3 - bit, false)
			await process_frame
			assert(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
			if frame in SHOTS:
				print(mode, " frame ", frame, " cel ", game.grasp.cels.frame, " kills ", game.kills)
				if capture:
					await RenderingServer.frame_post_draw
					var path := "res://proof/undertow-%s-%03d.png" % [mode,frame]
					if root.get_texture().get_image().save_png(path) != OK:
						failed = true
		if game.kills != 2:
			failed = true
		game.queue_free()
		await process_frame
	# Allow threaded audio and GPU resources a few frames to retire after queue_free.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	quit(1 if failed else 0)
