extends RefCounted
## Each wrist owns its playback. A combined charge has one clock and one stream of markers.
signal marked(side: String, kind: String, marker: String)
signal emitted(side: String, kind: String, emission: Resource)

const Catalog := preload("res://framework/abilities/casting/ability_catalog.gd")
const LIBRARY := preload("res://game/characters/witch/atelier/BAKE_WitchMotion.json")
const STANCE := preload("res://data/tuning/TUN_HandStance.json")
const EPS := 0.0000001
const SETTLE := 0.12
const PAIR_WINDOW := 0.060

class Clip:
	var frames: Array
	var times := PackedFloat64Array()
	var marks := {}
	var duration: float

	func _init(source: Array, fade: Array) -> void:
		# Keep the resource immutable. Only casting clips have a transition
		# between the equipped resting stance and the authored launch pose.
		frames = source if fade.is_empty() else source.duplicate(true)
		if not fade.is_empty():
			for frame in frames:
				var weight := 1.0 - smoothstep(0.0, fade[0], frame.time)
				weight += 1.0 - smoothstep(0.0, fade[1], frames.back().time - frame.time)
				for hand in frame.hands:
					hand.stance = weight
		for frame: Dictionary in frames:
			times.append(frame.time)
			if frame.marker:
				marks[frame.marker] = frame.time
		duration = frames.back().time + frames.back().duration

	# Reuse side-specific samples including fitted equipment transforms. Only
	# the timeline metadata changes, so the shared painted hands stay intact.
	func sequence(gesture: Resource) -> Clip:
		var keys := [{"time": 0.0, "marker": "", "hands": frames[0].hands}]
		var seen := {}
		for i in gesture.key_markers.size():
			var marker: String = gesture.key_markers[i]
			var frame: Dictionary = frames[times.bsearch(marks[marker])]
			keys.append({"time": gesture.key_times[i], "marker": "" if seen.has(marker) else marker,
				"hands": frame.hands})
			seen[marker] = true
		# Leave the closing pose visible before the wrist returns to idle.
		var tail := minf(frames.back().duration, (gesture.duration - keys.back().time) * 0.5)
		keys.append({"time": gesture.duration - tail, "marker": "", "hands": frames.back().hands, "duration": tail})
		for i in keys.size() - 1:
			keys[i].duration = keys[i + 1].time - keys[i].time
		return Clip.new(keys, [])

	func hand(side: String, time: float) -> Dictionary:
		var i := maxi(0, times.bsearch(time + EPS, false) - 1)
		var pair: Array = frames[i].hands
		var wrist := int(side == "right" and pair.size() == 2)
		var current: Dictionary = pair[wrist]
		if i + 1 == frames.size() or time <= times[i] + EPS:
			return current
		var next: Dictionary = frames[i + 1].hands[wrist]
		# Keep the drawing and its articulation until the next painting actually starts.
		return blend(current, next, inverse_lerp(times[i], times[i + 1], time))

	static func blend(a: Dictionary, b: Dictionary, weight: float) -> Dictionary:
		var matrix := []
		for i in 6:
			matrix.append(lerpf(a.matrix[i], b.matrix[i], weight))
		var bones: Dictionary = a.bones
		if a.pose == b.pose:
			bones = {}
			for joint: String in a.bones:
				bones[joint] = lerpf(a.bones[joint], b.bones.get(joint, 0.0), weight)
		var result := {"pose": a.pose, "side": a.side, "matrix": matrix, "bones": bones,
			"stance": lerpf(a.get("stance", 1.0), b.get("stance", 1.0), weight)}
		if a.has("center_at"):
			result.center_at = a.center_at
		return result

class Grip:
	var speed := 1.0
	var noise := 1.0
	var strength := 1.0

