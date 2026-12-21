extends SceneTree
## Export numeric motion only. Run headless at --fixed-fps 60
## --audio-driver Dummy -- --test-no-mouse-capture.
const OUT := "res://proof/hand_axes/"
const LAB := "res://lab/fingers/"
const LIBRARY := "res://lab/hand_library/painted_rig/poses.json"
const Motion := preload("res://lab/fingers/motion/hand_motion.gd")
const DRAWINGS := {
	"gauntlet.png": ["grasp_reach", "grasp_curl", "grasp_squeeze", "grasp_crush"]
}
const TITLES := {
	"idle": "Idle · Expressive", "cast": "Cast", "charge": "Charge · Hold and release",
	"walk": "Walk", "run": "Run", "jump": "Jump and landing", "sustained": "Sustained cast",
	"grasp": "Grasp", "undertow": "Undertow", "single": "Single charged cast",
	"invocation": "Invocation", "snap": "Snap", "ward": "Ward"
}
const BOTH := ["charge", "walk", "run", "jump"]
const JOINTS := ["Middle", "Middle/Tip", "Index", "Index/Tip", "Thumb", "Ring", "Little"]

var view: SubViewport
var stage: Node2D
var hands
var hero
var wrists: Array[Motion] = []
var grip
var presses := []
var hand
var action: String
var marks := {}
var hold_at := 0.
var release_at := 0.
var seen := {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--test-no-mouse-capture" not in args:
		quit(2)
		return
	_export.call_deferred()

func _export() -> void:
	view = SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var clips := []
	var count := 0
	for kind: String in TITLES:
		var sides := ["both"] if kind in BOTH else ["left", "right"]
		if kind in ["idle", "sustained"]:
			sides.append("both")
		for side: String in sides:
			action = kind
			var id := kind if kind in BOTH else kind + "-" + side
			var frames: Array
			if kind == "undertow":
				frames = _record_bare(side, "corrections/undertow_")
			elif kind in ["invocation", "snap", "ward"]:
				frames = _record_bare(side, kind + "/")
			else:
				frames = await _record(id, side)
				hero.free()
				stage.free()
				wrists.clear()
				grip = null
				presses.clear()
			if frames.is_empty():
				quit(1)
				return
			clips.append({"id": id, "title": TITLES[kind], "side": side, "frames": frames})
			count += frames.size()
	var library: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LIBRARY))
	var required := {}
	for frame: Dictionary in library.frames:
		for side in ["left", "right"]:
			var key: String = frame.pose + "_" + side
			if not seen.has(key) or required.has(key):
				push_error("Missing or repeated pose in motion library " + key)
				quit(1)
				return
			required[key] = true
	if required.size() != 30 or seen.size() != required.size():
		push_error("Motion export requires the 15 paintings on both hands")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var file := FileAccess.open(OUT + "clips.json", FileAccess.WRITE)
	if not file:
		push_error("Could not write clips.json")
		quit(1)
		return
	file.store_string(JSON.stringify(clips) + "\n")
	file.close()
	print("Hand motion. %d clips, %d frames, %d poses." % [clips.size(), count, seen.size()])
	quit(0)

