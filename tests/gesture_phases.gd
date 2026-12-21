extends SceneTree
## Exercise shared phases without adding a spell to the Play catalog.
const Motion := preload("res://game/characters/witch/atelier/wrist_motion.gd")
const Definition := preload("res://framework/abilities/casting/ability_definition.gd")
const Phase := preload("res://framework/abilities/gestures/gesture_phase.gd")
var motion := Motion.new()
var errors := 0
var marks := []
var shots := []

func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func _frame(time: float, duration: float, marker: String, x: float) -> Dictionary:
	var hands := []
	for side in ["left", "right"]:
		hands.append({"side": side, "pose": "push" if marker == "Impact" else "rest",
			"matrix": [1, 0, 0, 1, x if side == "left" else -x, 0], "bones": {}})
	return {"time": time, "duration": duration, "marker": marker, "hands": hands}

func _phase(frames: Array) -> Phase:
	var phase := Phase.new()
	phase.source = JSON.new()
	_check(phase.source.parse(JSON.stringify(frames)) == OK, "Bad JSON fixture")
	return phase

func _spell(id: String) -> Definition:
	var spell := Definition.new()
	spell.id = id
	spell.rules = Definition.Rules.new()
	spell.rules.hands = "both"
	spell.gesture = Definition.Gesture.new()
	spell.presentation = Definition.Presentation.new()
	var shot := Definition.Emission.new()
	shot.marker = "Impact"
	spell.emissions.append(shot)
	motion.catalog.entries[id] = spell
	return spell

func _reset() -> void:
	motion.cancel(true)
	marks.clear()
	shots.clear()

func _shot(side: String, _id: String, _emission: Resource) -> void:
	for wrist in ["left", "right"] if side == "both" else [side]:
		_check(motion.sample(wrist).pose == "push", "Missed contact on " + wrist)
	shots.append(motion.power(side))

func _paired() -> void:
	var entry := _phase([_frame(0, .1, "Start", 0)])
	var hold := _phase([_frame(0, .1, "Hold", 10), _frame(.1, .1, "Charged", 14)])
	var thrust := _phase([_frame(0, .05, "Thrust", 10), _frame(.05, .1, "Impact", 25)])
	var recover := _phase([_frame(0, .1, "Recover", 0)])
	var original: Array = thrust.source.data.duplicate(true)
	var tap := _spell("tap_test")
	tap.gesture.phases = [entry, thrust, recover]
	var charge := _spell("charge_test")
	charge.gesture.phases = [entry, hold, thrust, recover]
	charge.rules.activation = "charge"
	charge.rules.power_marker = "Charged"
	charge.gesture.loop_start = "Hold"
	charge.gesture.loop_end = "Thrust"
	charge.gesture.settle = .025
	motion.press("both", tap.id)
	motion.advance(.05)
	_check(is_equal_approx(motion.sample("right").matrix[4], -5.), "Wrist froze at join")
	motion.advance(.099)
	_check(shots.is_empty(), "Tap fired early")
	motion.advance(.001)
	_check(shots.size() == 1, "Tap missed contact")
	motion.advance(1.)
	_check(marks == ["Start", "Thrust", "Impact", "Recover"] and shots.size() == 1, "Tap repeated")
	for delay in [.04, .15, 5.55]:
		_reset()
		motion.press("both", charge.id)
		motion.advance(delay)
		var before := motion.sample("left")
		_check("Thrust" not in marks and shots.is_empty(), "Loop entered exit before release")
		motion.release("both")
		_check(is_equal_approx(motion.sample("left").matrix[4], before.matrix[4]), "Wrist jumped on release")
		motion.advance(maxf(.1 - delay, 0.) + .049)
		_check(shots.is_empty() and marks.count("Thrust") == 1, "Wrong exit time")
		motion.advance(.001)
		_check(shots.size() == 1 and is_equal_approx(shots[0], minf(delay / .2, 1.)), "Power or contact time")
		motion.advance(1.)
		_check(marks.count("Charged") == int(delay >= .2), "Skipped or repeated power marker")
		_check(shots.size() == 1 and marks.count("Recover") == 1 and not motion.active("both"), "Exit repeated")
	_reset()
	motion.press("both", charge.id)
	motion.advance(.3)
	motion.release("both")
	motion.cancel_wrist("left")
	motion.advance(1.)
	_check(shots.is_empty() and not motion.active("right"), "Paired release survived cancellation")
	_check(thrust.source.data == original, "Shared frames were modified")

func _slices() -> void:
	_reset()
	var spell := _spell("split_test")
	spell.rules.hands = "either"
	spell.emissions[0].marker = "Release"
	var opening := Phase.new()
	opening.clip = "cast"
	opening.end_marker = "Open"
	var finish := Phase.new()
	finish.clip = "cast"
	finish.start_marker = "Open"
	spell.gesture.phases = [opening, finish]
	for side in ["left", "right"]:
		motion.press(side, spell.id)
		var take := motion.current(side)
		_check(take and take.clip.marks == motion._clips["cast-" + side].marks, "Slice shifted markers")
		_check(motion.sample(side).side == side, "Wrong wrist")
	motion.advance(.115)
	_check(shots.size() == 2, "Independent wrist contact")
	_reset()
	finish.start_marker = "Unknown"
	_check(not motion.valid_cast("left", spell.id), "Unknown boundary")
	finish.start_marker = "Windup"
	_check(not motion.valid_cast("left", spell.id), "Repeated marker across slices")

func _invalid() -> void:
	var spell := _spell("broken_test")
	var phase := _phase([_frame(0, .1, "Start", 0), _frame(.1, .1, "Impact", 1)])
	spell.gesture.phases = [phase]
	_check(motion.valid_cast("both", spell.id), "Invalid control")
	var frames: Array = phase.source.data
	spell.rules.hands = "either"
	_check(not motion.valid_cast("left", spell.id), "Paired source used on a single wrist by mistake")
	phase.extract_wrist = true
	for side in ["left", "right"]:
		var clip := motion._clip_for(side, spell)
		_check(clip != null and clip.frames[0].hands.size() == 1 and clip.frames[0].hands[0].side == side, "Wrong wrist extraction")
	_check(frames[0].hands.size() == 2, "Extraction modified the source")
	frames[0].hands.reverse()
	_check(not motion.valid_cast("left", spell.id), "Accepted inverted wrist samples")
	frames[0].hands.reverse()
	spell.rules.hands = "both"
	_check(not motion.valid_cast("both", spell.id), "Wrist extraction allowed on both hands")
	phase.extract_wrist = false
	for change in [{"time": 0.}, {"time": INF}, {"duration": -1.}, {"marker": 5}, {"marker": "Start"},
			{"hands": [frames[0].hands[0]]}, {"hands": [frames[0].hands[1], frames[0].hands[0]]}]:
		var original = frames[1]
		frames[1] = original.merged(change, true)
		_check(not motion.valid_cast("both", spell.id), "Accepted invalid frame " + str(change))
		frames[1] = original
	phase.clip = "charge"
	_check(not motion.valid_cast("both", spell.id), "Ambiguous phase source")

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	motion.marked.connect(func(_side, _kind, marker): marks.append(marker))
	motion.emitted.connect(_shot)
	_paired()
	_slices()
	_invalid()
	print("Gesture phase composition. Errors ", errors)
	quit(1 if errors else 0)
