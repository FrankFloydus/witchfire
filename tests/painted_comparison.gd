extends SceneTree
## 1280 × 720, Forward+. Compare *the same* pixels at a frozen time, toggling
## only the jewelry. Allow for the screen glow around reflective metal.
var bench
var errors := 0
var checks := 0
var outside := 0
var gem_samples := 0
var full_samples := 0
const GEM := [Vector2(299,98), Vector2(305,83), Vector2(277,129)]
const PIVOT := [Vector2(175,275), Vector2(175,268), Vector2(175,316), Vector2(130,364)]
const SEATS := [
	[Vector2(339,124), Vector2(356,204)],
	[Vector2(354,117), Vector2(382,226)],
	[Vector2(179,181), Vector2(225,140), Vector2(335,165), Vector2(381,276)],
	[Vector2(349,291), Vector2(397,307), Vector2(450,502)],
]

func _initialize() -> void:
	_run.call_deferred()

func _check(test: bool, message: String) -> void:
	if not test:
		errors += 1
		push_error(message)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	bench._input(event)

func _compare(name: String, pose: int) -> void:
	var player = bench.trial
	var reference = bench.original
	var ink: ShaderMaterial = player.hands.ink[0]
	var wrist: Transform2D = reference.wrist.global_transform
	wrist.origin.x += 624.0
	_check(wrist.is_equal_approx(player.wrist.global_transform), name + " wrist drift")
	_check(ink.get_shader_parameter(&"pose") == pose, name + " wrong pose")
	_check(player.spark.visible == reference.spark.visible, name + " release drift")
	for field in [&"heat", &"points", &"radiance", &"clock", &"classic", &"pose"]:
		_check(ink.get_shader_parameter(field) == reference.hands.ink[0].get_shader_parameter(field),
			name + " changed " + str(field))
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var actual := root.get_texture().get_image()
	_check(actual.save_png("res://proof/painted-" + name + ".png") == OK, "Save " + name)
	# Compare against the actual game material in the same screen location.
	# This also catches unrelated changes to the trial shader or its inputs.
	var rect: ColorRect = player.wrist.get_node("Paint")
	rect.material = reference.hands.ink[0]
	await RenderingServer.frame_post_draw
	var original := root.get_texture().get_image()
	rect.material = ink
	var altered := 0
	var stray := 0
	var stone := 0
	var inverse := wrist.affine_inverse()
	for y in range(112, 590):
		for x in range(652, 1252):
			var a := actual.get_pixel(x,y)
			var b := original.get_pixel(x,y)
			if a == b:
				continue
			altered += 1
			var p: Vector2 = inverse * Vector2(x,y) + PIVOT[pose]
			if pose == 3:
				p *= 1672. / 1024.
			elif p.distance_to(GEM[pose]) <= 16.:
				stone += 1
			var near := false
			for c: Vector2 in SEATS[pose]:
				if p.distance_to(c) <= (100. if pose == 3 else 73.):
					near = true
					break
			if not near:
				stray += 1
	if pose != 3:
		var center: Vector2 = wrist * (GEM[pose] - PIVOT[pose])
		_check(Rect2(652,112,600,478).grow(-16).has_point(center), "Gem outside crop")
		gem_samples += 1
		_check(stone == 0, name + " altered the painted emerald, pixels " + str(stone))
	_check(altered > 20, name + " no jewelry change visible")
	_check(stray == 0, name + " differs outside the sockets and glow, pixels " + str(stray))
	checks += 1
	outside += stray
	print(name," changed ",altered," outside ",stray)


# The raw painting swaps the index and thumb ornaments in Clasp and
# Channel. Kill spell light before testing pigment so green fire cannot
# register as a stone. These arrays use native pose coordinates.
const SILVER := [Vector2(339,121), Vector2(354,117), Vector2(335,155), Vector2(359,295)]
# Rest and Clasp use the owner's pink and orange guides respectively,
# mapped back into the 1024 x 1536 atlas. Push and Channel are estimates.
# Each vector holds two points on the bone, independent of the jewel UVs.
const THUMB_BONES := [
	Vector4(273.29,229.72,436.29,170.43),
	Vector4(301.81,241.55,415.59,224.95),
	Vector4(361,279,406,266),
	Vector4(425,518.5,500,472.5),
]
const THUMB := [Vector2(359,199), Vector2(386,229), Vector2(385,274), Vector2(463,497)]
const WRONG_GEM := [Vector2.ZERO, Vector2(350,103), Vector2.ZERO, Vector2(335,277)]

