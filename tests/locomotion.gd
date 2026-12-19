extends SceneTree
# godot --headless --path . --fixed-fps 60 --script res://tests/locomotion.gd -- --test-no-mouse-capture

var errors := 0
var witch
var contacts: Array[Vector2] = []
var clips: Array[StringName] = []
var shots: Array[StringName] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func on_step() -> void:
	check(witch.is_on_floor(), "Air contact")
	check(witch.get_node("Audio/Step").playing, "Silent contact")
	check(cos(2.0 * witch._stride) > 0.92, "Sound missed the bottom of the head bob")
	contacts.append(Vector2(Engine.get_physics_frames(), -witch.position.z))

func on_launch(kind: StringName, origin: Vector3, _aim: Vector3, _power: float) -> void:
	shots.append(kind)
	check(not witch.is_on_floor(), "Expected an airborne cast")
	var point: Vector2 = witch.hands.get_launch_position(kind)
	check(origin.distance_to(witch.eye.project_position(point, 0.78)) < 0.001, "Detached launch")

func measure(running: bool) -> void:
	contacts.clear()
	var label := "Sprint" if running else "Walk"
	var speed: float = witch.sprint_speed if running else witch.walk_speed
	var step: float = witch.sprint_step if running else witch.walk_step
	var hz := Engine.physics_ticks_per_second
	var start: float = witch.position.z
	if running:
		Input.action_press("run")
	for i in hz * 4:
		await physics_frame
		check(witch.is_on_floor(), "Lost ground across a paving seam")
		check(is_equal_approx(witch.hands._stride, witch._stride), "Hands lost gait phase")
	var travelled: float = start - witch.position.z
	check(absf(travelled - 4.0 * speed) < 0.15, label + " travel")
	check(absf(contacts.size() - travelled / step) <= 1.0, label + " contact count")
	if contacts.size() < 2:
		check(false, label + " missing contacts")
		return
	for i in range(1, contacts.size()):
		var pair := contacts[i] - contacts[i - 1]
		check(absf(pair.y - step) < speed / hz + 0.003, label + " step distance")
		check(absf(pair.x - hz * step / speed) < 1.01, label + " step interval")
	var span: Vector2 = contacts.back() - contacts.front()
	var rate := (contacts.size() - 1) * hz / span.x
	print("%s %.2f m, %d contacts, %.3f m/step, %.3f steps/s" % [
		label, travelled, contacts.size(), span.y / (contacts.size() - 1), rate])

func leap(combined: bool) -> void:
	shots.clear()
	clips.clear()
	if combined:
		witch.trigger(1, true)
		witch.trigger(2, true)
		await ticks(55)
		check(witch.charge > 0.98 and shots.is_empty(), "Channel interrupted")
	var start: float = witch.position.y
	var air_distance := 0.0
	var peak := start
	var fast_drop := 0.0
	var lift := 0.0
	var settle := 0.0
	var airborne_ticks := 0
	var takeoff := false
	var landing := false
	var in_air := false
	Input.action_press("jump")
	for i in 75:
		var before: float = witch.position.z
		await physics_frame
		takeoff = takeoff or witch.get_node("Audio/Takeoff").playing
		landing = landing or witch.get_node("Audio/Landing").playing
		if not witch.is_on_floor():
			in_air = true
			air_distance += before - witch.position.z
			airborne_ticks += 1
			peak = maxf(peak, witch.position.y)
			fast_drop = maxf(fast_drop, witch.hands.rig.position.y)
			lift = minf(lift, witch.hands.rig.position.y)
		elif in_air:
			settle = minf(settle, witch.get_node("Head").position.y)
		if i == 6:
			if combined:
				witch.trigger(1, false)
				witch.trigger(2, false)
			else:
				Input.action_release("walk_up")
				witch.trigger(1, true)
				witch.trigger(1, false)
		if i == 10:
			Input.action_release("jump")
		if i == 13:
			Input.action_press("jump")
	Input.action_release("jump")
	var duration := float(airborne_ticks) / Engine.physics_ticks_per_second
	print("Jump %.3f m, %.3f s airborne, clips %s, shots %s" % [peak - start, duration, clips, shots])
	check(clips == [&"takeoff", &"airborne", &"land"], "Flight clips or double jump")
	check(takeoff and landing, "Missing jump sound")
	check(absf(peak - start - witch.jump_height) < 0.005, "Jump apex")
	check(absf(duration - 2.0 * sqrt(2.0 * witch.jump_height / witch.gravity)) < 0.03, "Flight time")
	check(witch.is_on_floor() and absf(witch.position.y - start) < 0.005, "Landing height")
	if not combined:
		check(absf(air_distance - duration * witch.sprint_speed) < 0.005, "Lost momentum")
	check(fast_drop > 24.0 and lift < -24.0 and settle < -0.12, "No arm or head follow-through")
	check(witch.hands.rig.position.length() < 0.01 and witch.hands.air_pose.is_zero_approx(), "Hands remained displaced")
	check(shots == [(&"combined" if combined else &"void")], "Air release count")

func low_ceiling(hall: Node3D) -> void:
	var ceiling := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(2.0, 0.2, 2.0)
	solid.shape = slab
	ceiling.add_child(solid)
	ceiling.position = witch.position + Vector3.UP * 2.18
	hall.add_child(ceiling)
	await ticks(3)
	clips.clear()
	Input.action_press("jump")
	var contact := false
	var peak := 0.0
	for i in 55:
		await physics_frame
		contact = contact or witch.is_on_ceiling()
		peak = maxf(peak, witch.position.y)
	Input.action_release("jump")
	check(contact and peak < 0.30, "Jump passed through the ceiling")
	check(witch.is_on_floor() and clips.count(&"land") == 1, "No recovery from low ceiling")
	check(witch.hands.rig.position.length() < 0.01, "Late airborne clip")

func run() -> void:
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	check(space.is_action("jump"), "Space binding")
	var hall := Node3D.new()
	root.add_child(hall)
	var tile := load("res://world/tiles/corridor_plain.tscn") as PackedScene
	for i in 15:
		var bay := tile.instantiate() as Node3D
		bay.position.z = -4.0 * i
		hall.add_child(bay)
	witch = load("res://player/witch.tscn").instantiate()
	hall.add_child(witch)
	witch.footstep.connect(on_step)
	witch.motion.animation_started.connect(func(clip): clips.append(clip))
	witch.launch.connect(on_launch)
	await ticks(6)
	check(witch.is_on_floor() and clips.is_empty() and not witch.awake, "False landing at spawn")
	Input.action_press("walk_up")
	await measure(false)
	await measure(true)
	await leap(false)
	Input.action_release("walk_up")
	Input.action_press("walk_right")
	await ticks(45)
	var at_wall: Vector3 = witch.position
	contacts.clear()
	await ticks(90)
	check(contacts.is_empty() and witch._pace < 0.001, "Walking sound or sway into a wall")
	check(witch.position.distance_to(at_wall) < 0.01, "Expected a solid corridor wall")
	Input.action_release("walk_right")
	Input.action_release("run")
	await leap(true)
	await low_ceiling(hall)
	check(contacts.is_empty(), "Standing jump emitted a step")
	hall.queue_free()
	# The dummy mixer runs in real time even when --fixed-fps accelerates physics.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Locomotion tests complete. Errors ", errors)
	quit(1 if errors else 0)