# Keep the original 1280 × 720 game framing even for single wrists.
func _setup(side: String) -> void:
	stage = Node2D.new()
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	stage.visible = false
	var foreground := Control.new()
	foreground.name = "Foreground"
	foreground.size = Vector2(1280, 720)
	stage.add_child(foreground)
	hands = preload("res://game/characters/witch/hands/SCN_LegacyHand_Hands.tscn").instantiate()
	foreground.add_child(hands)
	# Only read the movement defaults from the player. It never enters
	# the tree. Locomotion keeps its original Head and Foreground paths.
	hero = preload("res://game/characters/witch/witch.gd").new()
	hero.hands = hands
	var head := Node3D.new()
	head.name = "Head"
	stage.add_child(head)
	hero.motion = AnimationPlayer.new()
	hero.motion.add_animation_library(&"", preload("res://game/characters/witch/ANL_Witch_Locomotion.tres"))
	stage.add_child(hero.motion)
	view.add_child(stage)
	hands.plasma.hide()
	hands.left.visible = side != "right"
	hands.right.visible = side != "left"
	for left in [true, false]:
		var arm = hands.left if left else hands.right
		if not arm.visible:
			continue
		arm.rest()
		hand = arm
		var driver := Motion.new()
		var base := "left.tscn" if left else "right.tscn"
		for layer: String in ["Gait", "Channel"]:
			var skin := (load(LAB + "motion/" + layer.to_lower() + "/" + base) as PackedScene).instantiate() as Node2D
			skin.name = layer
			if layer == "Gait":
				skin.position = Vector2(-175, -275) if left else Vector2(-337, -275)
			else:
				skin.position = Vector2(-130, -364) if left else Vector2(-385, -381)
			driver.add_child(skin)
		stage.add_child(driver)
		driver.bind(arm)
		wrists.append(driver)
		driver.sample(hero, 0.)
		if action == "sustained":
			var path := "sustained/hand/grip" if left else "grasp/right_sustain/grip"
			var press = _controller(path)
			press.bind(hands, driver)
			press.begin()
			presses.append(press)
	if action == "grasp":
		grip = _controller("grasp/grasp")
		grip.bind(hero)
		grip.select_hand(side == "left", wrists[0])
		grip.begin(true)

func _controller(path: String):
	var controller := (load(LAB + path + ".tscn") as PackedScene).instantiate()
	controller.process_mode = Node.PROCESS_MODE_INHERIT
	stage.add_child(controller)
	return controller

# Partition at every named event and cel change before subdividing for
# motion. Even a 20 ms cel must survive at 30 fps.
func _mark(seconds: float, title := "") -> void:
	var tick := roundi(seconds * 100000.)
	if title or not marks.has(tick):
		marks[tick] = title

func _keys(clip: Animation, offset := 0., direction := 1.) -> float:
	for name in clip.get_marker_names():
		_mark(offset + direction * clip.get_marker_time(name), String(name) if direction > 0. else "")
	for track in clip.get_track_count():
		var property := String(clip.track_get_path(track)).get_slice(":", 1)
		if property in ["visible", "frame", "texture", "pose"] or String(clip.track_get_path(track)).ends_with("/pose"):
			for i in clip.track_get_key_count(track):
				_mark(offset + direction * clip.track_get_key_time(track, i))
	return clip.length

func _schedule() -> Array:
	marks.clear()
	_mark(0.)
	var duration := 0.
	match action:
		"idle":
			for driver in wrists:
				duration = maxf(duration, driver.gait.player.get_animation(&"expressive").length)
			if wrists.size() == 2:
				# At the end of the second left loop the right fingers are
				# also at rest. Preserve both original speeds throughout.
				duration = 2. * wrists[0].gait.player.get_animation(&"expressive").length
			var breath: Animation = hand.player.get_animation(&"idle")
			var start := 0.
			while start < duration:
				for name in breath.get_marker_names():
					var at := start + breath.get_marker_time(name)
					if at < duration:
						_mark(at, String(name))
				start += breath.length
		"walk", "run":
			var running := action == "run"
			var speed: float = hero.sprint_speed if running else hero.walk_speed
			hero._pace = speed / hero.sprint_speed
			duration = 2. * (hero.sprint_step if running else hero.walk_step) / speed
			var step: Animation = wrists[0].gait.gait.get_animation(action)
			for name in step.get_marker_names():
				_mark(duration * step.get_marker_time(name) / step.length, String(name))
			# Start at steady speed, after the short blend from idle.
			for driver in wrists:
				driver.sample(hero, .1)
		"jump":
			hold_at = _keys(hero.motion.get_animation(&"takeoff"))
			release_at = hold_at + _keys(hero.motion.get_animation(&"airborne"), hold_at)
			duration = release_at + _keys(hero.motion.get_animation(&"land"), release_at)
		"cast":
			hand.cast()
			duration = _keys(hand.player.get_animation(&"cast"))
		"charge":
			hands.begin_charge()
			hold_at = _keys(hand.player.get_animation(&"charge"))
			var loop := 0.
			for driver in wrists:
				loop = maxf(loop, driver.flex.get_animation(&"hold").length / driver.finger_speed)
			release_at = hold_at + loop
			duration = release_at + _keys(hand.player.get_animation(&"release"), release_at)
		"sustained":
			hold_at = _keys(hand.player.get_animation(&"sustain/press"))
			_mark(hold_at, "Hold")
			release_at = hold_at
			for i in presses.size():
				release_at = maxf(release_at, hold_at + presses[i]._flex.current_animation_length / wrists[i].finger_speed)
			_mark(release_at, "Release")
			duration = release_at + hold_at
			_keys(hand.player.get_animation(&"sustain/press"), duration, -1.)
		"grasp":
			duration = _keys(hand.player.get_animation(&"grasp/crush"))
	if action in ["charge", "sustained", "grasp", "jump"]:
		# Scrubbing through the last interval should show the recovered
		# wrist even when the last 30 Hz sample precedes a quick return.
		_mark(duration - .005)
	return _samples(duration)