class Playback:
	var side: String
	var kind: String
	var instance_id: int
	var definition: Resource
	var clip: Clip
	var grip: Grip
	var finger_offset := 0.0
	var markers: Array
	var next := 0
	var speed := 1.0
	var delay := 0.0
	var pair_until := -INF
	var age := 0.0
	var released := INF
	var exit_at := INF
	var loop_start := 0.0
	var loop_end := INF
	var minimum := 0.0
	var pending: Array[Resource] = []
	var due_times: Array[float] = []

	func _init(wrist: String, spell: Resource, source: Clip, settings: Grip) -> void:
		side = wrist
		definition = spell
		kind = spell.id
		clip = source
		grip = settings
		markers = clip.marks.keys()
		if spell.rules.loops():
			var gesture: Resource = spell.gesture
			loop_start = clip.marks[gesture.loop_start]
			loop_end = clip.marks[gesture.loop_end]
			minimum = gesture.minimum_time(clip.marks)

	func first_shot() -> float:
		var first := INF
		for emission: Resource in definition.emissions:
			if emission.action == "projectile":
				first = minf(first, clip.marks[emission.marker] + emission.delay)
		return first / speed

	# A repeat has no held loop, so the next deadline is in clip seconds.
	func repeat_step() -> float:
		var due := clip.duration
		if next < markers.size():
			due = clip.marks[markers[next]]
		if not due_times.is_empty():
			due = minf(due, due_times[0])
		return delay + (due - age) / speed

	# Only markers actually reached can schedule an emission. Equal delays keep file order.
	func schedule(marker: String) -> void:
		for emission: Resource in definition.emissions:
			if emission.marker == marker:
				var due: float = age + emission.delay
				var index := due_times.bsearch(due, false)
				due_times.insert(index, due)
				pending.insert(index, emission)

	# Time only wraps for sampling. Each marker has a single deadline per activation.
	func deadline(time: float) -> float:
		if time >= loop_end:
			return exit_at + (time - loop_end)
		return time

	func held_frame(side_name: String, time: float) -> Dictionary:
		if time >= loop_end:
			time = loop_start + fposmod(time - loop_start, loop_end - loop_start)
		var hand := clip.hand(side_name, time)
		# The sampled streams and grips end slightly off their first held pose.
		if definition.gesture.blend_loop and loop_end - time < 0.10:
			var weight := smoothstep(loop_end - 0.10, loop_end, time)
			return Clip.blend(hand, clip.hand(side_name, loop_start), weight)
		return hand

	func held_pose(side_name: String, time: float) -> Dictionary:
		var hand := held_frame(side_name, time)
		if not definition.gesture.expressive or hand.bones.is_empty():
			return hand
		if finger_offset == 0.0 and grip.strength == 1.0 and grip.noise == 1.0:
			return hand
		# Only retime the fingers. The wrist, release and markers keep their
		# original clock. Never change a frame in the shared clip.
		var phase := time + finger_offset
		var bones: Dictionary = hand.bones if finger_offset == 0.0 else held_frame(side_name, phase).bones
		var tuned := bones.duplicate()
		if grip.noise != 1.0:
			# Tremor is baked into the samples. Scale the deviation from a
			# short local average, preserving the slower curl of the fingers.
			var before: Dictionary = held_frame(side_name, maxf(0., phase - .06)).bones
			var after: Dictionary = held_frame(side_name, phase + .06).bones
			for joint in bones:
				var v: float = bones[joint]
				var smooth: float = (before.get(joint, v) + 2.0 * v + after.get(joint, v)) * .25
				tuned[joint] = lerpf(smooth, v, grip.noise)
		for joint in tuned:
			tuned[joint] *= grip.strength
		hand = hand.duplicate()
		hand.bones = tuned
		return hand

	func sample(side_name: String) -> Dictionary:
		if age < exit_at:
			return held_pose(side_name, age)
		var elapsed := age - exit_at
		var hand := clip.hand(side_name, loop_end + elapsed)
		# Match the held wrist into the windup, even on a partial charge.
		var settle: float = definition.gesture.settle
		if elapsed < settle:
			return Clip.blend(hand, held_pose(side_name, exit_at), 1.0 - elapsed / settle)
		return hand

var catalog := Catalog.new()
var _last_instance := 0
var _clips: Dictionary[String, Clip] = {}
var _playing: Dictionary[String, Playback] = {}
var _down := {}
var _clock := 0.0
var _gait := ""
var _phase := 0.0
var _settling := {}
var _grip := Grip.new()
var _mode := "independent"
var _speeds := {}

func configure_casting(config: Dictionary) -> void:
	var mode = config.get("mode")
	_mode = mode if mode in ["alternating", "synchronized"] else "independent"
	for side in ["left", "right"]:
		var speed = config.get(side + "_speed")
		_speeds[side] = clampf(speed, 0.5, 2.0) if (speed is float or speed is int) and is_finite(speed) else 1.0

func configure(channel: Dictionary) -> void:
	# The exported clips already contain the default expressive grip.
	_grip.speed = roundf(channel.get("finger_speed", 1.65) * 100.) / 165.
	_grip.noise = roundf(channel.get("finger_noise", .60) * 100.) / 60.
	_grip.strength = {"original": 0.0, "subtle": .46}.get(channel.get("motion", ""), 1.0)

func _init() -> void:
	for source: Dictionary in LIBRARY.data:
		if source.frames.is_empty():
			continue
		var kind: String = source.id.get_slice("-", 0)
		_clips[source.id] = Clip.new(source.frames, STANCE.data.fade_seconds.get(kind, []))

func current(side: String) -> Playback:
	return _playing.get("both", _playing.get(side))

func active(side: String) -> String:
	var take := current(side)
	return take.kind if take else ""

func held(side: String) -> bool:
	return _down.has("both") or _down.has(side)

