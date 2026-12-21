extends SceneTree
## Capture the real Play scene. See docs/creative/gallery.md for frame numbers.
const SCENE := preload("res://game/environments/catacombs/LVL_Main.tscn")
const PROFILE := preload("res://data/tuning/TUN_Game.json")
const STILLS := [15, 41, 49, 83, 91, 158, 194, 215, 228, 286, 303, 357, 376, 389, 407, 435, 458, 489, 513, 514, 515, 518, 539, 595, 655, 715, 775]
var game
var failed := false

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		quit(3)
		return
	_run.call_deferred()

func _open(retro: bool) -> void:
	var profile: Dictionary = PROFILE.data.duplicate(true)
	profile.video.retro = retro
	set_meta(&"witchfire_tuning_cache", profile)
	game = SCENE.instantiate()
	root.add_child(game)
	current_scene = game
	# Keep the Warden at the same range until the grip catches.
	game.player.awakened.disconnect(game._start)
	for i in 12:
		await physics_frame

func _target(side: String, kind: String) -> void:
	var hero = game.player
	var victim = game.dungeon.get_node("Entrance/Warden")
	var d: Vector3 = victim.get_node("Chest").global_position - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))
	game.atelier.equip(side, game.atelier.KINDS.find(kind))

func _run() -> void:
	var options := OS.get_cmdline_user_args()
	var retro := not "--native" in options
	var folder := "res://proof/creative/" + ("retro/" if retro else "native/")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		quit(2)
		return
	await _open(retro)
	for f in 790:
		if f in [340, 430, 550]:
			game.queue_free()
			await process_frame
			await _open(retro)
		var hero = game.player
		match f:
			23: hero._turn(Vector2(.42,.12))
			30: hero.trigger(2,true)
			33: hero.trigger(2,false)
			72: hero.trigger(1,true)
			75: hero.trigger(1,false)
			120:
				hero.trigger(2,true)
				hero.trigger(1,true)
			200:
				hero.trigger(1,false)
				hero.trigger(2,false)
			253: game.atelier.equip("left",game.atelier.KINDS.find("sustained"))
			255: hero.trigger(2,true)
			310: hero.trigger(2,false)
			340: _target("right","grasp")
			350: hero.trigger(1,true)
			353: hero.trigger(1,false)
			430: _target("left","undertow")
			440: hero.trigger(2,true)
			505: hero.trigger(2,false)
			550, 670:
				var id := "ossuary" if f == 550 else "vest119"
				for item in game.atelier._robes:
					if item.id == id:
						game.atelier.picker.chosen.emit(-1, item)
						break
				if game.atelier.robe != id:
					push_error("Missing robe " + id)
					failed = true
			555:
				game.atelier.equip("left", game.atelier.KINDS.find("ward"))
				hero.trigger(2, true)
		await RenderingServer.frame_post_draw
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or game.display.retro != retro:
			push_error("Wrong capture state at %d" % f)
			quit(2)
			return
		if f in [376,489]:
			var wrist := "right" if f == 376 else "left"
			if not is_instance_valid(game.atelier.focus[wrist].captive.target):
				push_error("No captive at %d" % f)
				failed = true
		if f in STILLS or "--movie" in options:
			if root.get_texture().get_image().save_png(folder + "%03d.png" % f) != OK:
				quit(2)
				return
	game.queue_free()
	for i in 12:
		await process_frame
	print("Creative reel ", folder, " failed ", failed)
	quit(1 if failed else 0)