func _samples(duration: float) -> Array:
	_mark(duration)
	var boundaries := marks.keys()
	boundaries.sort()
	var samples := []
	var rate := 24 if action == "idle" else 30
	for i in range(1, boundaries.size()):
		var a: int = boundaries[i-1]
		var b: int = boundaries[i]
		var count := ceili((b - a) * rate / 100000.)
		for j in count:
			samples.append(a + roundi((b - a) * float(j) / count))
	samples.append(boundaries.back())
	return samples

func _sample(t: float, dt: float, length: float) -> void:
	if action in ["idle", "walk", "run", "jump"]:
		for driver in wrists:
			driver.player.seek(fposmod(t, driver.player.current_animation_length), true, true)
	match action:
		"walk", "run":
			hero._stride = TAU * t / length
			hands.set_motion(hero._pace, hero._stride)
		"jump":
			var clip := &"takeoff" if t < hold_at else (&"airborne" if t < release_at else &"land")
			hero._in_flight = clip != &"land"
			if hero.motion.assigned_animation != clip:
				hero.motion.play(clip, 0.)
			hero.motion.seek(t - (0. if t < hold_at else (hold_at if t < release_at else release_at)), true, true)
		"cast":
			hand.player.seek(t, true, true)
		"charge":
			if t >= release_at and hand.player.assigned_animation != &"release":
				hands.release_charge()
			for driver in wrists:
				driver.player.seek(t - release_at if t >= release_at else minf(t, hold_at), true, true)
		"sustained":
			for press in presses:
				if t >= release_at and t - dt < release_at:
					press._process(release_at - (t - dt))
					press.end()
					press._process(t - release_at)
				else:
					press._process(dt)
		"grasp":
			grip._physics_process(dt)
	hands.set_clock(t)
	for driver in wrists:
		driver.sample(hero, dt)
	if action == "grasp":
		grip._process(dt)

# Each joint is a local rotation relative to its immediate parent. A tip
# therefore inherits the proximal joint before applying its own angle.
func _joints(skin: Node2D) -> Dictionary:
	var palm := skin.get_node("Skeleton2D/Palm")
	var turns := {}
	for name: String in JOINTS:
		var bone := palm.get_node_or_null(name) as Bone2D
		if bone:
			turns[name] = snappedf(bone.rotation, .000001)
	return turns

