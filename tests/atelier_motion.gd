extends SceneTree
## Marker timing and independent wrist playback. No scene, input events or rendering required.
const Motion := preload("res://game/characters/witch/atelier/wrist_motion.gd")
var motion := Motion.new()
var events: Array[String] = []
var failures := 0

func _check(condition: bool, message: String) -> void:
	if not condition:
		if failures < 12:
			push_error(message)
		failures += 1

func _marked(side: String, kind: String, marker: String) -> void:
	events.append(side + "/" + marker)
	if marker == "Crush":
		var fist := "palm_closed" if kind == "undertow" else "grasp_crush"
		_check(motion.sample(side).pose == fist, "Crush missed closed painting")
	if marker == "Release" and kind in ["cast", "single", "charge"]:
		var hands := ["left", "right"] if side == "both" else [side]
		for hand in hands:
			_check(motion.sample(hand).pose == "push", "Launch before Push")

func _reset() -> void:
	motion.cancel()
	motion.advance(0.2)
	events.clear()

func _cycle() -> void:
	_reset()
	for side in ["left", "right"]:
		motion.press(side, "cast")
	motion.advance(0.114)
	_check("right/Release" not in events, "Early cast")
	motion.advance(0.001)
	motion.release("left")
	motion.advance(0.80)
	motion.release("right")
	motion.advance(1.0)
	_check(events.count("left/Release") == 1 and events.count("right/Release") == 4, "Repeat drift")
	for kind in ["snap", "grasp", "invocation"]:
		_reset()
		var marker: String = {"snap": "Snap", "grasp": "Crush", "invocation": "Invoke"}[kind]
		for i in 200:
			motion.press("left", kind)
			motion.advance(0.02)
		_check(events.count("left/" + marker) == 1 and not motion.active("left"), kind + " repeated")
		motion.release("left")
		motion.press("left", kind)
		motion.release("left")
		motion.advance(2.0)
		_check(events.count("left/" + marker) == 2, kind + " failed to rearm")

func _charge() -> void:
	_reset()
	motion.press("left", "single")
	motion.press("right", "single")
	motion.advance(0.35)
	motion.release("left")
	motion.advance(0.17)
	_check(is_equal_approx(motion.power("left"), 0.35) and events.count("left/Release") == 1, "Early power")
	motion.advance(12.0)
	_check(motion.power("right") == 1.0 and events.count("right/Charged") == 1, "Long single charge")
	_check("left/Charged" not in events and "right/Release" not in events, "Skipped charge or early launch")
	motion.release("right")
	motion.advance(1.0)
	_check(events.count("right/Release") == 1, "Right charge lost")
	for delay in [0.0, 0.11, 0.83, 12.0]:
		_reset()
		motion.press("both", "charge")
		motion.press("left", "cast")
		motion.advance(delay)
		_check(motion.held("right") and motion.active("left") == "charge", "Missing shared clock")
		motion.release("both")
		motion.advance(0.114)
		_check("both/Release" not in events and is_equal_approx(motion.power("both"), minf(1.0, delay / 0.83)), "Charge timing")
		motion.advance(1.0)
		_check(events.count("both/Release") == 1 and "left/Release" not in events and not motion.active("both"), "Double launch")

func _loops() -> void:
	_reset()
	motion.press("left", "sustained")
	motion.advance(0.05)
	motion.release("left")
	motion.advance(1.0)
	_check("left/Emit" not in events, "Short tap emitted")
	for side in ["left", "right"]:
		motion.press(side, "sustained")
	motion.advance(8.1)
	motion.release("left")
	motion.advance(0.3)
	_check(not motion.active("left") and motion.held("right") and "right/Release" not in events, "Linked streams")
	motion.press("left", "undertow")
	motion.advance(6.5)
	_check(events.count("left/Catch") == 1 and "left/Crush" not in events, "Held Undertow")
	motion.release("left")
	motion.release("right")
	motion.advance(0.159)
	_check("left/Crush" not in events, "Early fist")
	motion.advance(0.001)
	_check(events.count("left/Crush") == 1 and events.count("left/Release") == 2, "Undertow release")
	for side in ["left", "right"]:
		_check(events.count(side + "/Emit") == 1, "Repeated emission")
	_reset()
	motion.press("right", "undertow")
	motion.release("right")
	motion.advance(0.60)
	_check("right/Crush" not in events, "Tap skipped lift")
	motion.advance(0.02)
	_check(events.count("right/Crush") == 1, "Tap lost first closed frame")

