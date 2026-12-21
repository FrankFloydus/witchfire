extends SceneTree
## Verify the F6 room with real projectiles and a physics probe for future area hits.
const STATIONS := [Vector3(-9, 0, -9), Vector3(9, 0, -9), Vector3(9, 0, 9), Vector3(-9, 0, 9)]
const SIZES := [1, 2, 3, 5]
var game
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

func _aim(at: Vector3) -> void:
	var hero = game.player
	var d: Vector3 = at - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))

func _editor_layout(scene: PackedScene) -> void:
	# Check the actual saved instances without ever entering the SceneTree.
	var layout := scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var hall := layout.get_node("Stage/Dungeon")
	_check(layout is Node3D and hall.owner == layout, "Room must open editable in 3D")
	_check(layout.has_node("Stage/Witch/Head/Eye") and layout.has_node("Stage/Spells")
			and layout.has_node("HUD") and layout.has_method("_reset_meter"), "Missing game in " + scene.resource_path)
	for path in ["Floor", "Vaults"]:
		_check(hall.get_node(path).owner == layout, "Room geometry must be local to the playable scene")
		_check(hall.get_node(path).get_child_count() == 49, "Missing saved " + path)
	for path in ["North", "East", "South", "West", "Lamps"]:
		_check(hall.get_node(path).get_child_count() > 0, "Missing saved " + path)
	var stations := {"Practice": 1, "Pair": 2, "Trio": 3, "Quintet": 5}
	for entry in stations:
		var station := layout.get_node("Stage/" + entry)
		var targets := [station] if entry == "Practice" else station.get_children()
		_check(targets.size() == stations[entry], "Saved " + entry)
		for dummy in targets:
			var body := dummy.get_node("Effigy/Effigy") as MeshInstance3D
			_check(dummy.is_in_group(&"training_dummy") and dummy.owner == layout
					and body.visible and body.mesh != null, "Missing saved dummy mesh")
	layout.free()

func _capture(label: String) -> void:
	await _ticks(5)
	await RenderingServer.frame_post_draw
	var path := "res://proof/training-" + label + ".png"
	_check(root.get_texture().get_image().save_png(path) == OK, "Save " + label)

func _measure_layout() -> void:
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var area := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 3.5
	area.shape = sphere
	area.collision_mask = 2
	var seen := {}
	for i in STATIONS.size():
		area.transform = Transform3D(Basis.IDENTITY, STATIONS[i] + Vector3.UP)
		var group := {}
		# Each effigy has several colliders. Count targets, not shape indices.
		for hit in space.intersect_shape(area, 64):
			if hit.collider.is_in_group(&"training_dummy"):
				group[hit.collider] = true
		_check(group.size() == SIZES[i], "Unexpected station count at " + str(STATIONS[i]))
		for dummy in group:
			_check(not seen.has(dummy), "Shared dummy between stations")
			seen[dummy] = true
			var start: Vector3 = game.player.eye.global_position
			var end: Vector3 = dummy.global_position + Vector3.UP * 1.35
			var sight := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, 3))
			_check(sight.get("collider") == dummy, "Blocked line of sight to " + str(dummy.get_path()))
	_check(seen.size() == 11 and get_nodes_in_group(&"training_dummy").size() == 11, "Training target total")
	for direction in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3.UP, Vector3.UP + direction * 20., 1)
		_check(not space.intersect_ray(ray).is_empty(), "Missing room collision " + str(direction))

func _shots() -> void:
	var trigger := 1
	for dummy in get_nodes_in_group(&"training_dummy"):
		game.telemetry.reset()
		_aim(dummy.get_node("Chest").global_position)
		await _ticks(4)
		game.player.trigger(trigger, true)
		game.player.trigger(trigger, false)
		await _ticks(75)
		var stats: Dictionary = game.telemetry.snapshot()
		var side := "right" if trigger == 1 else "left"
		_check(stats.total.hits == 1 and stats[side].casts == 1 and stats[side].damage > 0
				and dummy.total_damage == stats[side].damage, "Shot or DPS attribution " + str(dummy.get_path()))
		trigger = 3 - trigger
	var key := InputEventKey.new()
	key.keycode = KEY_BACKSPACE
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)
	_check(game.telemetry.snapshot().total.damage == 0, "Backspace must clear the sample")

func _run() -> void:
	# Exercise the saved framing and Retro settings, but simulate F5 with its meter off.
	var saved: Dictionary = (load("res://data/tuning/TUN_Game.json") as JSON).data.duplicate(true)
	saved["casting"] = {"mode": "independent", "left_speed": 1., "right_speed": 1., "overlay": false}
	saved.video.retro = true
	set_meta(&"witchfire_tuning_cache", saved)
	var hall := load("res://game/environments/training_ground/LVL_PracticeHall.tscn") as PackedScene
	var legacy := load("res://game/environments/training_ground/LVL_TrainingGround.tscn") as PackedScene
	_editor_layout(hall)
	_editor_layout(legacy)
	var scene := legacy if "--legacy-path" in OS.get_cmdline_user_args() else hall
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await _ticks(14)
	_check(game.player.is_on_floor() and game.player.position.length() < .2, "Spawn at room centre")
	_check(game.player.targeting, "Spawn must face the single dummy")
	_check(game.telemetry.enabled and game.cast_meter.visible, "DPS meter at spawn")
	_check(get_nodes_in_group(&"enemies").is_empty() and not game.dungeon.goal, "Unexpected encounter or exit")
	_measure_layout()
	if DisplayServer.get_name() == "headless":
		for action in [&"map", &"new", &"retry"]:
			game.request(action)
		await _ticks(2)
		_check(current_scene == game and not game.atlas and not has_meta(&"witchfire_seed"), "Dungeon shortcut in training")
		await _shots()
		game.request(&"settings")
		game.controls.get_node("Casting/Left").value = 1.25
		game.request(&"settings")
		game._flush_tuning()
		var profile: Dictionary = get_meta(&"witchfire_tuning_cache").casting
		_check(not profile.overlay and is_equal_approx(profile.left_speed, 1.25), "Training overwrote F5 meter or lost speed edit")
	else:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://proof"))
		await _capture("spawn")
		for i in STATIONS.size():
			_aim(STATIONS[i] + Vector3.UP * 1.35)
			await _capture(str(SIZES[i]))
		_aim(Vector3(-12, 6, 0))
		await _capture("vault")
		game.request(&"retro")
		_aim(STATIONS[3] + Vector3.UP * 1.35)
		await _capture("native")
		game.player.global_position = Vector3(-4.6, .01, 4.6)
		await _ticks(4)
		_aim(STATIONS[3] + Vector3.UP * 1.35)
		await _ticks(5)
		game.player.trigger(1, true)
		game.player.trigger(2, true)
		await _ticks(66)
		game.player.trigger(1, false)
		game.player.trigger(2, false)
		await _ticks(38)
		_check(game.telemetry.snapshot().total.hits > 0, "Live meter in the five-target station")
		await _capture("close")
		game.request(&"retro")
		await _capture("close-retro")
		game.request(&"retro")
		game.player.global_position = Vector3(-12.4, .01, 2)
		_aim(Vector3(-13.8, 1.6, -7))
		await _capture("wall")
	_check(not game.ended and game.kills == 0 and game.player.hp == game.player.max_hp, "Training must remain safe")
	game.queue_free()
	# Fixed-step headless runs can exit before the audio mixer releases the last shot.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Training Ground errors ", errors)
	quit(1 if errors else 0)
