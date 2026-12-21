extends SceneTree
## Click real controls on the main Play dungeon. No mouse capture, profile or clipboard.
const CATALOG := ["A1", "A2", "A3", "A4", "B2", "C2", "C4", "D2", "E1", "E2", "E3", "E4", "F1", "F2", "F3", "F4"]
const PixelArt = preload("res://game/ui/sights/pixel_art.gd")
const Marks = preload("res://game/ui/sights/sight_marks.gd")
var failures := 0
var game

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)

func _click(control: Control) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = down
		root.push_input(event, true)

func _open() -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	for i in 12:
		await process_frame

func _check_sprites() -> void:
	for id in CATALOG:
		var master := Marks.texture(id)
		for side in [18, 24, 28, 30, 32, 36, 40, 42]:
			var sprite := PixelArt.texture(id, side)
			_check(sprite == PixelArt.texture(id, side), "Uncached sight " + id)
			_check(sprite.get_width() == side and master.get_width() == 512, "Resampled master " + id)
			# Some headless drivers keep no GPU copy of an ImageTexture.
			var image := sprite.get_image()
			if image == null or image.is_empty():
				image = PixelArt._fit(master.get_image().duplicate(), side, id)
			var mid: int = side >> 1
			for i in range(-2, 2):
				for j in range(-2, 2):
					var center := i in [-1, 0] and j in [-1, 0]
					var expected := PixelArt.CORE if center else PixelArt.INK
					_check(image.get_pixel(mid + i, mid + j).to_rgba32() == expected.to_rgba32(), "Core or border " + id)
			if id != "A1":
				var detail := 0
				var peak := 0.
				for y in side:
					for x in side:
						if x >= mid - 2 and x < mid + 2 and y >= mid - 2 and y < mid + 2:
							continue
						var cell := image.get_pixel(x, y)
						peak = maxf(peak, cell.a)
						if cell.a > .4 and cell.r > .25:
							detail += 1
				_check(peak < .9, "Opaque decoration " + id)
				_check(detail >= 8, "Missing ornament " + id)
			var width := image.get_used_rect().size.x
			_check(width == 4 if id == "A1" else width > mid, "Lost silhouette " + id)

func _check_pinprick() -> void:
	# A1 is just a point. Its feedback must remain visible with no other ornament.
	var previous: float = game.display.post.get_shader_parameter("pixels")
	for block in [0., 2., 4., 8.]:
		var retro: bool = block > 0.
		if game.display.retro != retro:
			_key(KEY_V)
		if retro:
			game.display.post.set_shader_parameter("pixels", block)
		await process_frame
		var colors: Array[Color] = []
		for targeting in [false, true]:
			game.player.look_at(game.dungeon.get_node("Entrance/Cantor").global_position)
			game.player._pitch = -.07 if targeting else .9
			for i in 4:
				await process_frame
			_check(game.player.targeting == targeting, "Cantor aim setup")
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var center := frame.get_size() / 2
			colors.append(frame.get_pixelv(center))
		_check(colors[0].g > .64 and colors[0].g - colors[1].g > .21 and colors[1].r > .7, "A1 target feedback %s %s" % [block, colors])
	game.display.post.set_shader_parameter("pixels", previous)