func _undertow_reach() -> void:
	# Compare the painted silhouette, not the sprite angle. The old sleeved
	# drawing had a different pivot and finger spread. Measure at 1280 x 720.
	const PALM = preload("res://game/characters/witch/atelier/paint/hand_paint.gd").ART["turn_palm"]
	_reset()
	for side in ["left", "right"]:
		motion.press(side, "undertow")
	motion.advance(0.46)
	for tick in 150:
		for side in ["left", "right"]:
			var sample := motion.sample(side)
			var m: Array = sample.matrix
			var left: bool = side == "left"
			var pivot: Vector2 = PALM[1 if left else 2]
			var inward: float = m[4] if left else 1280.0 - m[4]
			var basis_x := Vector2(m[0], m[1] if left else -m[1]) * float(PALM[0])
			var wrist := Transform2D(basis_x, Vector2(-basis_x.y, basis_x.x), Vector2(inward, m[5] + 16.0))
			# Painted Turn Palm. Thumb and little nail tips and the heel at the wrist line.
			var thumb := wrist * (Vector2(485, 352) - pivot)
			var little := wrist * (Vector2(917, 549) - pivot)
			var heel := wrist * (Vector2(578, 870) - pivot)
			var roll := rad_to_deg((little - thumb).angle())
			_check(sample.pose == "turn_palm" and absf(roll - 26.7) < 3.0, "Undertow palm roll on " + side)
			_check(thumb.distance_to(Vector2(327, 403)) < 22.0 and heel.distance_to(Vector2(335, 593)) < 23.0,
					"Undertow palm registration on " + side)
		motion.advance(1.0 / 60.0)
	for side in ["left", "right"]:
		motion.release(side)
	motion.advance(0.16)
	for side in ["left", "right"]:
		var fist := motion.sample(side)
		_check(fist.pose == "palm_closed" and fist.matrix[5] >= 520.0, "Overextended Crush on " + side)

func _ward() -> void:
	_reset()
	for side in ["left", "right"]:
		motion.press(side, "ward")
	motion.advance(4.86)
	for side in ["left", "right"]:
		_check(events.count(side + "/Ward") == 1 and events.count(side + "/Hold") == 1 and side + "/Lower" not in events, "Ward loop")
		motion.release(side)
	motion.advance(0.06)
	for frame in range(46, 53):
		for side in ["left", "right"]:
			var hand := motion.sample(side)
			_check(hand.pose == "ward_seal" and hand.bones.get("Index", -1.0) == 0.0, "Bent index on %s frame %d" % [side, frame])
		motion.advance(0.03)
	for side in ["left", "right"]:
		_check(motion.sample(side).pose == "rest" and events.count(side + "/Lower") == 1, "Ward recovery")

func _cancel() -> void:
	_reset()
	motion.press("left", "sustained")
	motion.press("right", "sustained")
	motion.advance(0.08)
	motion.release("left")
	motion.advance(0.05)
	var wrist: Array = motion.sample("left").matrix
	motion.release("right")
	_check(motion.sample("left").matrix == wrist, "Right interruption rewound left return")
	motion.advance(0.2)
	_check("right/Emit" not in events, "Interrupted stream fired")
	motion.press("left", "single")
	motion.advance(0.54)
	motion.release("left")
	motion.press("right", "snap")
	motion.cancel()
	var count := events.size()
	motion.advance(3.0)
	_check(events.size() == count and not motion.held("left") and not motion.active("right"), "Launch after cancel")
	motion.press("left", "cast")
	motion.press("right", "cast")
	motion.marked.connect(func(_s, _k, _m): motion.cancel(), CONNECT_ONE_SHOT)
	motion.advance(0.6)
	_check("left/Release" not in events and "right/Release" not in events, "Stale marker callback")

func _rates() -> void:
	for fps in [8, 12, 30, 60, 144]:
		_reset()
		var delta: float = 1.0 / fps
		motion.press("left", "undertow")
		motion.press("right", "sustained")
		for i in 6 * fps:
			motion.advance(delta)
		motion.release("left")
		motion.release("right")
		for i in fps:
			motion.advance(delta)
			_check(events.count("left/Crush") == int((i + 1) * delta >= 0.16), "Crush timing at %d fps" % fps)
		for event in ["left/Catch", "left/Hold", "left/Release", "right/Emit", "right/Hold", "right/Release"]:
			_check(events.count(event) == 1, "%s at %d fps" % [event, fps])

func _movement() -> void:
	_reset()
	for kind in ["walk", "run", "jump"]:
		motion.locomotion(kind, 0.0)
		var start := motion.sample("left")
		motion.locomotion(kind, 0.5)
		var midway := motion.sample("left")
		motion.press("right", "snap")
		motion.advance(0.335)
		_check(start != midway and motion.sample("left") == midway and motion.sample("right").pose == "snap_strike", kind + " phase lost")
		motion.release("right")
		motion.advance(0.5)
	motion.locomotion("", 0.0)
	var idle := motion.sample("left")
	motion.advance(0.5)
	_check(idle != motion.sample("left") and idle.side == "left" and motion.sample("right").side == "right", "Frozen or swapped idle")

func _stance() -> void:
	for id in motion._clips:
		var clip = motion._clips[id]
		if not Motion.STANCE.data.fade_seconds.has(id.get_slice("-", 0)):
			continue
		for hand in clip.frames[0].hands:
			_check(hand.stance == 1.0, "Rest entry " + id)
		for hand in clip.frames.back().hands:
			_check(hand.stance == 1.0, "Rest exit " + id)
		for frame in clip.frames:
			if frame.marker in ["Snap", "Release", "Crush", "Catch", "Invoke", "Emit", "Ward", "Hold", "Charged"]:
				for hand in frame.hands:
					_check(is_zero_approx(hand.stance), "Stance changed spell marker " + id + " " + frame.marker)

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	motion.catalog = Motion.Catalog.new(preload("res://tests/full_casts.tres"))
	motion.marked.connect(_marked)
	_cycle()
	_charge()
	_loops()
	_undertow_reach()
	_ward()
	_cancel()
	_rates()
	_movement()
	_stance()
	print("Atelier wrist playback. Errors ", failures)
	quit(1 if failures else 0)