func power(side: String) -> float:
	var take := current(side)
	if not take or take.definition.rules.power_marker.is_empty():
		return 0.0
	var full: float = take.clip.marks[take.definition.rules.power_marker]
	return minf(1.0, minf(take.age, take.released) / full)

## Strongest charge and grip respectively. Negative means ease back to rest.
func lens_progress() -> Vector2:
	var progress := Vector2(-1., -1.)
	for take: Playback in _playing.values():
		var view: Resource = take.definition.presentation
		# Held lenses ease off on mouse-up. A tap carries through its final cue.
		if view.lens == "none" or take.released != INF or take.delay > 0.0:
			continue
		var marks := take.clip.marks
		var start: float = marks.get(view.lens_start, 0.0)
		if take.age < start or take.age >= marks.get(view.lens_end, INF):
			continue
		var axis := 0 if view.lens == "charge" else 1
		var weight := minf(1.0, inverse_lerp(start, marks[view.lens_full], take.age))
		progress[axis] = maxf(progress[axis], weight)
	return progress

## Validate authoring data against the actual wrist. Left and right timings can differ.
func valid_cast(side: String, kind: String) -> bool:
	return _clip_for(side, catalog.get_spell(kind)) != null

func _gesture_clip(side: String, gesture: Resource) -> Clip:
	if gesture.phases.is_empty():
		return _clips.get(gesture.clip_id(side))
	if not gesture.clip.is_empty() or not gesture.key_markers.is_empty():
		return null
	var frames := []
	var seen := {}
	for phase: Resource in gesture.phases:
		if not phase or not phase.append_to(side, _clips, frames, seen):
			return null
	return Clip.new(frames, [])

func _clip_for(side: String, spell: Resource) -> Clip:
	if not spell or not spell.rules or not spell.gesture or not spell.presentation:
		return null
	var rules: Resource = spell.rules
	var gesture: Resource = spell.gesture
	if not rules.allows(side):
		return null
	var clip := _gesture_clip(side, gesture)
	if not clip or clip.frames.is_empty() or clip.frames[0].hands.size() != (2 if side == "both" else 1):
		return null
	if not gesture.valid_for(clip.marks, rules.loops()):
		return null
	if not gesture.key_markers.is_empty():
		clip = clip.sequence(gesture)
	var marks := clip.marks
	if not rules.valid_for(marks):
		return null
	var view: Resource = spell.presentation
	if view.lens != "none":
		if view.lens not in ["charge", "grip"]:
			return null
		var start: float = 0.0 if view.lens_start.is_empty() else marks.get(view.lens_start, INF)
		var full: float = marks.get(view.lens_full, 0.0)
		var end: float = INF if view.lens_end.is_empty() else marks.get(view.lens_end, 0.0)
		if not (start < full and full <= end):
			return null
	var earliest: float = gesture.minimum_time(marks) if rules.cancel_before_minimum else 0.0
	for emission: Resource in spell.emissions:
		if not emission or not marks.has(emission.marker) or not is_finite(emission.delay) or emission.delay < 0.:
			return null
		var due: float = marks[emission.marker] + emission.delay
		if due < earliest or due > clip.duration + EPS:
			return null
	if not rules.valid_pairs(gesture, marks, spell.emissions):
		return null
	return clip

func press(side: String, kind: String, opposite := "") -> void:
	if side == "both" and (not _playing.is_empty() or not _down.is_empty()):
		return
	if held(side) or _playing.has("both"):
		return
	if _playing.has(side):
		# A second click can keep auto-fire going, never rewind a launch or recovery.
		if active(side) == kind and _playing[side].definition.rules.activation == "repeat":
			_down[side] = true
		return
	var spell: Resource = catalog.get_spell(kind)
	var clip := _clip_for(side, spell)
	if not clip:
		return
	_down[side] = true
	var take := Playback.new(side, spell, clip, _grip)
	take.speed = spell.gesture.speed * _speeds.get(side, 1.0)
	_playing[side] = take
	_begin_cycle(take)
	if _mode != "independent" and spell.rules.activation == "repeat" and opposite:
		_pair_start(take, opposite)
	_advance(take, 0.0)

# Only coordinate fresh presses. Recovery, repeat cycles and rearming never reopen
# the window. Keep pending taps in _playing so mouse-up ends repeat, not the shot.
func _pair_start(take: Playback, opposite: String) -> void:
	var peer := catalog.get_spell(opposite)
	if not peer or peer.rules.activation != "repeat":
		return
	var first := current("right" if take.side == "left" else "left")
	if not first:
		take.pair_until = _clock + PAIR_WINDOW
		if _mode == "synchronized":
			take.delay = PAIR_WINDOW
		return
	if first.kind != opposite or _clock + EPS >= first.pair_until:
		return
	first.pair_until = -INF
	var lead := first.first_shot()
	var follow := take.first_shot()
	if not is_finite(lead) or not is_finite(follow):
		return
	if _mode == "synchronized":
		# The first wrist is still waiting. Align actual projectile markers,
		# including authored delays, without retiming either gesture.
		first.delay = maxf(0.0, follow - lead)
		take.delay = maxf(0.0, lead - follow)
		_advance(first, 0.0)
	else:
		take.delay = maxf(0.0, lead + (first.clip.duration * 0.5 - first.age) / first.speed - follow)