func _sample(art: Image, pose: int, center: Vector2, radius: float, other: Image = null) -> int:
	var scale := (1024. / 1672.) if pose == 3 else 1.
	var wrist: Transform2D = bench.trial.wrist.global_transform
	var c: Vector2 = wrist * (center * scale - PIVOT[pose])
	var count := 0
	for y in range(floori(c.y - radius), ceili(c.y + radius)):
		for x in range(floori(c.x - radius), ceili(c.x + radius)):
			if c.distance_to(Vector2(x+.5,y+.5)) > radius:
				continue
			var a := art.get_pixel(x,y)
			if other:
				var b := other.get_pixel(x,y)
				if maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))) > .075:
					count += 1
			elif minf(a.g-a.r, a.g-a.b) > .035:
				count += 1
	return count

func _thumb_transform(pose: int) -> Transform2D:
	var unit := 1024. / 1672. if pose == 3 else 1.
	return bench.trial.wrist.global_transform * Transform2D(Vector2.RIGHT * unit, Vector2.DOWN * unit, -PIVOT[pose])

func _thumb_axis(pose: int) -> Vector2:
	var line: Vector4 = THUMB_BONES[pose]
	return Vector2(line.z-line.x, line.w-line.y).normalized()

func _thumb_error(art: Image, pose: int) -> float:
	var transform := _thumb_transform(pose)
	var c: Vector2 = transform * THUMB[pose]
	var centroid := Vector2.ZERO
	var area := 0
	# Include the old edge seat so two green stones cannot pass as one.
	for y in range(floori(c.y)-20, ceili(c.y)+20):
		for x in range(floori(c.x)-20, ceili(c.x)+20):
			var color := art.get_pixel(x,y)
			# Exclude cold cyan rim light on silver from the green pigment.
			if color.g > color.b * 1.13 + .016 and color.g > color.r * 1.16 + .024:
				centroid += Vector2(x+.5,y+.5)
				area += 1
	_check(area > 20, "No measurable thumb emerald")
	var gem := transform.affine_inverse() * (centroid / maxf(area, 1))
	var line: Vector4 = THUMB_BONES[pose]
	return absf(_thumb_axis(pose).cross(gem - Vector2(line.x,line.y))) * transform.x.length()

func _check_rest(variant: String) -> void:
	# Compare the artwork at identical screen coordinates before bloom
	# spreads the corrected highlights onto nearby skin.
	var display: ColorRect = bench.get_node("Display")
	var rect: ColorRect = bench.trial.wrist.get_node("Paint")
	var ink := rect.material
	display.hide()
	await RenderingServer.frame_post_draw
	var art := root.get_texture().get_image()
	rect.material = bench.original.hands.ink[0]
	await RenderingServer.frame_post_draw
	var source := root.get_texture().get_image()
	rect.material = ink
	display.show()
	var local := _thumb_transform(0).affine_inverse()
	var stray := 0
	for y in range(112,590):
		for x in range(652,1252):
			if art.get_pixel(x,y) != source.get_pixel(x,y) and (local * Vector2(x+.5,y+.5)).distance_to(THUMB[0]) > 37.:
				stray += 1
	_check(stray == 0, variant + " changed outside the thumb")

func _full_set(variant: String, pose: int) -> void:
	var ink: ShaderMaterial = bench.trial.hands.ink[0]
	var single: Image
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		single = root.get_texture().get_image()
	_key(KEY_K)
	_check(ink.get_shader_parameter("painted_set") and not ink.get_shader_parameter("show_original"), variant + " bypass")
	_key(KEY_E)
	_check(ink.get_shader_parameter("equipped"), variant + " lost E preference in full set")
	if single:
		await RenderingServer.frame_post_draw
		var art := root.get_texture().get_image()
		_check(art.save_png("res://proof/painted-set-" + variant + ".png") == OK, "Save " + variant)
		var band := _sample(art,pose,SILVER[pose],10.,single)
		var thumb := _sample(art,pose,THUMB[pose],8.)
		var error := _thumb_error(art,pose)
		_check(error < 1.5, "%s thumb off axis by %.2f screen pixels" % [variant,error])
		var index := _sample(art,pose,SILVER[pose],10.)
		_check(band > 25, variant + " missing silver on index")
		_check(thumb > 8, variant + " missing thumb stone")
		_check(index < 8, variant + " green stone on index")
		if pose == 0:
			await _check_rest(variant)
		elif pose == 2:
			for extra in [Vector2(179,181), Vector2(225,142)]:
				_check(_sample(art,pose,extra,11.,single) == 0, variant + " extra band in Push")
		else:
			_check(_sample(art,pose,WRONG_GEM[pose],6.) < 6, variant + " legacy index stone")
		if pose < 3:
			_check(_sample(art,pose,GEM[pose],11.,single) == 0, variant + " middle ring drift")
		else:
			_check(_sample(art,pose,Vector2(407,312),6.,single) == 0, variant + " occlusion drift")
		full_samples += 1
		print("%s full set, thumb axis %.2f px" % [variant,error])
	_key(KEY_K)
	_check(not ink.get_shader_parameter("painted_set") and ink.get_shader_parameter("equipped"), "K round trip")

