extends SceneTree
## Verify physical contact independently of the camera's render settings.
const EYE := Vector3(0, 1.35, 0)
var errors := 0
var contacts := []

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

func _run() -> void:
	var book = preload("res://game/abilities/shared/SCN_Spellbook.tscn").instantiate()
	root.add_child(book)
	book.camera_contact.connect(func(point, feedback): contacts.append([point, feedback]))
	var targets := []
	for depth in [4, 7]:
		var dummy = preload("res://game/environments/training_ground/props/SCN_Prop_Practice.tscn").instantiate()
		dummy.position = Vector3(0, 0, -depth)
		root.add_child(dummy)
		targets.append(dummy)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 4, 1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 1, -10.5)
	root.add_child(wall)
	await _ticks(2)

	# Concurrent bolts resolve independently, even if the caller reuses its metadata.
	var feedback := {"side": "left"}
	book.cast(&"witchfire", EYE, Vector3.FORWARD, 0., EYE, "left", 1, feedback)
	feedback.side = "right"
	var beside := EYE + Vector3.RIGHT * 2.
	book.cast(&"void", beside, Vector3.FORWARD, 0., beside, "right", 1, feedback)
	await _ticks(3)
	_check(contacts.is_empty(), "Camera contact before impact")
	await _ticks(10)
	_check(contacts.size() == 1 and contacts[0][1].side == "left" and targets[0].total_damage == 1,
		"First wrist hit on practice target")
	await _ticks(15)
	_check(contacts.size() == 2 and contacts[1][1].side == "right"
		and contacts[1][0].is_equal_approx(Vector3(2, 1.35, -10)), "Second wrist wall contact point")

	for power in [0., 1.]:
		contacts.clear()
		book.cast(&"pressure_wave", EYE, Vector3.FORWARD, power, EYE, "both", 2, {"power": power})
		await _ticks(30)
		_check(contacts.size() == 1 and contacts[0][1].power == power
			and contacts[0][0].is_equal_approx(targets[0].get_node("Chest").global_position),
			"Only the first target triggers contact, including when a wall stops the wave")
	_check(targets[0].total_damage == 8 and targets[1].total_damage == 7, "Wave damage on both targets")

	contacts.clear()
	book.cast(&"void", EYE, Vector3.FORWARD, 0., EYE)
	book.cast(&"witchfire", EYE, Vector3.BACK, 0., EYE, "left", 3, feedback)
	await _ticks(65)
	_check(contacts.is_empty() and targets[0].total_damage == 9 and book._flights.is_empty(),
		"Unprofiled hit and range miss must stay silent")
	print("Camera contact errors ", errors)
	quit(1 if errors else 0)
