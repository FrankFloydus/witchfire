extends SceneTree
## Inspect the saved rigs without the controller, including the space between
## the fingers where the shader paints the flame halo.
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		if failures < 8:
			push_error(message)
		failures += 1

func _test(scene: PackedScene, channel: bool, right: bool) -> void:
	var hand := scene.instantiate()
	root.add_child(hand)
	var rig: Node2D = hand if channel else hand.get_node("Flex")
	var mesh: Polygon2D = rig.get_node("Paint")
	var skeleton: Skeleton2D = rig.get_node("Skeleton2D")
	var player: AnimationPlayer = hand.get_node("AnimationPlayer" if channel else "Gait")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var points := mesh.polygon
	var faces := mesh.polygons
	var bones: Array[Bone2D] = []
	var bind: Array[Transform2D] = []
	var weights: Array[PackedFloat32Array] = []
	for i in mesh.get_bone_count():
		var bone: Bone2D = skeleton.get_node(mesh.get_bone_path(i))
		bones.append(bone)
		bind.append(bone.get_skeleton_rest().affine_inverse())
		weights.append(mesh.get_bone_weights(i))
	_check(bones.size() == (7 if channel else 6), "Unbound joint")
	_check(mesh.material.get_shader_parameter("pose") == (3 if channel else 0), "Wrong painting in editor")
	var areas := PackedFloat32Array()
	for tri: PackedInt32Array in faces:
		var a := points[tri[0]]
		var area := (points[tri[1]]-a).cross(points[tri[2]]-a)
		_check(area > 0., "Invalid bind face")
		areas.append(area)
	for i in points.size():
		var sum := 0.
		for w in weights:
			sum += w[i]
		_check(is_equal_approx(sum,1.), "Unnormalized skin weights")
		var p := points[i]
		if right:
			p.x = 512. - p.x
		var fixed := p.y > 362. if channel else p.y > 244.
		if channel:
			var seat := Vector2(220,190) if right else Vector2(209,171)
			var thumb := Vector2(291,333) if right else Vector2(275,311)
			fixed = fixed or p.distance_to(seat) < 23. or p.distance_to(thumb) < 22.
			if not right:
				fixed = fixed or p.distance_to(Vector2(243,188)) < 11.
		if fixed:
			_check(weights[0][i] == 1., "Moving cuff or ring at " + str(p))

	var clips := ["gather", "hold"] if channel else ["walk", "run", "takeoff", "airborne", "land"]
	var posed := points.duplicate()
	var minimum := 1.
	for clip in clips:
		player.play(clip, 0.)
		var seconds := player.current_animation_length
		var frames := ceili(seconds * 60.)
		for tick in frames + 1:
			player.seek(seconds * tick / frames, true, true)
			var bones_now: Array[Transform2D] = []
			for b in bones.size():
				var relative := skeleton.global_transform.affine_inverse() * bones[b].global_transform
				bones_now.append(relative * bind[b])
				if channel and (tick == 0 or tick == frames-1 or tick == frames):
					_check(absf(bones[b].rotation) < .003, "Channel wrist transition or loop seam")
			for i in points.size():
				var q := Vector2.ZERO
				for b in bones.size():
					if weights[b][i] > 0.:
						q += (bones_now[b]*points[i]) * weights[b][i]
				posed[i] = q
			for i in faces.size():
				var tri: PackedInt32Array = faces[i]
				var a := posed[tri[0]]
				minimum = minf(minimum, (posed[tri[1]]-a).cross(posed[tri[2]]-a)/areas[i])
	print(scene.resource_path, " minimum signed area ratio ", minimum)
	_check(minimum > .15, "Folded or compressed triangle")
	hand.free()

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	_test(preload("res://lab/fingers/motion/channel/left.tscn"), true, false)
	_test(preload("res://lab/fingers/motion/channel/right.tscn"), true, true)
	_test(preload("res://lab/fingers/motion/gait/left.tscn"), false, false)
	_test(preload("res://lab/fingers/motion/gait/right.tscn"), false, true)
	print("Hand meshes. Errors ", failures)
	quit(1 if failures else 0)
