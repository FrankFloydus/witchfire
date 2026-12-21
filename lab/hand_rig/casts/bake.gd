extends SceneTree
## Godot Forward+ --script res://lab/hand_rig/casts/bake.gd -- --test-no-mouse-capture

const Layout := preload("res://lab/hand_rig/casts/sprites.gd")
const Studio := preload("res://lab/hand_rig/casts/studio.gd")
const OUT := "res://lab/hand_rig/casts/sheets/"
const FULL := Rect2i(Vector2i.ZERO, Layout.CELL)

var studio: Studio
var origins := PackedVector2Array()
var tips := PackedVector2Array()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture") or DisplayServer.get_name() == "headless":
		push_error("Bake needs a rendering device and -- --test-no-mouse-capture.")
		quit(2)
		return
	studio = preload("res://lab/hand_rig/casts/studio.tscn").instantiate()
	root.add_child(studio)
	if studio.size != Layout.CELL or not studio.bind_tips():
		push_error("Check the cast camera and claws.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(OUT) != OK:
		push_error("Could not create " + OUT)
		quit(1)
		return
	await RenderingServer.frame_post_draw
	for page in Layout.PAGES.size():
		if not await _bake_page(page):
			quit(1)
			return
	var anchors := Resource.new()
	anchors.set_meta(&"ring_origins", origins)
	anchors.set_meta(&"fingertips", tips)
	if ResourceSaver.save(anchors, OUT + "anchors.tres") != OK:
		push_error("Could not save cast anchors.")
		quit(1)
		return
	print("Baked %d poses and %d nail tips at %d fps." % [origins.size(), tips.size(), Layout.FPS])
	quit()


func _bake_page(page: int) -> bool:
	var player := studio.player
	var clip := &"Witchfire" if page == 0 else &"Charged"
	var first := Layout.CHARGED_PAGE if page == 2 else 0
	var count := Layout.WITCHFIRE_COUNT if page == 0 else 2 * Layout.CHARGED_PAGE
	var duration := (count - 1) / Layout.FPS
	if not player.has_animation(clip) or not is_equal_approx(player.get_animation(clip).length, duration):
		push_error("Expected %s with duration %.2f s." % [clip, duration])
		return false
	player.play(clip)
	player.advance(0.0)
	player.pause()
	var grid: Vector2i = Layout.GRIDS[page]
	var base := _sheet(grid * Layout.CELL)
	var rings := _sheet(grid * Layout.RING_CELL)
	var worst_error := 0.0
	var extent := Rect2i()
	for i in grid.x * grid.y:
		player.seek((first + i) / Layout.FPS, true)
		studio.ring.visible = false
		var bare := await _capture()
		tips.append_array(studio.fingertips())
		studio.ring.visible = true
		var worn := await _capture()
		# Keep the real depth test so crossed fingers hide the back of the band.
		studio.set_matte(true)
		var mask := await _capture()
		studio.set_matte(false)
		var jewel := _isolate(bare, worn, mask)
		var bounds := jewel.get_used_rect()
		var hand := bare.get_used_rect()
		var padded := bounds.grow(1).size
		if (not hand.has_area() or not bounds.has_area()
				or padded.x > Layout.RING_CELL.x or padded.y > Layout.RING_CELL.y):
			push_error("Invalid layers in %s frame %d, ring bounds %s." % [clip, first + i, bounds])
			return false
		extent = hand if i == 0 else extent.merge(hand)
		var result := bare.get_region(bounds)
		result.blend_rect(jewel, bounds, Vector2i.ZERO)
		var metric := result.compute_image_metrics(worn.get_region(bounds), false)
		worst_error = maxf(worst_error, metric.mean)

		# The ring consumes 1/36 of a hand tile. Store the integer offset
		# from the wrist to reconstruct its original screen position.
		@warning_ignore("integer_division")
		var origin := bounds.get_center() - Layout.RING_CELL / 2
		origin = origin.clamp(Vector2i.ZERO, Layout.CELL - Layout.RING_CELL)
		origins.append(Vector2(origin - Layout.WRIST))
		@warning_ignore("integer_division")
		var cell := Vector2i(i % grid.x, i / grid.x)
		base.blit_rect(bare, FULL, cell * Layout.CELL)
		rings.blit_rect(jewel, Rect2i(origin, Layout.RING_CELL), cell * Layout.RING_CELL)
	print("%s %d–%d, extent %s, worst mean ring error %.4f / 255." %
			[clip, first, first + grid.x * grid.y - 1, extent, worst_error])
	if worst_error > 1.0:
		push_error("The 2D composite does not match the studio.")
		return false
	var prefix := OUT + str(Layout.PAGES[page])
	if base.save_png(prefix + ".png") != OK or rings.save_png(prefix + "_emerald.png") != OK:
		push_error("Could not save " + prefix)
		return false
	return true


func _sheet(size: Vector2i) -> Image:
	return Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)


func _capture() -> Image:
	await RenderingServer.frame_post_draw
	var image := studio.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _isolate(bare: Image, worn: Image, mask: Image) -> Image:
	var layer := _sheet(Layout.CELL)
	for y in Layout.CELL.y:
		for x in Layout.CELL.x:
			var matte := mask.get_pixel(x, y)
			if matte.r == 0.0:
				continue
			var color := worn.get_pixel(x, y)
			if matte.r < 1.0:
				color = _edge(bare.get_pixel(x, y), color, matte.srgb_to_linear().r)
			layer.set_pixel(x, y, color)
	return layer


func _edge(base: Color, worn: Color, coverage: float) -> Color:
	# Invert the sRGB canvas blend at the edges of the linear MSAA resolve.
	var under := worn.lerp(base, base.a)
	var min_alpha := 0.0
	for c in 3:
		if worn[c] < under[c]:
			min_alpha = maxf(min_alpha, (under[c] - worn[c]) / under[c])
		elif worn[c] > under[c]:
			min_alpha = maxf(min_alpha, (worn[c] - under[c]) / (1.0 - under[c]))
	var alpha := maxf(coverage, min_alpha)
	if base.a < 1.0:
		alpha = maxf((worn.a - base.a) / (1.0 - base.a), minf(min_alpha, coverage))
	if alpha <= 0.0:
		return Color.TRANSPARENT
	var color := under + (worn - under) / alpha
	color.a = alpha
	return color
