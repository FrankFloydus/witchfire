extends SceneTree
## Check the runtime wardrobe, then compare unscaled crops from Play with Retro off and on.
const FITS := preload("res://game/characters/witch/atelier/paint/BAKE_Wardrobe.json")
const OUT := "res://proof/robe_bases/"
const SAMPLES := ["vest2", "vest14", "vest42", "vest50", "vest65", "vest67", "vest71", "vest84", "vest94", "vest113"]
const RITUAL := ["vest82", "vest83", "vest84", "vest85", "vest86", "vest87", "vest88", "vest89", "vest90"]
const SHADOW := ["ragged", "vest84", "vest128"]
const STRENGTH := &"sleeve_shadow_strength"
const LABEL := 190
const HEADER := 44
const GAP := 6
var sample_ids := SAMPLES
var game
var bases := {}
var catalog := {}
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		if errors < 8:
			push_error(message)
		errors += 1

func _validate() -> void:
	for item in FITS.data.catalog.robes:
		catalog[item.id] = item
		if item.rarity == "base":
			_check(not bases.has(item.id), "Duplicate " + item.id)
			bases[item.id] = item
	_check(bases.size() == 124, "Expected 124 base IDs")
	for id in SAMPLES:
		_check(bases.has(id), "Missing sample " + id)
	var tiles := {}
	var regions := {}
	var placements := 0
	for side: String in ["left", "right"]:
		var wrist = game.atelier.paint.get_node(side.capitalize() + "/Wardrobe")
		var poses := 0
		for pose: String in FITS.data.poses:
			if not pose.ends_with("-" + side):
				continue
			poses += 1
			var cel: Dictionary = FITS.data.poses[pose]
			for id: String in bases:
				var name := id + "-" + side
				var key: String = cel.get("sleeveTiles", {}).get(id, name)
				var matrix: Array = cel.sleeves.get(id, [])
				if matrix.size() != 6 or FITS.data.cloth.get(key, []).size() not in [4, 5]:
					_check(false, "Missing fit or tile for %s on %s" % [id, pose])
					continue
				wrist.dress(pose.trim_suffix("-" + side), side, id, {})
				if wrist._layers.size() != 1 or wrist._cloth_index != 0:
					_check(false, "Expected cloth alone for %s on %s" % [id, pose])
					continue
				var layer: Dictionary = wrist._layers[0]
				var fit: Transform2D = layer.placement
				_check(fit.is_finite() and not is_zero_approx(fit.determinant()), "Bad fit for %s on %s" % [id, pose])
				placements += 1
				# A rolled pose may have its own tile. Sharing within the same sleeve is valid.
				if tiles.has(key):
					_check(tiles[key] == name, "Shared tile " + key + " on " + name)
					continue
				tiles[key] = name
				var page: int = layer.page
				var region: Rect2 = layer.region
				if page < 0 or page >= wrist.pages.textures.size() or not wrist.pages.textures[page]:
					_check(false, "Missing atlas page for " + key)
					continue
				var bounds := Rect2(Vector2.ZERO, wrist.pages.textures[page].get_size())
				_check(region.has_area() and bounds.encloses(region), "Invalid region for " + key)
				if not regions.has(page):
					regions[page] = {}
				for other in regions[page]:
					_check(not region.intersects(regions[page][other]), "Overlapping tiles %s and %s" % [key, other])
				regions[page][key] = region
		_check(poses == 15, "Expected 15 drawings on " + side)
	print("Base robes ", bases.size(), ", placements ", placements, ", cloth regions ", tiles.size())

