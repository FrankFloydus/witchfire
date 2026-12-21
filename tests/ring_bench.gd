extends SceneTree

var issues := 0
var bench

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		issues += 1
		push_error(message)

func record(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var suffix := "" if root.size.x == 1280 else "-" + str(root.size.x)
	var picture := root.get_texture().get_image()
	check(picture.save_png("res://proof/ring-bench" + name + suffix + ".png") == OK, "Capture failed")

# Inject into this viewport only. All edits stay in the working copy.
func drag(widget: Control, a: Vector2, b: Vector2, button := MOUSE_BUTTON_LEFT, shift := false) -> void:
	var start := widget.get_global_transform() * a
	var stop := widget.get_global_transform() * b
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.position = start
	click.pressed = true
	click.shift_pressed = shift
	root.push_input(click, true)
	if start != stop:
		var motion := InputEventMouseMotion.new()
		motion.position = stop
		motion.relative = stop - start
		motion.shift_pressed = shift
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
		root.push_input(motion, true)
	click.position = stop
	click.pressed = false
	root.push_input(click, true)

func press(path: String) -> void:
	var button: Button = bench.panel.get_node(path)
	drag(button, button.size/2, button.size/2)

func hold_original(on: bool) -> void:
	var key := InputEventKey.new()
	key.pressed = on
	key.keycode = KEY_SPACE
	root.push_input(key, true)

func check_save_button() -> void:
	# Exercise the actual button against temporary copies only.
	var dir := "user://atelier-ui-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(dir) != OK:
		check(false, "Cannot prepare isolated save")
		return
	var paths := PackedStringArray()
	for h in 2:
		for f in 3:
			var src: String = bench.outfits[h].get(["index_fit", "middle_fit", "thumb_fit"][f]).resource_path
			var copy := dir.path_join(src.get_file())
			if DirAccess.copy_absolute(src, copy) != OK:
				check(false, "Cannot copy lab fits")
				return
			paths.append(copy)
	bench.session = bench.Session.new(paths)
	bench._select(0, 0)
	bench._select(1, 1)
	bench._select(3, 0)
	var c: Vector2 = bench.picture.size / 2
	drag(bench.picture, c, c + Vector2(3.0, -4.5))
	var edited: Dictionary = bench.session.snapshot(0, 1, 0)
	press("Save")
	check(bench.session.dirty_count() == 0, "UI save failed. " + bench.session.message)
	check(bench.Session.new(paths).snapshot(0, 1, 0) == edited, "Rest fit lost on reload")
	press("Undo")
	check(bench.session.dirty_count() == 1, "Undo after save")
	press("Redo")
	check(bench.session.dirty_count() == 0, "Redo after save")
	var backups := dir.path_join("backups")
	if DirAccess.dir_exists_absolute(backups):
		for stamp in DirAccess.get_directories_at(backups):
			var source := backups.path_join(stamp)
			var backup := source.path_join(paths[1].get_file())
			if FileAccess.file_exists(backup):
				check(DirAccess.remove_absolute(backup) == OK, "Could not remove test backup")
			check(DirAccess.remove_absolute(source) == OK, "Unexpected test backups")
		check(DirAccess.remove_absolute(backups) == OK, "Could not remove test backup directory")
	for copy in paths:
		check(DirAccess.remove_absolute(copy) == OK, "Could not remove test file")
	check(DirAccess.remove_absolute(dir) == OK, "Could not remove test folder")

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	bench = load("res://lab/ring/bench/bench.tscn").instantiate()
	root.add_child(bench)
	await process_frame
	await process_frame
	var hand = bench.picture
	var session = bench.session
	var original_index = load("res://lab/ring/slots/left.tres").index
	var original_middle = load("res://lab/ring/slots/left.tres").middle
	var middle = session.get_fit(0, 1)
	var before: Dictionary = session.snapshot(0, 1, 0)
	check(session.dirty_count() == 0, "Opening the scene edits resources")
	check(bench.panel.get_node("Save").disabled, "Save enabled too soon")
	await record("")
	var c: Vector2 = hand.size / 2
	drag(hand, c, c + Vector2(11, -9))
	check(hand.project(middle.frame(0).origin).distance_to(c + Vector2(11,-9)) < 0.01, "Moving the band")
	check(bench.undo_stack.size() == 1, "Move must count as a single edit")
	press("Undo")
	check(session.snapshot(0, 1, 0) == before, "Undo")
	press("Redo")
	check(session.dirty_count() == 1, "Redo")
	press("Reset")
	check(session.dirty_count() == 0, "Pose reset")
	hold_original(true)
	check(hand.paint.get_shader_parameter("show_original"), "Original sheet did not show")
	drag(bench.studio, Vector2(100, 56), Vector2(127, 39))
	await process_frame
	check(not hand.paint.get_shader_parameter("show_original"), "Preview edit hidden by original")
	hold_original(false)
	check(middle.wrap(0).y > before.wrap.y and middle.wrap(0).z > before.wrap.z, "3D gesture")
	press("Undo")
	check(session.dirty_count() == 0, "Undo proxy")
	drag(hand, c, c + Vector2(20, 10), MOUSE_BUTTON_RIGHT)
	check(middle.wrap(0).y > before.wrap.y and middle.wrap(0).z < before.wrap.z, "2D turn")
	press("Reset")
	var slider := bench.panel.get_node("Axis") as HSlider
	drag(slider, Vector2(90, 12), Vector2(200, 12))
	await process_frame
	check(middle.frame(0).x.distance_to(session.original(0, 1).frame(0).x) > 0.02, "Slider edits")
	press("Undo")
	check(session.dirty_count() == 0, "Undo slider in one step")
	press("Band")
	press("Trace")
	check(bench.panel.get_node("Hint").text.contains("band"), "Plain band help")
	drag(hand, c - Vector2(26,-29), c + Vector2(26,-29))
	var band_frame: Transform2D = middle.frame(0)
	var front: Vector2 = band_frame.origin + band_frame.x * middle.wrap(0).x * sin(deg_to_rad(middle.wrap(0).z))
	check(hand.project(front).distance_to(c) < 0.01, "Band trace must follow the front rim")
	press("Undo")
	press("Right")
	press("Thumb")
	press("Pose3")
	press("Group")
	press("Vesper")
	press("Guides")
	check(bench.hand == 1 and bench.finger == 2 and bench.pose == 3 and bench.design == 1, "Selectors")
	check(session.dirty_count() == 0, "Changing preview edited fits")
	await record("-right")
	press("Trace")
	var a := c + Vector2(40, 27)
	var b := c - Vector2(37, 10)
	drag(hand, a, b)
	check(hand.project(session.get_fit(1,2).seat(3)).distance_to((a+b)*0.5) < 0.01, "Right-hand trace")
	check(not bench.panel.get_node("Trace").button_pressed, "Trace should return to move")
	press("Reset")
	press("Domani")
	press("Group")
	for side in 2:
		bench._select(0, side)
		for digit in 3:
			bench._select(1, digit)
			for pose in 4:
				bench._select(3, pose)
				var fit = session.get_fit(side, digit)
				var old: Transform2D = fit.frame(pose)
				var target: Vector2 = hand.project(fit.seat(pose)) + Vector2(4, -2)
				var direction: Vector2 = old.x.rotated(0.13) * Vector2(-1 if side else 1, 1)
				drag(hand, target + direction * 38, target - direction * 38, MOUSE_BUTTON_LEFT, true)
				check(hand.project(fit.seat(pose)).distance_to(target) < 0.01, "Mount is off-centre")
				check(fit.frame(pose).x.dot(old.x.rotated(0.13)) > 0.99999, "Rotated axis is off")
				check(fit.wrap(pose) == session.original(side,digit).wrap(pose), "Trace changed depth")
				press("Reset")
	check(session.dirty_count() == 0, "Unexpected residual changes")
	check(bench.outfits[0].index == original_index, "Design was equipped permanently")
	check(bench.outfits[0].middle == original_middle, "Design modified the original")
	check_save_button()
	bench.queue_free()
	await process_frame
	print("Ring atelier checks. 24 traces. Errors ", issues)
	quit(1 if issues else 0)