func _proof(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "res://proof/play-sight-%s-%d.png" % [label, root.size.x]
	_check(root.get_texture().get_image().save_png(path) == OK, "Could not save " + path)

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_check_sprites()
	# Simulate a pre-selection profile that has a retired mark equipped.
	set_meta(preload("res://framework/core/tuning_store.gd").CACHE, {"version": 1, "sights": {"id": "D4"}})
	await _open()
	var sights = game.sights.picker
	_check(game.tuning.section("sights").get("id") == "C2", "Stale profile selection")
	var aim: TextureRect = sights.get_node("Ink/Aim")
	var grid := sights.get_node("Picker/Book/Grid") as GridContainer
	for part in ["Sight", "Heart", "HeartShadow"]:
		_check(not game.hud.get_node("Play/Reticle/" + part).visible, "Stock sight still visible")
	_check(game.hud.get_node("Play/Reticle/Charge").is_visible_in_tree(), "Charge ring hidden")
	_check(sights.selected_id == "C2", "Removed sight should fall back to New Moon")
	_check(Marks.NAMES.keys() == CATALOG and Marks.ART.keys() == CATALOG, "Wrong crosshair catalog")
	var ids := grid.get_children().map(func(tile): return String(tile.name))
	_check(grid.columns == 4 and ids == CATALOG, "Expected four rows with stable IDs")
	_check(aim.get_global_rect().get_center().distance_to(root.get_visible_rect().get_center()) < 1., "Off-center aim")
	_check(sights.get_node("Ink").layer > game.player.get_node("Foreground").layer and sights.get_node("Ink").layer < game.display.layer, "Sight bypassed world post")
	var normal_art := aim.texture
	if not game.display.retro:
		_key(KEY_V)
		await process_frame
	var post: ShaderMaterial = game.display.post
	var active: Texture2D = post.get_shader_parameter("sight_ink")
	_check(not aim.visible and post.get_shader_parameter("sight_pitch") > 0. and active.get_width() in [24, 32], "Missing pixel art pass")
	if DisplayServer.get_name() != "headless":
		var expected := 32 if root.size.x == 1920 else 24
		if root.size.x in [1024, 1280, 1920]:
			_check(active.get_width() == expected and post.get_shader_parameter("sight_pitch") == 1., "Wrong sight size for " + str(root.size))
	_key(KEY_K)
	await process_frame
	_check(paused and grid.is_visible_in_tree() and not aim.visible, "K opens and pauses")
	_check(post.get_shader_parameter("sight_pitch") == 0., "Duplicate sight in the collection")
	if DisplayServer.get_name() != "headless":
		await _proof("grid-retro")
	var toggle := sights.get_node("Picker/Book/Retro") as Button
	_check(toggle.button_pressed and grid.get_node("C2/Glyph").texture == active, "Grid has wrong style")
	_click(toggle)
	await process_frame
	_check(paused and not game.display.retro and grid.get_node("C2/Glyph").texture == normal_art, "Retro mouse toggle")
	_key(KEY_V)
	await process_frame
	_check(paused and game.display.retro and toggle.button_pressed, "Retro keyboard toggle")
	_key(KEY_ESCAPE)
	_check(not paused and not aim.visible and post.get_shader_parameter("sight_pitch") > 0., "No sight after dismiss")
	_key(KEY_K)
	_key(KEY_V)
	await process_frame
	_check(paused and not game.display.retro and aim.texture == normal_art, "Retro must use the same source")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://proof/fire-picker-%d.png" % root.size.x)
	_key(KEY_ESCAPE)
	_check(not paused and not game.sights.choosing, "Escape did not resume")
	_check(not aim.visible and post.get_shader_parameter("sight_pitch") < 0. and post.get_shader_parameter("sight_ink") == normal_art, "Native sight missing or drawn twice")
	if DisplayServer.get_name() != "headless" and root.size.x in [1024, 1280, 1920]:
		_check(post.get_shader_parameter("sight_pitch") == -float(active.get_width()), "Switching Retro resized the sight")
	_key(KEY_ESCAPE)
	_check(paused, "Free cursor must pause play")
	_click(game.get_node("PlaySights/Open"))
	await process_frame
	_check(game.sights.choosing, "Header did not open")
	_click(sights.get_node("Picker/Book/Close"))
	_check(paused and not game.sights.choosing, "Close discarded free cursor state")
	_key(KEY_ESCAPE)
	_check(not paused, "Free cursor did not resume")
	for button in grid.get_children():
		var id := String(button.name)
		_check(game.sights.collection.rewards.is_open(id) == (id == "C2"), "Initial access " + id)
		_key(KEY_K)
		await process_frame
		_click(button)
		await process_frame
		_check(not paused and aim.texture == Marks.texture(id) and aim.texture.get_width() == 512, "Master " + id)
		_check(post.get_shader_parameter("sight_ink") == aim.texture and post.get_shader_parameter("sight_pitch") < 0., "Missing native trial " + id)
		_check(sights.selected_id == "C2" and game.tuning.section("sights").get("id") == "C2", "Trial was equipped")
		_check(game.player._buttons == 0 and not game.player.awake, "Tile fired a spell")
		if id == "B2" and DisplayServer.get_name() != "headless":
			await _proof("trial-native")
			_key(KEY_V)
			await _proof("trial-retro")
			_key(KEY_V)
		sights.set_state(true, game.display.retro)
		_check(aim.material.get_shader_parameter("targeting") == true and post.get_shader_parameter("sight_target") == true, "No target change on " + id)
	_check(sights.trying == "F4", "No preview")
	_key(KEY_V)
	await process_frame
	active = post.get_shader_parameter("sight_ink")
	_check(active == PixelArt.texture("F4", active.get_width()), "Lost trial on toggle")
	for key in [KEY_TAB, KEY_M, KEY_R]:
		_key(key)
		_check(paused and post.get_shader_parameter("sight_pitch") == 0., "Crosshair over a panel")
		_key(KEY_K)
		_check(not game.sights.choosing and not game.sights.get_node("Open").visible, "Overlapping menus")
		sights._process(20.)
		_check(sights.trying == "F4", "Paused trial expired")
		_key(KEY_ESCAPE)
		_check(not paused and post.get_shader_parameter("sight_pitch") > 0., "Sight did not return after panel")
	sights._process(14.5)
	_check(sights.trying == "F4", "Preview ended early")
	sights._process(.6)
	_check(sights.trying.is_empty() and aim.texture == normal_art and post.get_shader_parameter("sight_ink") == PixelArt.texture("C2", active.get_width()), "Preview did not restore equipped sight")
	# Stay behind cover for the interface checks, with the original opponents asleep.
	game.player.awakened.disconnect(game._start)
	game.player._turn(Vector2(-1.3, .12))
	var hands = game.atelier
	hands.equip("left", hands.KINDS.find("sustained"))
	hands.equip("right", hands.KINDS.find("snap"))
	game.player.trigger(2, true)
	for i in 33:
		await physics_frame
	_check(hands.focus.left.jet.visible, "No emission to cancel")
	_key(KEY_K)
	await process_frame
	_check(paused and not hands.focus.left.emitting and not hands.focus.left.jet.visible, "Spell in menu")
	_key(KEY_TAB)
	_check(game.sights.choosing and not hands.selecting and not hands.picker.visible, "Spellbook over the grid")
	_key(KEY_K)
	_check(not paused and hands.picker.visible and not hands.focus.left.emitting, "Resumed casting")
	var counts: Dictionary = game.sights.collection.rewards.snapshot()
	_check(counts["witchfire"] == 0 and counts["void"] == 0, "Preview or wall counted as hit")
	var warden = game.dungeon.get_node("Entrance/Warden")
	var health: int = warden.hp
	game.controls._toggle_overlay(true)
	var direction: Vector3 = warden.get_node("Chest").global_position - game.player.eye.global_position
	game.player._turn(Vector2(game.player.rotation.y - atan2(-direction.x, -direction.z),
			game.player._pitch - atan2(direction.y, Vector2(direction.x, direction.z).length())))
	for i in 4: await physics_frame
	game.player.trigger(2, true)
	for i in 33: await physics_frame
	game.player.trigger(1, true)
	for i in 90: await physics_frame
	game.player.cancel()
	counts = game.sights.collection.rewards.snapshot()
	_check(counts["wardens"] == 1 and counts["mixed"] == 1 and counts["kills"] == 1, "Real hit and death signals %s" % counts)
	var report: Dictionary = game.telemetry.snapshot()
	_check(report.left.damage > 0 and report.right.damage > 0 and report.total.damage == health,
			"Beam and projectile damage attribution")
	_check(game.sights.collection.rewards.is_open("A1") and sights.get_node("Unlock").visible, "Pinprick reward missing")
	_key(KEY_K)
	await process_frame
	_click(grid.get_node("A1"))
	await process_frame
	_check(sights.selected_id == "A1" and sights.trying == "", "Earned mark was not equipped")
	if DisplayServer.get_name() != "headless":
		await _check_pinprick()
	var video: Dictionary = game.tuning.section("video")
	game._finish(true)
	_check(game.sights.collection.rewards.is_open("E3") and not aim.visible and post.get_shader_parameter("sight_pitch") == 0., "Escape grant or hidden reticle")
	paused = false
	game.queue_free()
	for i in 3:
		await process_frame
	await _open()
	_check(game.sights.picker.selected_id == "A1" and game.sights.collection.rewards.is_open("E3") and video == game.tuning.section("video"), "Reload lost tuning")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Mouse captured")
	game.queue_free()
	for i in 6:
		await process_frame
	# A portable profile may have a valid choice before this PC has any progression.
	remove_meta(preload("res://game/ui/sights/sight_collection.gd").CACHE)
	set_meta(preload("res://framework/core/tuning_store.gd").CACHE, {"version": 1, "sights": {"id": "E2"}})
	await _open()
	_check(game.sights.picker.selected_id == "E2" and game.sights.collection.rewards.is_open("E2"), "Missing saved Thornbind")
	if DisplayServer.get_name() != "headless":
		await _proof("saved")
	_check(not game.sights.collection.rewards.is_open("F4"), "Carried mark granted unrelated Ward")
	_key(KEY_K)
	await process_frame
	_click(game.sights.picker.get_node("Picker/Book/Grid/C2"))
	await process_frame
	_check(game.sights.picker.selected_id == "C2" and not paused, "Failed to change carried sight")
	_key(KEY_K)
	game._finish(false)
	_check(not game.sights.choosing and not game.sights.collection.rewards.is_open("E3"), "Defeat or paused picker leak")
	game.queue_free()
	paused = false
	for i in 3: await process_frame
	await _open()
	_check(game.sights.picker.selected_id == "C2" and game.sights.collection.rewards.is_open("E2"), "Lost portable mark after switch")
	game.queue_free()
	# Retire the last dungeon's real-time audio on fast Forward+ runs.
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	print("Play sights, 16 masters, Retro, trial, mixed kill, escape and reload. Errors = ", failures)
	quit(1 if failures else 0)
