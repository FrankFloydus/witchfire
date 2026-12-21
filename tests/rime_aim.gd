extends SceneTree
## Fire the equipped wrists at a slanted surface with a known point under
## the sight. Measure the physical hit separately from the biased art plane.
const SCENE := preload("res://game/environments/catacombs/LVL_Main.tscn")
var game
var wall := StaticBody3D.new()
var errors := 0
var max_error := 0.
var max_drift := 0.
var max_idle := 0.
var shots := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _attempt(distance: float, side: String, pitch: float, idle: bool) -> void:
	var hero = game.player
	var camera: Camera3D = hero.eye
	var book = game.spells
	hero._pitch = pitch
	hero.rotation.y = .59
	hero._kick = 0.
	hero._shock = 0.
	hero._process(.0)
	var center := root.get_visible_rect().size * .5
	var expected := camera.global_position + camera.project_ray_normal(center) * distance
	wall.global_basis = camera.global_basis.rotated(Vector3.UP, .32)
	wall.global_position = expected - wall.global_basis.z * .05
	await physics_frame
	var kind := &"rime_left" if side == "left" else &"rime_right"
	var button := 2 if side == "left" else 1
	hero.trigger(button, true)
	hero.trigger(button, false)
	var previous := INF
	var impact: Node3D
	for tick in 105:
		await physics_frame
		# Keep the release transform fixed to measure parallax independently of
		# the built-in breathing motion. Test the actual kick another way below.
		if not idle and not book._flights.is_empty():
			var flight = book._flights.front()
			var tip: Vector3 = flight.node.global_position
			var offset := camera.unproject_position(tip).distance_to(center)
			_check(offset < previous + .02, "Tip moved away from sight on " + side)
			previous = offset
			_check(tip.direction_to(expected).dot(flight.velocity.normalized()) > .9999, "Off-axis flight")
		for node in book.get_children():
			if node.scene_file_path == book._book[kind].impact.resource_path:
				impact = node
		if impact:
			break
	_check(is_instance_valid(impact), "No impact at %s m" % distance)
	if impact:
		var actual: Vector3 = impact.global_position - impact.global_basis.z * book._book[kind].impact_offset
		var miss := camera.unproject_position(actual).distance_to(center)
		var scale_px := root.get_visible_rect().size.y / 1080.
		if idle:
			# The sight keeps moving between release and contact. Check the
			# current camera with both idle breathing and recoil running.
			max_idle = maxf(max_idle, miss)
			_check(miss < 2.5 * scale_px, "Excessive idle drift at %s m: %s px" % [distance, miss])
		else:
			max_error = maxf(max_error, miss)
			_check(miss < .1 and actual.distance_to(expected) < .001, "%s missed center by %s px" % [side, miss])
			hero._process(.0)
			var drift := camera.unproject_position(actual).distance_to(center)
			max_drift = maxf(max_drift, drift)
			_check(drift < 1. * scale_px, "Rime recoil shifted the pin by %s px" % drift)
		shots += 1
		impact.queue_free()
	for tick in 20:
		await physics_frame

func _run() -> void:
	game = SCENE.instantiate()
	root.add_child(game)
	current_scene = game
	var hero = game.player
	hero.awakened.disconnect(game._start)
	hero.set_physics_process(false)
	hero.global_position = Vector3(0., 80., 0.)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8., 8., .1)
	shape.shape = box
	wall.add_child(shape)
	root.add_child(wall)
	for idle in [false, true]:
		hero.set_process(idle)
		for side in ["left", "right"]:
			game.atelier.equip(side, game.atelier.KINDS.find("rime"))
			for distance in [.75, 1.3, 3.5, 9., 24.]:
				await _attempt(distance, side, -.37 if side == "right" else .19, idle)
	_check(shots == 20, "Missing shot")
	game.queue_free()
	wall.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Rime aim, ", shots, " shots at ", root.get_visible_rect().size, ". Fixed ", max_error,
		" px. Kick ", max_drift, " px. Idle at impact ", max_idle, " px. Errors ", errors)
	quit(1 if errors else 0)