# Show the same native guide in both panes, leaving the stone uncovered.
func _thumb_proof() -> void:
	if DisplayServer.get_name() == "headless":
		return
	bench.get_node("Desk/Retro").button_pressed = false
	bench.get_node("Desk/Effects").button_pressed = false
	_key(KEY_K)
	for pose in 4:
		bench.select(pose == 3)
		bench.seek([0., .04, .115, .83][pose])
		var line: Vector4 = THUMB_BONES[pose]
		var axis := _thumb_axis(pose)
		var base := Vector2(line.x,line.y)
		var unit := 1024. / 1672. if pose == 3 else 1.
		var pivot: Vector2 = (base + axis * axis.dot(THUMB[pose] - base)) * unit - PIVOT[pose]
		var guides: Array[Line2D] = []
		for player in [bench.original, bench.trial]:
			var wrist: Node2D = player.wrist
			var panel: Control = player.get_parent()
			player.scale *= 3.1 / wrist.global_transform.x.length()
			player.global_position += panel.global_position + panel.size*.5 - wrist.to_global(pivot)
			player.show_at(bench.elapsed, false, false)
			for side in [-1,1]:
				var guide := Line2D.new()
				guide.points = PackedVector2Array([pivot + axis * side * 16., pivot + axis * side * 79.])
				guide.width = .7
				guide.antialiased = true
				guide.default_color = Color(1.,.38,.05,.95) if pose == 1 else Color(1.,.24,.57,.88)
				wrist.add_child(guide)
				guides.append(guide)
		await RenderingServer.frame_post_draw
		var proof := root.get_texture().get_image().get_region(Rect2i(28,72,1224,518))
		var suffix: String = ["","-clasp","-push","-channel"][pose]
		_check(proof.save_png("res://proof/painted-thumb-axis" + suffix + ".png") == OK, "Save thumb proof")
		for guide in guides:
			guide.queue_free()

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	bench = preload("res://lab/painted_casts/compare.tscn").instantiate()
	root.add_child(bench)
	await process_frame
	var ink: ShaderMaterial = bench.trial.hands.ink[0]
	_check(ink != bench.original.hands.ink[0], "Shared paint")
	for retro in [false,true]:
		var suffix := "-retro" if retro else ""
		bench.get_node("Desk/Retro").button_pressed = retro
		bench.select(false)
		bench.seek(0.)
		await _compare("rest" + suffix, 0)
		bench.seek(.04)
		await _compare("clasp" + suffix, 1)
		_key(KEY_M)
		await _compare("witchfire" + suffix, 2)
		_key(KEY_2)
		bench.seek(bench.original.gather)
		await _compare("channel" + suffix, 3)
		_key(KEY_M)
		await _compare("dual" + suffix, 2)
		_key(KEY_LEFT)
		_check(is_equal_approx(bench.elapsed, bench.original.release - 1./60.), "Back step")
		_key(KEY_RIGHT)
		_check(is_equal_approx(bench.elapsed, bench.original.release), "Forward step")
	_key(KEY_E)
	_check(not ink.get_shader_parameter(&"equipped"), "Unequip")
	_key(KEY_E)
	_key(KEY_L)
	_key(KEY_F)
	_key(KEY_1)
	_key(KEY_HOME)
	await _compare("lit", 0)
	_check(ink.get_shader_parameter("equipped") and ink.get_shader_parameter("radiance")[3].x > 0., "Equip or key light")
	for retro in [false,true]:
		var suffix := "-retro" if retro else ""
		bench.get_node("Desk/Retro").button_pressed = retro
		bench.select(false)
		bench.seek(0.)
		await _full_set("rest" + suffix, 0)
		bench.seek(.04)
		await _full_set("clasp" + suffix, 1)
		bench.select(true)
		bench.seek(bench.original.gather)
		await _full_set("channel" + suffix, 3)
		_key(KEY_M)
		await _full_set("release" + suffix, 2)
	await _thumb_proof()
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	bench.queue_free()
	await process_frame
	print("Painted comparisons ",checks,", emerald checks ",gem_samples,", full sets ",full_samples,", changed outside sockets and glow ",outside,", errors ",errors)
	quit(1 if errors else 0)