func _begin_cycle(take: Playback) -> void:
	_last_instance += 1
	take.instance_id = _last_instance
	take.pair_until = -INF
	take.age = 0.0
	take.next = 0
	take.finger_offset = 0.0
	take.pending.clear()
	take.due_times.clear()

func release(side: String) -> void:
	if not _down.erase(side) or not _playing.has(side):
		return
	var take := _playing[side]
	if take.definition.rules.cancel_before_minimum and take.age < take.minimum:
		cancel_wrist(side)
	elif take.definition.rules.loops():
		take.released = take.age
		take.exit_at = maxf(take.minimum, take.age)
		_advance(take, 0.0)

func _settle(side: String) -> void:
	_settling[side] = {"hand": sample(side), "start": _clock}

func cancel_wrist(side: String) -> void:
	if _playing.has("both"):
		cancel()
		return
	if _playing.has(side):
		_settle(side)
		_playing.erase(side)
	_down.erase(side)

func cancel(immediate := false) -> void:
	if immediate:
		_settling.clear()
	for side in ["left", "right"]:
		if not immediate and active(side):
			_settle(side)
	_playing.clear()
	_down.clear()

func locomotion(kind: String, phase: float) -> void:
	_gait = kind if kind in ["walk", "run", "jump"] else ""
	_phase = clampf(phase, 0.0, 1.0)

func sample(side: String) -> Dictionary:
	var take: Playback = _playing.get("both", _playing.get(side))
	if take and take.delay <= 0.0:
		return take.sample(side)
	var clip := _clips[_gait if _gait else "idle-both"]
	var hand := clip.hand(side, _phase * clip.duration if _gait else fposmod(_clock, clip.duration))
	if _settling.has(side):
		var from: Dictionary = _settling[side]
		return Clip.blend(hand, from.hand, 1.0 - smoothstep(0.0, SETTLE, _clock - from.start))
	return hand

func advance(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	_clock += delta
	for side in _settling.keys():
		if _clock - _settling[side].start >= SETTLE:
			_settling.erase(side)
	# Two fast wrists may cross several launches in one slow tick. Advance
	# together to each deadline instead of exhausting one wrist first.
	while delta > 0.0:
		var step := delta
		if _playing.size() == 2:
			var left := _playing["left"]
			var right := _playing["right"]
			if left.definition.rules.activation == "repeat" and right.definition.rules.activation == "repeat":
				step = minf(step, maxf(EPS, minf(left.repeat_step(), right.repeat_step())))
		for take: Playback in _playing.values():
			_advance(take, step)
		delta -= step

func _advance(take: Playback, delta: float) -> void:
	if take.delay > 0.0:
		if delta + EPS < take.delay:
			take.delay -= delta
			return
		delta = maxf(0.0, delta - take.delay)
		take.delay = 0.0
	var target := take.age + delta * take.speed
	if take.definition.gesture.expressive and take.age < take.exit_at:
		var held_time := maxf(0., minf(target, take.exit_at) - maxf(take.age, take.loop_start))
		take.finger_offset += held_time * (_grip.speed - 1.0)
	while _playing.get(take.side) == take:
		var due := INF
		if take.next < take.markers.size():
			var time: float = take.clip.marks[take.markers[take.next]]
			if time < take.loop_end and time > take.exit_at + EPS:
				take.next += 1 # A partial charge skips the remaining preparation.
				continue
			due = take.deadline(time)
		var end := take.deadline(take.clip.duration)
		# Sample the exact emission pose even when one tick crosses several events.
		if not take.pending.is_empty() and take.due_times[0] <= minf(due, minf(end, target) + EPS):
			take.age = take.due_times.pop_front()
			emitted.emit(take.side, take.kind, take.pending.pop_front())
			continue
		if due <= target + EPS:
			var marker: String = take.markers[take.next]
			take.age = due
			take.next += 1
			take.schedule(marker)
			marked.emit(take.side, take.kind, marker)
			continue # The receiver may have cancelled both wrists.
		if target + EPS < end:
			take.age = maxf(take.age, target)
			return
		if take.definition.rules.activation != "repeat" or not held(take.side):
			_playing.erase(take.side)
			return
		target = maxf(0.0, target - end)
		_begin_cycle(take)
