extends "res://tests/sustained_sights.gd"
## Exercise the same K controls in Play. Optional save/load passes use an isolated JSON file.

func _diameter() -> float:
	var pitch: float = game.display.post.get_shader_parameter("sight_pitch")
	var art: Texture2D = game.display.post.get_shader_parameter("sight_ink")
	return pitch * art.get_width() if pitch > 0 else -pitch

func _close() -> void:
	paused = false
	game.queue_free()
	for i in 4:
		await process_frame

func _pin(center: Vector2i, radius: int, preview := false) -> void:
	var frame := root.get_texture().get_image()
	var dots := Rect2i()
	var count := 0
	for y in range(-radius - 2, radius + 2):
		for x in range(-radius - 2, radius + 2):
			var point := center + Vector2i(x, y)
			if frame.get_pixelv(point).g > .64:
				count += 1
				var dot := Rect2i(point, Vector2i.ONE)
				dots = dots.merge(dot) if dots.has_area() else dot
	_check(dots.size == Vector2i.ONE * (2 * radius) and dots.get_area() == count, "Wrong pin footprint %s" % dots)
	_check(dots.get_center().distance_to(center) <= (1.5 if preview else 0.), "Off-center pin %s" % dots)

func _exercise() -> void:
	await _open()
	var picker = game.sights.picker
	var slider: HSlider = picker.size_slider
	var preview: TextureRect = picker.get_node("Picker/Book/Preview")
	var grid: GridContainer = picker.get_node("Picker/Book/Grid")
	var base := _diameter()
	_check(slider.value == 1. and base in [24., 32., 48.], "Invalid default size")
	_key(KEY_K)
	await process_frame
	_click(slider)
	_check(paused and slider.has_focus() and slider.value != 1., "Size slider did not accept a click")
	_key(KEY_LEFT)
	_check(slider.value == 1.25, "Keyboard sizing")
	picker.rewards.keep_equipped("B2")
	_click(grid.get_node("B2"))
	_check(not paused and picker.selected_id == "B2" and _diameter() == base * 1.25, "Size lost on equip")
	for value in [.75, 1., 1.25, 1.5, 1.75, 2.]:
		_key(KEY_K)
		slider.value = value
		var side: float = base * value
		var density := root.get_stretch_transform().x.length()
		for mode in ["retro", "native"]:
			if game.display.retro != (mode == "retro"):
				_key(KEY_V)
			await process_frame
			_check(paused and _diameter() == 0., "Duplicate crosshair over K")
			_check(is_equal_approx(preview.size.x * density, side), "Incorrect preview size")
			_check(not preview.get_global_rect().intersects(slider.get_global_rect()), "Preview overlaps size slider")
			if value == 2. and DisplayServer.get_name() != "headless":
				await _proof("size-grid-" + mode)
				_pin(Vector2i((preview.get_global_rect().get_center() * density).round()), maxi(1, floori(side / 24.)), true)
			_key(KEY_ESCAPE)
			_check(not paused and _diameter() == side, "Wrong diameter for %s at %s" % [mode, value])
			_check(preview.texture == game.display.post.get_shader_parameter("sight_ink"), "Preview uses wrong ink")
			if DisplayServer.get_name() != "headless" and value in [.75, 2.]:
				await _proof("size-%s-%d" % [mode, roundi(value * 100.)])
				_pin(root.size / 2, maxi(1, floori(side / 24.)))
			if mode == "retro":
				_key(KEY_K)
	_key(KEY_K)
	_click(grid.get_node("F4"))
	_check(picker.trying == "F4" and _diameter() == base * 2., "Trial lost size")
	_key(KEY_K)
	slider.value = 1.5
	_key(KEY_K)
	_check(_diameter() == base * 1.5 and picker.selected_id == "B2", "Trial resize equipped a locked sight")
	picker._process(16.)
	_check(picker.trying.is_empty() and _diameter() == base * 1.5, "Trial reset size")
	_check(not game.player.awake and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Input escaped the menu")
	await _close()

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 720)
	var path := ""
	var saving := false
	for arg in OS.get_cmdline_user_args():
		if not (arg.begins_with("--save-pass=") or arg.begins_with("--load-pass=")):
			continue
		var id := arg.get_slice("=", 1)
		saving = arg.begins_with("--save-pass=")
		path = "user://tuning-test-sights-" + id + ".json"
		if not id.is_valid_int() or FileAccess.file_exists(path) == saving:
			quit(2)
			return
		set_meta(&"witchfire_tuning_test_file", path)
	if path.is_empty():
		set_meta(preload("res://framework/core/tuning_store.gd").CACHE, {"version": 1, "sights": {"size": 999}})
	if path.is_empty() or saving:
		await _exercise()
	if not saving:
		await _open()
		var picker = game.sights.picker
		_check(picker.selected_id == "B2" and picker.size_slider.value == 1.5, "Lost sight or scale on restart")
		var side := _diameter()
		_key(KEY_K)
		picker.size_slider.value = 1.
		_key(KEY_K)
		_check(_diameter() * 1.5 == side, "Scale not applied on restart")
		await _close()
		if not path.is_empty() and not failures:
			_check(DirAccess.remove_absolute(path) == OK, "Could not remove temporary file")
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	print("Crosshair size, live preview and persistence. Errors = ", failures)
	quit(1 if failures else 0)
