extends SceneTree
## Real flights, two independent stream emitters and the entrance wall at 60 fps.
var game
var hero
var marks
var errors := 0

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")

func _view(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for retro in [false, true]:
		game.display.retro = retro
		game.display.post.set_shader_parameter("retro", retro)
		await RenderingServer.frame_post_draw
		var path := "res://proof/scorch-" + label + ("-retro" if retro else "") + ".png"
		_check(root.get_texture().get_image().save_png(path) == OK, "Save " + path)

func _aim(target: Vector3) -> void:
	var direction: Vector3 = target - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-direction.x, -direction.z),
		hero._pitch - atan2(direction.y, Vector2(direction.x, direction.z).length())))

func _bolt(target: Vector3) -> void:
	var eye: Vector3 = hero.eye.global_position
	game.spells.cast(&"void", eye, eye.direction_to(target), 1., eye)
	await _ticks(51)

func _run() -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	hero = game.player
	marks = game.spells.get_node("Scorches")
	hero.awakened.disconnect(game._start)
	await _ticks(12)
	var warden = game.dungeon.get_node("Entrance/Warden")
	warden.hp = 100
	var chest: Vector3 = warden.get_node("Chest").global_position
	await _bolt(chest)
	_check(warden.hp == 99 and marks.get_child_count() == 0, "Bolt on enemy")
	var shot := Vector3(-2., 1.59, -.95)
	var center := Vector3(-2., 1.08, -.4)
	_aim(center)
	await _bolt(shot)
	await _bolt(shot)
	_check(marks.get_child_count() == 1, "Repeated shots stacked")
	var bolt: MeshInstance3D = marks.get_child(0)
	_check(bolt.visible and bolt.global_position.distance_to(shot) < .02, "Detached bolt mark")
	_check(bolt.global_basis.z.normalized().dot(Vector3.RIGHT) > .99, "Wall alignment")
	await _view("bolt")
	game.atelier.equip("left", game.atelier.KINDS.find("sustained"))
	game.atelier.equip("right", game.atelier.KINDS.find("sustained"))
	var start := Vector3(-2., .53, -1.41)
	var end := Vector3(-2., 1.23, .75)
	_aim(start)
	await _ticks(3)
	hero.trigger(2, true)
	await _ticks(5)
	_check(marks.get_child_count() == 1, "Mark before ignition")
	await _ticks(66)
	_check(marks.get_child_count() == 2, "Stationary jet stacked")
	for i in 84:
		_aim(start.lerp(end, (i + 1.) / 84.))
		await _ticks(1)
	await _ticks(22)
	await _view("stream")
	hero.trigger(2, false)
	await _ticks(25)
	_aim(center)
	await _ticks(4)
	await _view("wall")
	var count: int = marks.get_child_count()
	print("Wall stamps ", count)
	for i in 21:
		var point := start.lerp(end, i * .05)
		var closest := INF
		for mark in marks.get_children():
			closest = minf(closest, point.distance_to(mark.global_position))
		_check(closest < .12, "Gap at %s distance %.3f" % [point, closest])
	_aim(Vector3(-2., 1.76, .64))
	await _ticks(3)
	hero.trigger(1, true)
	await _ticks(48)
	hero.trigger(1, false)
	await _ticks(24)
	_check(marks.get_child_count() == count + 1, "Joined distinct streams")
	_aim(center)
	await _ticks(3)
	await _view("pair")
	# Release between ticks after a short final sweep. The soot should reach
	# the last contact even though no more damage is due.
	var beam = game.atelier.focus.left.beam
	_aim(start)
	hero.trigger(2, true)
	for i in 65:
		await _ticks(1)
		if beam._next_tick > .3:
			break
	_aim(Vector3(-2., 1.41, -.17))
	await _ticks(4)
	_check(beam._next_tick > .1 and not beam._stroke.is_empty(), "Missing partial tick")
	var last: Vector3 = beam.tip
	hero.trigger(2, false)
	await _ticks(12)
	var distance := INF
	for mark in marks.get_children():
		distance = minf(distance, mark.global_position.distance_to(last))
	_check(distance < .12 and beam._stroke.is_empty(), "Dropped trail on release")
	var paint: ShaderMaterial = game.atelier.focus.left.jet.get_node("Contact/Bloom").material_override
	for i in marks.LIMIT * 2:
		marks.stamp(Vector3(-2., 1., -4. - i * .25), Vector3.RIGHT, .44, paint)
	_check(marks.get_child_count() == marks.LIMIT, "Pool overflow")
	marks._process(marks.LIFE + .1)
	_check(marks._active.is_empty() and not marks.is_processing(), "Marks never expired")
	marks.stamp(Vector3.ZERO, Vector3.UP, .44, paint)
	_check(marks.get_child_count() == marks.LIMIT and marks._active.size() == 1, "Reuse after expiry")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10) # Dummy mixer runs in real time.
	print("Scorch checks complete. Errors ", errors)
	quit(1 if errors else 0)