func _titles(canvas: Node2D, photo: Texture2D, pose: String, crop: Vector2i) -> void:
	canvas.draw_texture(photo, Vector2.ZERO)
	var font := ThemeDB.fallback_font
	var gold := Color("efc88b")
	canvas.draw_string(font, Vector2(16, 29), pose.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, gold)
	var headings := ["Native   /   L", "Native   /   R", "Retro   /   L", "Retro   /   R"]
	if sample_ids == SHADOW:
		headings = ["L   /   Before", "L   /   Contact shadow", "R   /   Before", "R   /   Contact shadow"]
	for col in 4:
		var x := LABEL + col * (crop.x + GAP)
		canvas.draw_string(font, Vector2(x, 29), headings[col], HORIZONTAL_ALIGNMENT_CENTER, crop.x, 16, gold)
	for i in sample_ids.size():
		var y := HEADER + i * (crop.y + GAP) + crop.y / 2
		canvas.draw_string(font, Vector2(16, y - 3), catalog[sample_ids[i]].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
		canvas.draw_string(font, Vector2(16, y + 20), sample_ids[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)

func _shadow_pair(sheet: Image, i: int, crop: Vector2i, pose: String) -> void:
	# Capture the same paused wrists twice. Null restores the shader default.
	var sprites: Array = game.atelier.paint._sprites
	for sprite in sprites:
		sprite.material.set_shader_parameter(STRENGTH, 0.)
	await RenderingServer.frame_post_draw
	var before := root.get_texture().get_image()
	for sprite in sprites:
		sprite.material.set_shader_parameter(STRENGTH, null)
	await RenderingServer.frame_post_draw
	var after := root.get_texture().get_image()
	before.convert(sheet.get_format())
	after.convert(sheet.get_format())
	for side in 2:
		var origin := Vector2i((before.get_width() - crop.x) * side, before.get_height() - crop.y)
		var dest := Vector2i(LABEL + 2 * side * (crop.x + GAP), HEADER + i * (crop.y + GAP))
		sheet.blit_rect(before, Rect2i(origin, crop), dest)
		sheet.blit_rect(after, Rect2i(origin, crop), dest + Vector2i(crop.x + GAP, 0))
		var darker := 0
		var lighter := 0
		for y in range(origin.y, origin.y + crop.y):
			for x in range(origin.x, origin.x + crop.x):
				var delta := before.get_pixel(x, y).get_luminance() - after.get_pixel(x, y).get_luminance()
				if delta > .01:
					darker += 1
				elif delta < -.01:
					lighter += 1
		var label := "%s %s %s" % [pose, sample_ids[i], sprites[side].name]
		print(label, " darker pixels ", darker, ", lighter ", lighter)
		_check(darker > 0 and darker < crop.x * crop.y * .05, "Expected local shading on " + label)
		_check(lighter < darker, "Expected darker seam on " + label)

func _sheet(pose: String, crop: Vector2i, mode_name := "") -> void:
	var size := Vector2i(LABEL + 4 * (crop.x + GAP), HEADER + sample_ids.size() * (crop.y + GAP))
	var sheet := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("141317"))
	paused = true
	var expected := "ward_seal" if pose == "ward" else "rest"
	_check(game.atelier.paint._active == [expected, expected], "Expected paired " + pose)
	if sample_ids == SHADOW:
		game.display.retro = mode_name == "retro"
		game.display.post.set_shader_parameter("retro", game.display.retro)
	for i in sample_ids.size():
		game.atelier.picker.chosen.emit(-1, catalog[sample_ids[i]])
		_check(game.atelier.robe == sample_ids[i], "Picker failed for " + sample_ids[i])
		for wrist in game.atelier.paint._wardrobes:
			_check(wrist.visible and wrist._layers.size() == 1 and wrist._cloth_index == 0, "Expected only " + sample_ids[i])
		if sample_ids == SHADOW:
			await _shadow_pair(sheet, i, crop, pose + " " + mode_name)
			continue
		for mode in 2:
			game.display.retro = bool(mode)
			game.display.post.set_shader_parameter("retro", bool(mode))
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			if frame.get_format() != sheet.get_format():
				frame.convert(sheet.get_format())
			for side in 2:
				var origin := Vector2i((frame.get_width() - crop.x) * side, frame.get_height() - crop.y)
				var dest := Vector2i(LABEL + (2 * mode + side) * (crop.x + GAP), HEADER + i * (crop.y + GAP))
				sheet.blit_rect(frame, Rect2i(origin, crop), dest)
	# Titles stay outside the captured pixels and bypass the Retro pass.
	var view := SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := Node2D.new()
	var title := pose if mode_name.is_empty() else pose + " / " + mode_name
	canvas.draw.connect(_titles.bind(canvas, ImageTexture.create_from_image(sheet), title, crop))
	view.add_child(canvas)
	root.add_child(view)
	await RenderingServer.frame_post_draw
	var filename := ("ritual-" if sample_ids == RITUAL else "") + pose
	if sample_ids == SHADOW:
		filename = "shadow-" + pose + "-" + mode_name
	_check(view.get_texture().get_image().save_png(OUT + filename + ".png") == OK, "Save " + filename)
	view.queue_free()
	paused = false

func _run() -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.player.awakened.disconnect(game._start)
	_validate()
	if DisplayServer.get_name() != "headless":
		_check(root.size == Vector2i(1280, 720), "Use --resolution 1280x720 to preserve the wrist crops")
	if not errors and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		game.atelier.picker.equipped_robe.hide()
		# The test guard isolates storage. Apply the project's framing and video in memory.
		var profile: Dictionary = preload("res://data/tuning/TUN_Game.json").data
		var hands: Dictionary = profile.get("hands", {})
		game.atelier.paint.set_hand_framing(hands.get("height", 0), hands.get("angle", 0), hands.get("spacing", 0))
		var video: Dictionary = profile.get("video", {})
		game.display.low = video.get("low", game.display.low)
		game.display.nearest = video.get("nearest", game.display.nearest)
		game.display.refresh()
		for key in ["pixels", "levels", "dither"]:
			if video.has(key):
				game.display.post.set_shader_parameter(key, video[key])
		for i in 12:
			await physics_frame
		await _sheet("rest", Vector2i(300, 168))
		sample_ids = RITUAL
		await _sheet("rest", Vector2i(300, 168))
		sample_ids = SHADOW
		for mode in ["native", "retro"]:
			await _sheet("rest", Vector2i(300, 168), mode)
		for side in game.atelier.HANDS:
			game.atelier.equip(side, game.atelier.KINDS.find("ward"))
		game.player.trigger(1, true)
		game.player.trigger(2, true)
		for i in 41:
			await physics_frame
		_check(game.atelier.focus.left.guarding and game.atelier.focus.right.guarding, "Expected paired Ward")
		for mode in ["native", "retro"]:
			await _sheet("ward", Vector2i(384, 228), mode)
		sample_ids = RITUAL
		await _sheet("ward", Vector2i(384, 228))
		sample_ids = SAMPLES
		await _sheet("ward", Vector2i(384, 228))
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	# Let the real-time Dummy mixer release the dungeon drone.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Robe bases. Errors ", errors)
	quit(1 if errors else 0)
