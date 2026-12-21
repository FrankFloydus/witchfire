extends SceneTree
## Validate the clean drawing set against the actual idle, cast and wrist tracks.
## Run headless with -- --test-no-mouse-capture. Add --check-only after that
## flag to inspect the live views before the reference PNGs have been exported.
const FOLDER := "res://proof/hand_axes/"
const BASE := "res://game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_"
const FINGERS := "res://lab/fingers/"
const POSE := ^"Wrist/Paint:material:shader_parameter/pose"
const FIELDS := ["id", "title", "side", "mirror", "source", "rect", "crop", "scale", "file"]
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> bool:
	if not ok:
		if errors < 12:
			push_error(message)
		errors += 1
	return ok

func _base(side: String) -> Array:
	var hand := (load("res://game/characters/witch/hands/SCN_LegacyHand_%sHand.tscn" % side.to_pascal_case()) as PackedScene).instantiate()
	var player: AnimationPlayer = hand.get_node("AnimationPlayer")
	var ink: ShaderMaterial = hand.get_node("Wrist/Paint").material
	var right := side == "right"
	_check(ink.get_shader_parameter("right_hand") == right, side + " is using the wrong half")
	var poses := {}
	for name in player.get_animation_list():
		if name == &"RESET":
			continue
		var anim := player.get_animation(name)
		var track := anim.find_track(POSE, Animation.TYPE_VALUE)
		if track >= 0:
			for i in anim.track_get_key_count(track):
				poses[int(anim.track_get_key_value(track, i))] = true
	_check(poses.size() == 4 and poses.has_all([0, 1, 2, 3]), side + " must use all four base poses")
	var views := []
	for pose in 4:
		var channel := pose == 3
		var src: Texture2D = ink.get_shader_parameter("cupped" if channel else "illustration")
		var file := BASE + ("Channel.png" if channel else "Hands.png")
		_check(src.resource_path == file, "Unexpected hand art " + src.resource_path)
		var size := Vector2i(src.get_size())
		_check(size == (Vector2i(1672, 941) if channel else Vector2i(1024, 1536)), "Wrong sheet size " + file)
		var rect := Rect2i(size.x / 2 if right else 0, 0 if channel else pose*500,
			size.x / 2, [490, 490, 530, size.y][pose])
		views.append({"source": file, "rect": rect, "side": side, "mirror": false})
	hand.free()
	return views

func _wrist(folder: String, left: bool) -> Array:
	var base := FINGERS + folder + "/hand/"
	var scene := base + ("left_preview.tscn" if left else "preview.tscn")
	var hand := (load(scene) as PackedScene).instantiate()
	root.add_child(hand)
	var cel: Sprite2D = hand.get_node("Wrist/LeftCels" if left else "Wrist/Cels")
	var player: AnimationPlayer = hand.get_node("AnimationPlayer")
	var clip := player.get_animation(&"grasp/crush")
	_check(cel.hframes == 2 and cel.vframes == 2 and not cel.centered and not cel.region_enabled, "Unexpected grid " + scene)
	_check((cel.scale.x < 0.) == left and cel.scale.y > 0. and not cel.flip_h and not cel.flip_v, "Wrong reflection " + scene)
	# Scrub each interval between changes, including texture swaps and
	# reversals. Hidden drawings must never count as a separate view.
	var boundaries := {0.: true, clip.length: true}
	for t in clip.get_track_count():
		if not clip.track_is_enabled(t):
			continue
		for i in clip.track_get_key_count(t):
			boundaries[clip.track_get_key_time(t, i)] = true
	var times := boundaries.keys()
	times.sort()
	player.play(&"grasp/crush")
	player.pause()
	var unique := {}
	for i in range(1, times.size()):
		player.seek((times[i-1]+times[i])*.5, true, true)
		if not cel.visible:
			continue
		var path := cel.texture.resource_path
		var size := Vector2i(cel.texture.get_size()) / Vector2i(cel.hframes, cel.vframes)
		var rect := Rect2i(cel.frame_coords * size, size)
		var key := path.get_file() + str(cel.frame)
		var view := {"source": path, "rect": rect, "side": "right", "mirror": true,
			"pivot": -cel.offset, "size": cel.scale.abs()}
		if unique.has(key):
			_check(unique[key] == view, "Shifted cell on return " + key)
		else:
			unique[key] = view
	hand.free()
	var ids := ["gauntlet.png0", "gauntlet.png1", "gauntlet.png2", "gauntlet.png3"] if folder == "grasp" else [
		"turn.png0", "turn.png1", "turn.png2", "palm.png0", "palm.png1", "palm.png2", "palm.png3"]
	_check(unique.keys() == ids, "Unexpected active cells in %s, got %s" % [scene, unique.keys()])
	for view: Dictionary in unique.values():
		var file: String = view.source.get_file()
		var expected := base + ("bare/" if file == "gauntlet.png" else "") + file
		_check(view.source == expected, scene + " must use " + expected)
		_check(view.rect.size == (Vector2i(627, 627) if folder == "grasp" else Vector2i(701, 561)), "Incorrect cell size " + scene)
	return unique.values()

