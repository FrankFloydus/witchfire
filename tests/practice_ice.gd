extends SceneTree
## Exercise the receiving end alone, including two wrists and an untouched control.
var errors := 0
var game

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var mode := "retro" if game.display.retro else "native"
	var path := "res://proof/practice-ice-%s-%s.png" % [mode, label]
	_check(root.get_texture().get_image().save_png(path) == OK, "Save " + path)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://proof"))
	game = preload("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _ticks(8)
	var trio = game.get_node("Stage/Trio")
	var left = trio.get_child(0)
	var control = trio.get_child(1)
	var right = trio.get_child(2)
	var chest: Vector3 = left.get_node("Chest").global_position
	var head: Vector3 = right.get_node("Head").global_position
	var a: MeshInstance3D = left.get_node("Effigy/Effigy")
	var b: MeshInstance3D = right.get_node("Effigy/Effigy")
	var warm: MeshInstance3D = control.get_node("Effigy/Effigy")
	var cloth := warm.material_override
	game.player.global_position = trio.to_global(Vector3(0., .01, 4.4))
	await _ticks(4)
	var d: Vector3 = trio.global_position + Vector3.UP * 1.1 - game.player.eye.global_position
	game.player._turn(Vector2(game.player.rotation.y - atan2(-d.x, -d.z), game.player._pitch - atan2(d.y, Vector2(d.x, d.z).length())))
	await _ticks(4)
	for pass_id in 2:
		if pass_id == 1:
			game.request(&"retro")
			await _ticks(3)
		left.apply_freeze(chest, false, 2.4)
		right.apply_freeze(head, true, 2.4)
		_check(left.frozen and right.frozen and not control.frozen, "Freeze recipients")
		_check(a.material_overlay != null and b.material_overlay != null and a.material_overlay != b.material_overlay, "Shared ice material")
		await _ticks(10)
		await _capture("growth")
		await _ticks(30)
		_check(warm.material_overlay == null and warm.material_override == cloth and a.material_override == cloth, "Cloth altered")
		await _capture("hold")
		await _ticks(88)
		await _capture("thaw")
		await _ticks(17)
		_check(not left.frozen and not right.frozen and a.material_overlay == null and b.material_overlay == null, "Thaw")
		await _capture("clear")
	_check(left.total_damage == 0 and right.total_damage == 0, "Freeze dealt damage")
	# Stage pause preserves the clocks, including a short authored duration.
	# Enter on a physics boundary in both headless and rendered runs.
	await physics_frame
	left.apply_freeze(chest, false, 2.4)
	right.apply_freeze(head, true, .3)
	await _ticks(10)
	paused = true
	await _ticks(12)
	_check(left.frozen and right.frozen, "Freeze elapsed during pause")
	paused = false
	await _ticks(8)
	_check(left.frozen and not right.frozen, "Independent expiry")
	await _ticks(108)
	left.take_hit(2, chest)
	left.apply_freeze(chest, true, 2.4)
	await _ticks(5)
	_check(left.total_damage == 2 and left.get_node("Effigy").rotation.x < 0., "Frozen recoil or damage")
	await _ticks(138)
	_check(left.frozen and not right.frozen, "Refresh must grant a fresh duration")
	await _ticks(1)
	_check(not left.frozen and a.material_overlay == null, "Late or missing expiry")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	await _ticks(8)
	print("Practice ice errors ", errors)
	quit(1 if errors else 0)
