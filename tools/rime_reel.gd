extends SceneTree
## Fixed-rate F5 comparison. The input guard stays on, including when recording audio.
const SCENE := preload("res://game/environments/catacombs/LVL_Main.tscn")
const PROFILE := preload("res://data/tuning/TUN_Game.json")
const STILLS := [0, 12, 14, 15, 16, 17, 18, 19, 20, 22, 24, 27, 30, 32, 34, 37, 39,
	41, 43, 45, 47, 51, 54, 57, 61, 65, 72, 76, 78, 80, 84, 86, 97, 100, 104, 109, 113,
	117, 120, 124, 129, 134, 137, 142, 148, 151, 156, 162, 165, 174, 180, 186, 192, 198, 204, 210, 218, 228,
	234, 240, 245, 251, 261, 272]
var game
var folder: String
var failures := 0
var frame := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		quit(3)
		return
	_run.call_deferred()

func _event(victim: Node, kind: StringName) -> void:
	print("Rime contact ", kind, " on ", victim.name, " at ", frame, " HP ", victim.hp)

func _save(label: String) -> void:
	if root.get_texture().get_image().save_png(folder + label + ".png") != OK:
		failures += 1

func _direction(target: Node3D) -> Vector2:
	var d: Vector3 = target.get_node("Chest").global_position - game.player.eye.global_position
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func _aim(angles: Vector2) -> void:
	var hero = game.player
	hero._turn(Vector2(hero.rotation.y, hero._pitch) - angles)

func _run() -> void:
	root.set_disable_input(true)
	var args := OS.get_cmdline_user_args()
	var retro := not "--native" in args
	var cantor := "--cantor" in args
	var pair := "--pair" in args and not cantor
	var shatter := "--shatter" in args and not pair and not cantor
	var side := "left" if cantor else "right"
	var target := "Cantor" if cantor else "Warden"
	var button := 2 if cantor else 1
	var take := "Pair" if pair else ("Shatter" if shatter else target)
	folder = "res://proof/rime/" + ("retro/" if retro else "native/") + take + "/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		quit(2)
		return
	var profile: Dictionary = PROFILE.data.duplicate(true)
	profile.video.retro = retro
	set_meta(&"witchfire_tuning_cache", profile)
	game = SCENE.instantiate()
	root.add_child(game)
	current_scene = game
	if not game.atelier.enabled:
		quit(2)
		return
	var hero = game.player
	var victim = game.dungeon.get_node("Entrance/" + target)
	var second = game.dungeon.get_node("Entrance/Cantor")
	game.spells.enemy_hit.connect(_event)
	game.atelier.equip(side, game.atelier.KINDS.find("rime"))
	if pair:
		game.atelier.equip("left", game.atelier.KINDS.find("rime"))
	for i in 12:
		await physics_frame
	if game.atelier.right_spell != ("cast" if cantor else "rime") or game.atelier.left_spell != ("rime" if cantor or pair else "cast"):
		push_error("Unexpected loadout before recording")
		quit(2)
		return
	var start := _direction(victim)
	var end := _direction(second)
	_aim(start)
	if "--menu" in args:
		game.atelier._menu(true)
		for i in 4:
			await RenderingServer.frame_post_draw
		_save("menu")
		game.atelier._menu(false)
	# Match the captured HUD without ever claiming the desktop mouse.
	game.hud.set_aiming(true)
	game.sights.sync()
	for f in (288 if pair else 255):
		frame = f
		if f == 8:
			hero.trigger(button, true)
		if f == 11:
			hero.trigger(button, false)
		if shatter and f in [62, 102]:
			hero.trigger(2, f == 62)
		if pair:
			if f >= 46 and f <= 69:
				_aim(start.lerp(end, smoothstep(46., 69., f)))
			if f == 68 or f == 71:
				hero.trigger(2, f == 68)
			if f >= 107 and f <= 129:
				_aim(end.lerp(start, .58 * smoothstep(107., 129., f)))
		await RenderingServer.frame_post_draw
		if paused or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or game.display.retro != retro:
			push_error("Interrupted capture at frame %d (pause, input or display change)" % f)
			quit(2)
			return
		if f in STILLS:
			_save("%03d" % f)
		if shatter:
			if f == 135 and (game.kills != 1 or not game.spells.has_node("FrozenDeath")):
				push_error("Missing frozen death")
				failures += 1
			continue
		if (f == 100 and not victim.frozen) or (f == 225 and victim.frozen):
			push_error("Unexpected freeze state at %d" % f)
			failures += 1
		if pair and ((f == 145 and not (victim.frozen and second.frozen)) or (f == 272 and second.frozen)):
			push_error("Unexpected paired freeze state at %d" % f)
			failures += 1
	if not shatter and (victim.hp != victim.max_hp - 1 or (pair and second.hp != second.max_hp - 1)):
		push_error("Expected one hit on each target")
		failures += 1
	game.queue_free()
	for i in 12:
		await process_frame
	print("Rime reel ", folder, " failed ", failures)
	quit(1 if failures else 0)
