extends SceneTree
## Inspect the saved skin offline, then the actual rendered artwork in Forward+.
var desk
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	desk._input(event)

func _rig(skin, nails: Array) -> void:
	var mesh: Polygon2D = skin.paint
	var skeleton: Skeleton2D = mesh.get_node(mesh.skeleton)
	var points := mesh.polygon
	var faces := mesh.polygons
	var bones: Array[Bone2D] = []
	var bind: Array[Transform2D] = []
	var weights: Array[PackedFloat32Array] = []
	for b in mesh.get_bone_count():
		var bone: Bone2D = skeleton.get_node(mesh.get_bone_path(b))
		bones.append(bone)
		bind.append(bone.get_skeleton_rest().affine_inverse())
		weights.append(mesh.get_bone_weights(b))
	_check(bones.size()==6, "Expected fixed palm and five moving joints")
	for j in points.size():
		var total := 0.
		for w in weights:
			total += w[j]
		_check(is_equal_approx(total,1.),"Invalid skin weights at vertex %d" % j)
	var tips := [&"Palm/Index/Tip",&"Palm/Middle/Tip",&"Palm/Thumb"]
	var last := Vector3.ZERO
	for mode in [1,2]:
		var peak := Vector3.ZERO
		var ratios := 1.
		var posed := points.duplicate()
		var seconds: float = skin.player.get_animation(skin.CLIPS[mode]).length
		var frames := ceili(seconds * 60.)
		for i in frames + 1:
			# Sample the last displayed frame as well as the wrapped start.
			var t := seconds - 1. / 60. if i == frames - 1 else seconds * i / frames
			skin.show_at(mode, t)
			var transforms: Array[Transform2D] = []
			for b in bones.size():
				var rel := skeleton.global_transform.affine_inverse() * bones[b].global_transform
				transforms.append(rel * bind[b])
			for j in tips.size():
				var bone := skeleton.get_node(NodePath(tips[j])) as Bone2D
				var p: Vector2 = nails[j]
				var travel := p.distance_to(transforms[bones.find(bone)] * p)
				if i == frames - 1:
					_check(travel < .25, "Visible jump at end of gesture")
				elif i == 0 or i == frames:
					_check(travel < .001, "Non-neutral start")
				peak[j] = maxf(peak[j],travel)
			for j in points.size():
				var q := Vector2.ZERO
				for b in bones.size():
					if weights[b][j] > 0.:
						q += (transforms[b]*points[j]) * weights[b][j]
				posed[j] = q
			for tri: PackedInt32Array in faces:
				var a := tri[0]
				var b := tri[1]
				var c := tri[2]
				var area := (points[b]-points[a]).cross(points[c]-points[a])
				if area <= 0.:
					_check(false,"Degenerate bind")
					return
				ratios = minf(ratios,(posed[b]-posed[a]).cross(posed[c]-posed[a])/area)
		_check(ratios > .12,"Collapsed or inverted skin triangles")
		_check(peak.x > last.x and peak.y > last.y and peak.z > last.z,"Motion levels")
		_check(peak.x < 25. and peak.y < 21. and peak.z < 4.,"Excessive finger travel")
		print(skin.CLIPS[mode]," index/middle/thumb travel ",peak,", minimum signed area ratio ",ratios)
		last = peak

func _shot(t: float, name := "") -> Image:
	desk.seek(t)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if name:
		_check(image.save_png("res://proof/idle-"+name+".png")==OK,"Save "+name)
	return image

func _pair_paint() -> void:
	for retro in [false, true]:
		if retro:
			_key(KEY_R)
		var suffix := "-retro" if retro else ""
		var neutral := await _shot(0.)
		var left := await _shot(1.63, "pair-left" + suffix)
		var right := await _shot(3.17, "pair-right" + suffix)
		for side in 2:
			var hand = desk.pair.skin if side == 0 else desk.pair.right_skin
			var local: Transform2D = hand.get_screen_transform().affine_inverse()
			var peak := 0
			var rest := 0
			var outside := 0
			var jewelry := 0
			for y in range(116, 580):
				for x in range(24 + 616 * side, 640 + 616 * side):
					var base := neutral.get_pixel(x, y)
					var a := left.get_pixel(x, y) != base
					var b := right.get_pixel(x, y) != base
					if not a and not b:
						continue
					peak += int(a if side == 0 else b)
					rest += int(b if side == 0 else a)
					var p := local * Vector2(x + .5, y + .5)
					if side == 0:
						outside += int(p.x < 313. or p.y > 222.)
						jewelry += int(p.distance_to(Vector2(360,198)) < 15. or p.distance_to(Vector2(339,121)) < 20. or p.distance_to(Vector2(299,98)) < 21.)
					else:
						outside += int(p.x > 210. or p.y > 229.)
						jewelry += int(p.distance_to(Vector2(228,94)) < 19. or p.distance_to(Vector2(174,214)) < 15.)
			print(hand.name, suffix, " peak ", peak, " quiet ", rest, " outside ", outside, " settings ", jewelry)
			_check(peak > 1000 and peak > rest, "Gestures need distinct peaks")
			_check(outside == 0 and jewelry == 0, "Cuff, palm or ring drift")
	_key(KEY_R)
	_key(KEY_Z)
	await _shot(3.17, "pair-detail")
	_key(KEY_Z)