func _hand(driver: Motion) -> Dictionary:
	var left: bool = driver.player == hands.left.player
	var side := "left" if left else "right"
	var wrist: Node2D = driver.get_parent()
	var xf := wrist.global_transform
	var pose: String = ["rest", "clasp", "push", "channel"][int(driver.ink.get_shader_parameter(&"pose"))]
	var bones := {}
	if grip and grip.cels.visible:
		var cel: Sprite2D = grip.cels
		pose = DRAWINGS[cel.texture.resource_path.get_file()][cel.frame]
		# Retain the animated tremor, leaving the atlas pivot, scale and
		# reflection of the old sprites out of the wrist transform.
		xf *= Transform2D(cel.rotation, cel.position)
	elif driver.gait.visible:
		bones = _joints(driver.gait.get_node("Flex"))
	elif driver.channel.visible:
		bones = _joints(driver.channel)
	elif action == "sustained" and pose == "push":
		bones = _joints(driver.get_node("Push"))
	return _drawing(side, pose, xf, bones)

func _drawing(side: String, pose: String, xf: Transform2D, bones: Dictionary) -> Dictionary:
	seen[pose + "_" + side] = true
	var matrix := [snappedf(xf.x.x, .000001), snappedf(xf.x.y, .000001),
		snappedf(xf.y.x, .000001), snappedf(xf.y.y, .000001),
		snappedf(xf.origin.x, .0001), snappedf(xf.origin.y, .0001)]
	return {"side": side, "pose": pose, "matrix": matrix, "bones": bones}

# Only the Channel fingers follow the existing rig. Its wrist and the
# two-handed Convergence animation never contribute to the Bare tracks.
func _single_fingers(anim: Animation, t: float, previous: float) -> Dictionary:
	var start := anim.get_marker_time(&"Gather")
	var full := anim.get_marker_time(&"Charged")
	var driver := wrists[0]
	var progress := clampf(inverse_lerp(start, full, t), 0., 1.)
	driver.player.seek(progress * driver.player.current_animation_length, true, true)
	driver.sample(hero, maxf(0., t - maxf(start, previous)))
	var bones := _joints(driver.channel)
	var relax := smoothstep(anim.get_marker_time(&"Windup"), anim.get_marker_time(&"Open"), t)
	for joint in bones:
		bones[joint] = snappedf(bones[joint] * .76 * (1. - relax), .000001)
	return bones

