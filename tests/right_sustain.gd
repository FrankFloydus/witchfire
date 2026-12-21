extends SceneTree
## Standalone wrist check. No dungeon, profile, targeting or real input.
const STEP := 1. / 60.
const TIPS := [Vector2(97, 59), Vector2(169, 19), Vector2(266, 40), Vector2(355, 112), Vector2(47, 251)]
const SEATS := [Vector2(192, 166), Vector2(245, 139), Vector2(288, 135), Vector2(331, 184), Vector2(154, 282)]

var hands
var grip
var grasp
var motion
var errors := 0
var launches := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, why: String) -> void:
	if not ok:
		if errors < 8:
			push_error(why)
		errors += 1

func _motion(side: String, hand):
	var driver = Node2D.new()
	driver.set_script(preload("res://lab/fingers/motion/hand_motion.gd"))
	for layer in ["Gait", "Channel"]:
		var art = load("res://lab/fingers/motion/%s/%s.tscn" % [layer.to_lower(), side]).instantiate()
		art.name = layer
		driver.add_child(art)
	root.add_child(driver)
	driver.bind(hand)
	return driver

func _layers() -> void:
	var visible := 0
	for layer in [motion.paint, motion.channel, motion.gait, grip._push, grasp.cels]:
		visible += int(layer.is_visible_in_tree())
	_check(visible == 1, "Missing or doubled right hand")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")

func _advance(count: int) -> void:
	for i in count:
		grip._process(STEP)
		_layers()

func _skin() -> void:
	var mesh: Polygon2D = grip._push.get_node("Paint")
	var sk: Skeleton2D = mesh.get_node(mesh.skeleton)
	var points := mesh.polygon
	var faces := mesh.polygons
	var bones: Array[Bone2D] = []
	var bind: Array[Transform2D] = []
	var weights: Array[PackedFloat32Array] = []
	var area := PackedFloat32Array()
	_check(mesh.material == hands.ink[1] and mesh.material.get_shader_parameter(&"right_hand"), "Wrong material")
	_check(grip._push.position == Vector2(-343, -332), "Wrong Push pivot")
	for i in mesh.get_bone_count():
		var bone: Bone2D = sk.get_node(mesh.get_bone_path(i))
		bones.append(bone)
		bind.append(bone.get_skeleton_rest().affine_inverse())
		weights.append(mesh.get_bone_weights(i))
	for j in points.size():
		var total := 0.
		for w in weights:
			total += w[j]
		_check(is_equal_approx(total, 1.), "Unnormalized skin")
		for seat in SEATS:
			if points[j].distance_to(seat) < 18.:
				_check(weights[0][j] == 1., "Moving ring at " + str(points[j]))
	for tri in faces:
		var a := points[tri[0]]
		area.append((points[tri[1]] - a).cross(points[tri[2]] - a))
	var posed := points.duplicate()
	var tips: Array[int] = []
	for tip in TIPS:
		var nearest := 0
		for i in points.size():
			if points[i].distance_squared_to(tip) < points[nearest].distance_squared_to(tip):
				nearest = i
		tips.append(nearest)
	var peak := PackedFloat32Array([0., 0., 0., 0., 0.])
	var minimum := 1.
	motion.finger_speed = 2.5
	motion.finger_noise = 1.
	for tick in 240:
		_advance(1)
		var transforms: Array[Transform2D] = []
		for i in bones.size():
			var relative := sk.global_transform.affine_inverse() * bones[i].global_transform
			transforms.append(relative * bind[i])
		for i in points.size():
			var q := Vector2.ZERO
			for b in bones.size():
				if weights[b][i] > 0.:
					q += (transforms[b] * points[i]) * weights[b][i]
			posed[i] = q
		for i in tips.size():
			var j := tips[i]
			peak[i] = maxf(peak[i], points[j].distance_to(posed[j]))
		for i in faces.size():
			var tri: PackedInt32Array = faces[i]
			var a := posed[tri[0]]
			var ratio := (posed[tri[1]] - a).cross(posed[tri[2]] - a) / area[i]
			minimum = minf(minimum, ratio)
	_check(minimum > .15, "Folded or compressed skin")
	for travel in peak:
		_check(travel > 2. and travel < 19., "Stalled or stretched claw")
	print("Right Push travel ", peak, ", minimum signed area ratio ", minimum)

func _run() -> void:
	hands = preload("res://game/characters/witch/hands/SCN_LegacyHand_Hands.tscn").instantiate()
	root.add_child(hands)
	hands.fired.connect(func(_kind): launches += 1)
	var left = preload("res://lab/fingers/sustained/hand/grip.tscn").instantiate()
	grip = preload("res://lab/fingers/grasp/right_sustain/grip.tscn").instantiate()
	grasp = preload("res://lab/fingers/grasp/grasp.tscn").instantiate()
	for node in [left, grip, grasp]:
		root.add_child(node)
	motion = _motion("right", hands.right)
	grasp.bind({"hands": hands})
	grasp.select_hand(false, motion)
	grip.bind(hands, motion)
	left.bind(hands, _motion("left", hands.left))
	var marker: Marker2D = hands.right.get_node("Wrist/ReleasePoint")
	var home := marker.position
	var left_marker: Marker2D = hands.left.get_node("Wrist/ReleasePoint")
	var other_home := left_marker.position
	grip.begin()
	_advance(6)
	_check(not grip.emitting and motion.ink.get_shader_parameter(&"pose") == 1, "Early emission")
	grip.end()
	_advance(9)
	_check(not grip.active and marker.position == home and motion.gait.visible, "Short tap")
	left.begin()
	for i in 20:
		left._process(STEP)
	grip.begin()
	_advance(8)
	_check(not grip.emitting and grip._push.visible, "Missing Push before Emit")
	_advance(1)
	_check(grip.emitting and marker.position == Vector2(-122, -116), "Wrong palm or timing")
	_advance(10)
	_check(grip.strength > .85 and hands.get_launch_position(&"void") == marker.global_position, "Wrong origin")
	_skin()
	grip.end()
	_advance(6)
	_check(not grip.emitting and is_zero_approx(grip.strength), "Residual jet")
	grip.begin()
	_advance(15)
	_check(grip.emitting, "Could not resume")
	grip.cancel()
	_check(marker.position == home and motion.gait.visible, "Palm did not reset")
	grasp.begin(true)
	grasp._physics_process(.34)
	_layers()
	_check(grasp.cels.visible and not grip.active, "Grasp lost its painting")
	grasp.cancel()
	grip.begin()
	_advance(20)
	_check(not grasp.cels.visible and grip.emitting, "Could not switch from Grasp")
	for level in [0, 1, 2]:
		motion.set_intensity(level)
		_advance(2)
		_check(grip._push.visible == (level != 0), "Wrong pressure layer")
	grip.end()
	_advance(18)
	_check(not grip.active and marker.position == home and motion.gait.visible, "Incomplete recovery")
	# Preemption without explicit cancellation must leave the new grip in control.
	grip.begin()
	_advance(20)
	grasp.begin(true)
	grasp._physics_process(.34)
	_advance(1)
	_check(not grip.active and grasp.cels.visible and marker.position == home, "Interrupted Grasp")
	grasp.cancel()
	_check(left.emitting and left_marker.position == other_home, "Other wrist interrupted")
	left.cancel()
	_check(launches == 0 and not hands.plasma.get_parent().visible, "Unexpected spell")
	for node in [grip, left, grasp, hands]:
		node.free()
	print("Right sustained cast. Errors ", errors)
	quit(1 if errors else 0)