func _rect(values: Variant) -> Rect2i:
	if not values is Array or values.size() != 4:
		return Rect2i()
	for value in values:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or value != int(value):
			return Rect2i()
	return Rect2i(values[0], values[1], values[2], values[3])

func _distance(a: Color, b: Color) -> float:
	return absf(a.r-b.r) + absf(a.g-b.g) + absf(a.b-b.b)

func _png(path: String, source: Image, region: Rect2i) -> void:
	var image := Image.new()
	if not _check(FileAccess.file_exists(path) and image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK, "Unreadable PNG " + path):
		return
	if not _check(image.get_size() == region.size*3, "Wrong 3x crop size " + path):
		return
	# Check the centre of each sampled 3x3 block against the original,
	# excluding the translucent edge and the presentation background.
	var native_error := 0.
	var flipped_error := 0.
	var samples := 0
	for y in range(0, region.size.y, 4):
		for x in range(0, region.size.x, 4):
			var ink := source.get_pixelv(region.position + Vector2i(x, y))
			if ink.a < .98:
				continue
			var u := x*3+1
			var v := y*3+1
			native_error += _distance(ink, image.get_pixel(u, v))
			flipped_error += _distance(ink, image.get_pixel(image.get_width()-1-u, v))
			samples += 1
	_check(samples > 0 and native_error < flipped_error and native_error < samples*3.*8./255.,
		"Wrong orientation, crop or source for " + path)

func _exported(expected: Array) -> void:
	var path := FOLDER + "poses.json"
	if not _check(FileAccess.file_exists(path), "Export missing at " + path):
		return
	var actual: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not _check(actual is Array and actual.size() == expected.size(), "Expected an ordered array of 19 views"):
		return
	var ids := {}
	var files := {}
	var sheets := {}
	for i in expected.size():
		var view: Dictionary = expected[i]
		var item: Variant = actual[i]
		var label := "View %02d" % (i+1)
		if not _check(item is Dictionary and item.has_all(FIELDS), "Incomplete metadata for " + label):
			continue
		_check(item.id is String and not item.id.strip_edges().is_empty() and not ids.has(item.id), "Invalid or duplicate ID for " + label)
		ids[item.id] = true
		_check(item.title is String and not item.title.strip_edges().is_empty(), "Missing title for " + label)
		_check(item.side == view.side and item.mirror == view.mirror, "Incorrect hand or mirror flag for " + label)
		_check(item.scale == 3, "Expected 3x magnification for " + label)
		if not _check(item.source == view.source and _rect(item.rect) == view.rect, "Wrong atlas or active rectangle for " + label):
			continue
		var crop := _rect(item.crop)
		if not _check(crop.has_area() and Rect2i(Vector2i.ZERO, view.rect.size).encloses(crop), "Invalid cell-local crop for " + label):
			continue
		if not _check(item.file is String and item.file.get_base_dir() == "png" and item.file.ends_with(".png") and not files.has(item.file), "Invalid or duplicate filename for " + label):
			continue
		files[item.file] = true
		if not sheets.has(view.source):
			sheets[view.source] = (load(view.source) as Texture2D).get_image()
		_png(FOLDER+item.file, sheets[view.source], Rect2i(view.rect.position + crop.position, crop.size))

func _run() -> void:
	var left := _base("left")
	var right := _base("right")
	var expected := []
	for i in 4:
		expected.append(left[i])
		expected.append(right[i])
	for trial in ["grasp", "undertow"]:
		var direct := _wrist(trial, false)
		_check(direct == _wrist(trial, true), trial + " must use the same unmarked cells on both wrists")
		expected.append_array(direct)
	_check(expected.size() == 19, "Expected 8 base views, 4 Grasp and 7 Undertow")
	if "--check-only" in OS.get_cmdline_user_args():
		print("Only checking the timelines. Manifest and PNGs skipped.")
	else:
		_exported(expected)
	print("Hand views ", expected.size(), ". Errors ", errors)
	quit(1 if errors else 0)