func _paint() -> void:
	for retro in [false,true]:
		if retro:
			_key(KEY_R)
		var suffix := "-retro" if retro else ""
		var neutral := await _shot(0.)
		var art := await _shot(1.7,"compare"+suffix)
		# Compare the same pixels on screen. The view and illumination are fixed.
		for i in 3:
			var pane = desk.panels[i]
			var local: Transform2D = pane.skin.get_screen_transform().affine_inverse()
			var changed := 0
			var outside := 0
			var jewelry := 0
			for y in range(116,580):
				for x in range(24+416*i,424+416*i):
					if art.get_pixel(x,y)==neutral.get_pixel(x,y):
						continue
					changed += 1
					var p := local*Vector2(x+.5,y+.5)
					if p.x<313. or p.y>222.:
						outside += 1
					if p.distance_to(Vector2(360,198))<15. or p.distance_to(Vector2(339,121))<20. or p.distance_to(Vector2(299,98))<21.:
						jewelry += 1
			print(pane.name,suffix,": ",changed," changed, ",outside," outside, ",jewelry," on settings")
			_check(changed==0 if i==0 else changed>400,"Unexpected motion")
			_check(outside==0 and jewelry==0,"Cuff, palm or ring drift")
		_key(KEY_Z)
		await _shot(1.7,"detail"+suffix)
		_key(KEY_Z)
	_key(KEY_R)
	_key(KEY_E)
	await _shot(1.7,"bare")
	_key(KEY_E)
	_key(KEY_L)
	_key(KEY_3)
	await _shot(1.7,"dark")
	_key(KEY_C)
	_key(KEY_L)

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	desk = preload("res://lab/fingers/idle/compare.tscn").instantiate()
	root.add_child(desk)
	desk.seek(0.)
	await process_frame
	_check(desk.pair.visible and desk.pair.motion == 2, "Both hands in Expressive by default")
	_rig(desk.pair.skin, [Vector2(471,116), Vector2(440,20), Vector2(439,171)])
	_rig(desk.pair.right_skin, [Vector2(69,136), Vector2(92,46), Vector2(79,168)])
	desk.seek(14.98)
	desk.set_playing(true)
	desk._process(.05)
	_check(is_equal_approx(desk.pair.skin.player.current_animation_position, 3.03), "Left timeline wrap")
	_check(is_equal_approx(desk.pair.right_skin.player.current_animation_position, .29), "Right timeline wrap")
	_key(KEY_1)
	_check(desk.pair.motion == 0, "Pair original")
	_key(KEY_3)
	_key(KEY_B)
	_key(KEY_B)
	_check(desk.pair.visible and desk.pair.motion == 2 and is_equal_approx(desk.elapsed,15.03), "Pair toggle reset")
	desk.seek(0.)
	if DisplayServer.get_name() != "headless":
		await _pair_paint()
	_key(KEY_C)
	_check(not desk.pair.visible and desk.panels[0].is_visible_in_tree(), "Left comparison")
	_key(KEY_HOME)
	desk.seek(1.7)
	_key(KEY_2)
	_check(desk.solo==1 and not desk.panels[0].visible,"Solo selection")
	_key(KEY_C)
	_key(KEY_RIGHT)
	_check(desk.solo==-1 and is_equal_approx(desk.elapsed,1.7+1./60.),"Seek")
	_key(KEY_LEFT)
	_key(KEY_S)
	_key(KEY_SPACE)
	desk._process(.4)
	_check(is_equal_approx(desk.elapsed,1.8),"Quarter speed")
	_key(KEY_S)
	_key(KEY_HOME)
	_check(not desk.playing and is_zero_approx(desk.elapsed),"Home")
	if DisplayServer.get_name()!="headless":
		await _paint()
	_check(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,"Pointer captured")
	desk.queue_free()
	await process_frame
	print("Idle desk. Errors ",errors)
	quit(1 if errors else 0)
