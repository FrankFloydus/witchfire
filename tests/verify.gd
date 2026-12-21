extends SceneTree
# Run with Godot 4.8 --headless --path . --fixed-fps 60 --script res://tests/verify.gd
var faults := 0
var scenes := 0
var modules := 0
var fired: Array[StringName] = []
var game: Node

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		faults += 1
		push_error(label)

func audit(folder: String) -> void:
	for name in DirAccess.get_directories_at(folder):
		if not name.begins_with(".") and name != "proof":
			audit(folder.path_join(name))
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "tscn":
			continue
		var path := folder.path_join(file)
		var src := load(path) as PackedScene
		if not src:
			check(false, path)
			continue
		var instance := src.instantiate()
		scenes += 1
		if folder == "res://game/environments/catacombs/architecture":
			modules += 1
			var base := src.get_state().get_node_instance(0)
			check(base != null and base.resource_path.ends_with(".gltf"), "Missing inherited glTF " + file)
			var mesh := instance.find_children("*", "MeshInstance3D", true, false).front() as MeshInstance3D
			check(instance.has_node("Solid/Collision"), "No collision " + path)
			for i in mesh.mesh.get_surface_count():
				var mat := mesh.mesh.surface_get_material(i) as StandardMaterial3D
				var paint := mesh.get_active_material(i) as ShaderMaterial
				check(paint != null and paint.resource_path.begins_with("res://game/environments/catacombs/architecture/materials/paint/"), "Lost paint material " + file)
				for key in [&"atlas",&"detail",&"orm_map"]:
					var tex: Texture2D = paint.get_shader_parameter(key)
					check(tex.resource_path.ends_with(".png"), "Missing shader map " + key)
				check(mat.resource_path.begins_with("res://game/environments/catacombs/architecture/materials/"), "Internal material " + file)
				for tex in [mat.albedo_texture, mat.normal_texture, mat.roughness_texture, mat.metallic_texture, mat.ao_texture]:
					check(tex.resource_path.ends_with(".png"), "Internal map " + path)
		instance.free()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func validate(path: Node3D) -> void:
	var available: Dictionary = path.tiles
	var queue := [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	while not queue.is_empty():
		var origin: Vector2i = queue.pop_front()
		for delta: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next := origin + delta
			if available.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	check(seen.size() == available.size() and seen.has(path.exit_tile), "Connectivity seed %d" % path.layout_seed)

# Sweep the actual player capsule along adjacent tile centres, ignoring mobile enemies.
func walkable(dungeon: Node3D, player: CharacterBody3D) -> bool:
	var physics := dungeon.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	query.shape = player.get_node("Body").shape
	var queue := [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	while not queue.is_empty():
		var a: Vector2i = queue.pop_front()
		query.transform = Transform3D(Basis.IDENTITY, Vector3(a.x * dungeon.STEP, player.get_node("Body").position.y, a.y * dungeon.STEP))
		for axis: Vector2i in dungeon.AXES:
			var b := a + axis
			if seen.has(b) or not dungeon.tiles.has(b):
				continue
			query.motion = Vector3(axis.x * dungeon.STEP, 0, axis.y * dungeon.STEP)
			if physics.cast_motion(query)[0] < 0.999:
				continue
			if b == dungeon.exit_tile:
				return true
			seen[b] = true
			queue.append(b)
	return false

func make_game() -> void:
	game = load("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(5)

func run() -> void:
	audit("res://")
	print("Scene audit ", scenes, " scenes, ", modules, " glTF inheritances")
	check(modules == 10, "Modules")
	var blueprint := load("res://game/environments/catacombs/SCN_Dungeon.tscn") as PackedScene
	var shapes := {}
	var capsule := load("res://game/characters/witch/SCN_Witch.tscn").instantiate() as CharacterBody3D
	for i in 16:
		var level := blueprint.instantiate()
		level.layout_seed = i
		root.add_child(level)
		validate(level)
		await physics_frame
		check(walkable(level, capsule), "Impassable room or corridor for seed %d" % i)
		shapes[hash(level.tiles.keys())] = true
		level.free()
	capsule.free()
	print(shapes.size(), " distinct layouts checked for capsule clearance from 16 seeds")
	check(shapes.size() > 10, "Insufficient variation")
	await make_game()
	var player = game.player
	var hud = game.hud
	check(walkable(game.dungeon, player), "No clear walking route to the gate")
	hud.update_state(135, 0.0, true, false, 150)
	check(hud.get_node("Play/Health/Blood").max_value == 150 and hud.get_node("Play/Health/Blood").value == 135, "Tunable HP")
	var buttons: Array = hud.find_children("*", "Button", true, false)
	check(buttons.size() >= 12, "HUD buttons")
	for btn in buttons:
		check(btn.scene_file_path == "res://game/ui/hud/UI_Button.tscn", "Duplicated button " + btn.name)
	for slider in hud.find_children("*", "HSlider", true, false):
		check(slider.scene_file_path == "res://game/ui/hud/UI_Slider.tscn", "Duplicated slider")
	var mat: ShaderMaterial = load("res://game/characters/enemies/cantor/MAT_Cantor_Painting.tres")
	var stone: ShaderMaterial = load("res://game/environments/catacombs/architecture/materials/paint/MAT_Paint_Architecture_Masonry.tres")
	# Independent of the default preset the artist has saved in LVL_Main.tscn.
	if game.display.retro: game.request("retro")
	if game.display.low: game.request("textures")
	if game.display.nearest: game.request("nearest")
	var source: Texture2D = mat.get_shader_parameter("atlas")
	game.request("textures")
	game.request("nearest")
	check(mat.get_shader_parameter("atlas").get_size() == Vector2(1024,512) and mat.get_shader_parameter("detail").get_size() == Vector2(1024,512), "Cantor frame dimensions")
	check(stone.get_shader_parameter("atlas").get_size() == Vector2(256,256) and stone.get_shader_parameter("use_point"), "Stone filter")
	game.request("textures")
	game.request("nearest")
	check(mat.get_shader_parameter("atlas") == source and not stone.get_shader_parameter("use_point"), "Native restore")
	game.request("settings")
	check(paused, "Panel pause")
	hud.get_node("Play/Settings")._preset(3,10,0.55)
	check(game.display.retro and game.display.post.get_shader_parameter("levels") == 10, "Preset applies")
	game.request("settings")
	game.request("map")
	await frames(2)
	check(paused and hud.get_node("Play/Map").visible, "Map")
	game.request("map")
	var start_position: Vector3 = player.global_position
	Input.action_press("walk_up")
	await frames(12)
	Input.action_release("walk_up")
	check(player.global_position.z < start_position.z - 0.3 and player.awake, "Controller")
	for enemy in get_nodes_in_group("enemies"):
		enemy.active = false
	var warden = game.get_node("Stage/Dungeon/Entrance/Warden")
	player.rotation.y = -atan2(warden.global_position.x - player.global_position.x, player.global_position.z - warden.global_position.z)
	player.launch.connect(func(kind, _origin, _direction, _power): fired.append(kind))
	player.trigger(1, true)
	await frames(55)
	player.trigger(1, false)
	await frames(25)
	print("Held LMB ", fired, " Warden HP after first volley ", warden.hp if is_instance_valid(warden) else 0)
	check(fired.count(&"void") >= 3, "Continuous fire")
	check(not is_instance_valid(warden) or warden.hp <= 1, "Warden weapon contact")
	player.trigger(2, true)
	player.trigger(2, false)
	await frames(24)
	check(fired.has(&"witchfire"), "Green tap")
	check(game.kills == 1 and not is_instance_valid(warden), "Warden defeat and shatter signal")
	print("Defeated enemies after green cast ", game.kills)
	var before := fired.size()
	var charge := InputEventKey.new()
	charge.keycode = KEY_C
	charge.pressed = true
	game.atelier.shortcut(charge)
	await frames(55)
	check(fired.size() == before and player.charge >= 0.99, "Charge isolation")
	charge.pressed = false
	game.atelier.shortcut(charge)
	await frames(40)
	check(fired.size() == before + 1 and fired.back() == &"combined", "Combined release")
	var saved: int = player.hp
	var origin: Vector3 = player.global_position + Vector3(0,1.3,-1.7)
	game.spells.shoot(origin, Vector3.BACK)
	await frames(28)
	check(player.hp == saved - 12, "Hostile projectile")
	player.take_hit(200, origin)
	check(paused and game.ended and hud.get_node("Outcome").visible, "Defeat")
	var old_seed: int = game.dungeon.layout_seed
	game.request("retry")
	await frames(10)
	game = current_scene
	check(not paused and not game.ended and game.player.hp == 100 and game.dungeon.layout_seed == old_seed, "Retry")
	game.player.global_position = game.dungeon.goal.global_position
	await frames(4)
	check(paused and game.ended and game.player.hp == 100, "Victory")
	game.request("new")
	await frames(10)
	game = current_scene
	check(not paused and game.dungeon.layout_seed != old_seed, "New seed")
	# Clicking a HUD control leaves keyboard focus there. Space must only jump.
	game.player.awakened.disconnect(game._start)
	var preset: bool = game.display.low
	var toggle: Button = game.hud.get_node("Play/Header/Textures")
	toggle.grab_focus()
	check(toggle.has_focus(), "Focus for jump regression")
	for down in [true, false]:
		var space := InputEventKey.new()
		space.keycode = KEY_SPACE
		space.physical_keycode = KEY_SPACE
		space.pressed = down
		Input.parse_input_event(space)
		await frames(6)
	check(game.player.position.y > 0.4, "Space while HUD focused")
	check(game.display.low == preset, "Space also toggled textures")
	game.queue_free()
	# Give the realtime audio mixer time to retire the jump sample in fast headless tests.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Gameplay tests complete. Errors ", faults)
	quit(1 if faults else 0)