# These Bare clips key their own absolute wrist and illustration together.
func _record_bare(side: String, path: String) -> Array:
	var anim := load("res://lab/hand_library/" + path + side + ".tres") as Animation
	if not anim:
		push_error("Missing %s animation for %s" % [action, side])
		return []
	var position_track := anim.find_track(^".:position", Animation.TYPE_VALUE)
	var rotation_track := anim.find_track(^".:rotation", Animation.TYPE_VALUE)
	var scale_track := anim.find_track(^".:scale", Animation.TYPE_VALUE)
	var pose_track := anim.find_track(^".:pose", Animation.TYPE_VALUE)
	for track: int in [position_track, rotation_track, scale_track, pose_track]:
		if track < 0 or anim.track_get_key_count(track) == 0:
			push_error("Missing %s track for %s" % [action, side])
			return []
	marks.clear()
	_mark(0.)
	var duration := _keys(anim)
	var fan := {}
	var fan_poses := []
	if action == "undertow":
		# Preserve the original boundaries used by saved frame reviews.
		for time: float in [.238, 1.696, 2.01, duration - .005]:
			_mark(time)
	elif action == "single":
		for marker in [&"Gather", &"Charged", &"Windup", &"Open", &"Release", &"Recover"]:
			if not anim.has_marker(marker):
				push_error("Missing single cast marker " + str(marker))
				return []
		hand.channel()
	elif action == "snap":
		for marker in [&"Press", &"Tension", &"Snap", &"Recoil", &"Recover"]:
			if not anim.has_marker(marker):
				push_error("Missing Snap marker " + str(marker))
				return []
	elif action == "ward":
		fan_poses = ["ward_seal", "rest"]
		for marker in [&"Raise", &"Ward", &"Hold", &"Lower", &"Recover"]:
			if not anim.has_marker(marker):
				push_error("Missing Ward marker " + str(marker))
				return []
	elif action == "invocation":
		fan_poses = ["turn_palm"]
		# Keep the former frame 50 boundary for saved reviews during Rest.
		_mark(1.49)
		for marker in [&"Turn", &"Scoop", &"Dip", &"Invoke", &"Lift", &"Spread", &"Recoil", &"Recover"]:
			if not anim.has_marker(marker):
				push_error("Missing Invocation marker " + str(marker))
				return []
	# Ward turns its original sign at the wrist during recovery.
	if not fan_poses.is_empty():
		var joints := ["Index", "Middle", "Thumb", "Palm"] if action == "ward" else ["Index", "Middle", "Ring", "Little"]
		for joint: String in joints:
			var track := anim.find_track(NodePath(joint + ":rotation"), Animation.TYPE_VALUE)
			if track < 0 or anim.track_get_key_count(track) == 0:
				push_error("Missing %s rotation for %s" % [action, joint])
				return []
			fan[joint] = track
	var times := _samples(duration)
	var key := 0
	var frames := []
	var phase := ""
	for i in times.size() - 1:
		var t: float = times[i] / 100000.
		while key + 1 < anim.track_get_key_count(pose_track) and anim.track_get_key_time(pose_track, key + 1) <= t + .000001:
			key += 1
		var pose: String = anim.track_get_key_value(pose_track, key)
		var pos: Vector2 = anim.value_track_interpolate(position_track, t)
		var angle: float = anim.value_track_interpolate(rotation_track, t)
		var size: Vector2 = anim.value_track_interpolate(scale_track, t)
		if size.x <= 0. or not is_equal_approx(size.x, size.y):
			push_error("Nonuniform %s painting scale" % action)
			return []
		var xf := Transform2D(angle, size, 0., pos)
		var bones := {}
		if action == "single" and pose == "channel":
			bones = _single_fingers(anim, t, times[maxi(0, i - 1)] / 100000.)
		elif pose in fan_poses and (pose != "rest" or t >= anim.get_marker_time(&"Recover") - .000001):
			var active := false
			for joint in fan:
				var angle_rad := snappedf(anim.value_track_interpolate(fan[joint], t), .000001)
				if joint == "Palm" and angle_rad == 0.:
					continue # Preserve the reviewed frames outside the withdrawal.
				bones[joint] = angle_rad
				active = active or angle_rad != 0.
			if not active:
				bones.clear()
		var marker: String = marks.get(times[i], "")
		if marker:
			phase = marker
		var drawing := pose.capitalize()
		var title := drawing if not phase or drawing.ends_with(phase) else phase + " · " + drawing
		if (action == "snap" and phase == "Snap") or (action == "ward" and phase == "Ward"):
			title = drawing
		frames.append({"time": t, "duration": (times[i+1] - times[i]) / 100000.,
			"title": title, "marker": marker, "hands": [_drawing(side, pose, xf, bones)]})
	return frames

func _record(id: String, side: String) -> Array:
	_setup(side)
	if action == "single":
		return _record_bare(side, "single_charge/")
	var times := _schedule()
	var frames := []
	var phase := ""
	var last := 0.
	var poses := PackedStringArray()
	for i in times.size()-1:
		# The rehearsal holds Crush for one process frame.
		await process_frame
		var t: float = times[i] / 100000.
		var duration: float = (times[i+1] - times[i]) / 100000.
		# Step inside the interval on the return trip to avoid landing
		# on the previous pose within the AnimationPlayer seek tolerance.
		var at := t + (.0002 if action == "sustained" and t >= release_at else .00001)
		_sample(at, at-last, times.back() / 100000.)
		last = at
		var pair := []
		for driver in wrists:
			pair.append(_hand(driver))
		var drawing: String = pair[0].pose.capitalize()
		if poses.is_empty() or poses[-1] != drawing:
			poses.append(drawing)
		var marker: String = marks.get(times[i], "")
		if marker:
			phase = marker
		var title := drawing if not phase or drawing.ends_with(phase) else phase + " · " + drawing
		frames.append({"time": t, "duration": duration, "title": title, "marker": marker, "hands": pair})
	print("%s %d frames. %s" % [id, frames.size(), " > ".join(poses)])
	return frames
