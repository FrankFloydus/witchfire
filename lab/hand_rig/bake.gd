extends SceneTree
## Render Gather to a pair of aligned RGBA flipbooks for standard 2D alpha blending.
## Run with Forward+ and --script res://lab/hand_rig/bake.gd -- --test-no-mouse-capture.

const SHEETS := "res://lab/hand_rig/sheets"
const CELL := Vector2i(600, 478)
const SIDE := 6
const FRAMES := SIDE * SIDE
const FPS := 12.0

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture") or DisplayServer.get_name() == "headless":
		push_error("Bake needs a rendering device and -- --test-no-mouse-capture.")
		quit(2)
		return

	# Keep the study camera, lights, sample pattern and rig. Never start the UI.
	var study := preload("res://lab/hand_rig/study.tscn").instantiate()
	var studio := study.get_node_or_null("Stage/Sculpt/Lens/Studio") as SubViewport
	if not studio or studio.size != CELL:
		study.free()
		push_error("Expected a 600 × 478 Studio in study.tscn.")
		quit(1)
		return
	studio.get_parent().remove_child(studio)
	study.free()
	studio.gui_disable_input = true
	studio.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	var clip := studio.get_node_or_null("Turntable/LeftHand/AnimationPlayer") as AnimationPlayer
	var ring := studio.get_node_or_null("Turntable/LeftHand/Sorceress/Skeleton3D/Emerald") as MeshInstance3D
	if not ring or not clip or not clip.has_animation("Gather") or not is_equal_approx(
			clip.get_animation("Gather").length * FPS, FRAMES):
		push_error("Expected the Emerald mesh and a three-second Gather clip.")
		quit(1)
		return

	var overrides: Dictionary[MeshInstance3D, Material] = {}
	for part in ring.get_parent().get_children():
		var mesh := part as MeshInstance3D
		if mesh:
			overrides[mesh] = mesh.material_override
	clip.play("Gather")
	clip.advance(0.0)
	clip.pause()
	await RenderingServer.frame_post_draw
	var atlas := CELL * SIDE
	var palm := Image.create_empty(atlas.x, atlas.y, false, Image.FORMAT_RGBA8)
	var emerald := Image.create_empty(atlas.x, atlas.y, false, Image.FORMAT_RGBA8)
	var black := _flat(Color.BLACK)
	var white := _flat(Color.WHITE)
	var worst_error := 0.0
	for i in FRAMES:
		clip.seek(i / FPS, true)
		ring.visible = false
		var bare := await _capture(studio)
		ring.visible = true
		var worn := await _capture(studio)
		# A white ring against black geometry keeps the depth test, even for
		# parts of the band that disappear behind the moving fingers.
		for mesh in overrides:
			mesh.material_override = white if mesh == ring else black
		var mask := await _capture(studio)
		for mesh in overrides:
			mesh.material_override = overrides[mesh]

		var jewel := _isolate(bare, worn, mask)
		var bounds := jewel.get_used_rect()
		if not bare.get_used_rect().has_area() or not bounds.has_area():
			push_error("Empty layer in frame %d." % i)
			quit(1)
			return
		@warning_ignore("integer_division")
		var origin := Vector2i(i % SIDE, i / SIDE) * CELL
		palm.blit_rect(bare, Rect2i(Vector2i.ZERO, CELL), origin)
		emerald.blit_rect(jewel, Rect2i(Vector2i.ZERO, CELL), origin)
		var check := bare.get_region(bounds)
		check.blend_rect(jewel, bounds, Vector2i.ZERO)
		var error := check.compute_image_metrics(worn.get_region(bounds), false)
		worst_error = maxf(worst_error, error.mean)

	print("Worst mean RGBA error inside the ring bounds was %.4f / 255." % worst_error)
	if worst_error > 1.0:
		push_error("Sprite composite does not match the studio. Check camera, rig and materials.")
		quit(1)
		return
	if (DirAccess.make_dir_recursive_absolute(SHEETS) != OK
			or palm.save_png(SHEETS + "/palm.png") != OK
			or emerald.save_png(SHEETS + "/emerald.png") != OK):
		push_error("Failed to save hand sheets.")
		quit(1)
		return
	print("Baked %d Gather frames at %d fps to %s, %s per sheet." % [FRAMES, FPS, SHEETS, atlas])
	quit()


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func _capture(studio: SubViewport) -> Image:
	await RenderingServer.frame_post_draw
	var image := studio.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _isolate(bare: Image, worn: Image, mask: Image) -> Image:
	var layer := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	for y in CELL.y:
		for x in CELL.x:
			var matte := mask.get_pixel(x, y)
			if matte.r == 0.0:
				continue
			var color := worn.get_pixel(x, y)
			if matte.r < 1.0:
				color = _edge(bare.get_pixel(x, y), color, matte.srgb_to_linear().r)
			layer.set_pixel(x, y, color)
	return layer


func _edge(base: Color, worn: Color, coverage: float) -> Color:
	# MSAA resolves in linear light while CanvasItem blends in sRGB.
	# Solve the inverse blend to avoid a fringe of skin or black.
	var under := worn.lerp(base, base.a)
	var min_alpha := 0.0
	for c in 3:
		if worn[c] < under[c]:
			min_alpha = maxf(min_alpha, (under[c] - worn[c]) / under[c])
		elif worn[c] > under[c]:
			min_alpha = maxf(min_alpha, (worn[c] - under[c]) / (1.0 - under[c]))
	var alpha := maxf(coverage, min_alpha)
	if base.a < 1.0:
		# Two silhouettes can occupy the same MSAA sample. Preserve the
		# combined outline and limit any correction to visible coverage.
		alpha = maxf((worn.a - base.a) / (1.0 - base.a), minf(min_alpha, coverage))
	if alpha <= 0.0:
		return Color.TRANSPARENT
	var color := under + (worn - under) / alpha
	color.a = alpha
	return color
