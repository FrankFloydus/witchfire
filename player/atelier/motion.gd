extends RefCounted
## Each wrist owns its playback. A combined charge has one clock and one stream of markers.
signal marked(side: String, kind: String, marker: String)

const LIBRARY := preload("res://player/atelier/motion.json")
const STANCE := preload("res://player/atelier/paint/stance.json")
const EPS := 0.0000001
const SETTLE := 0.12
# Loop entry, first frame of the exit, minimum preparation before an early release.
const LOOPS := {
	"single": ["Charged", "Windup", "Gather"],
	"charge": ["Charged", "Windup", "Gather"],
	"ward": ["Hold", "Lower", "Hold"],
	"sustained": ["Emit", "Release", "Emit"],
	"undertow": ["Hold", "Release", "Hold"],
}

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
		return {"pose": a.pose, "side": a.side, "matrix": matrix, "bones": bones,
			"stance": lerpf(a.get("stance", 1.0), b.get("stance", 1.0), weight)}

class Playback:
	var side: String
	var kind: String
	var clip: Clip
	var markers: Array
	var next := 0
	var age := 0.0
	var released := INF
	var exit_at := INF
	var loop_start := 0.0
	var loop_end := INF
	var minimum := 0.0

	func _init(wrist: String, action: String, source: Clip) -> void:
		side = wrist
		kind = action
		clip = source
		markers = clip.marks.keys()
		if kind in LOOPS:
			var bounds: Array = LOOPS[kind]
			loop_start = clip.marks[bounds[0]]
			loop_end = clip.marks[bounds[1]]
			minimum = clip.marks[bounds[2]]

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
		if kind != "ward" and loop_end - time < 0.10:
			var weight := smoothstep(loop_end - 0.10, loop_end, time)
			return Clip.blend(hand, clip.hand(side_name, loop_start), weight)
		return hand

	func sample(side_name: String) -> Dictionary:
		if age < exit_at:
			return held_frame(side_name, age)
		var elapsed := age - exit_at
		var hand := clip.hand(side_name, loop_end + elapsed)
		# Match the held wrist into the windup, even on a partial charge.
		var settle := 0.03 if kind == "ward" else 0.075
		if elapsed < settle:
			return Clip.blend(hand, held_frame(side_name, exit_at), 1.0 - elapsed / settle)
		return hand

var _clips: Dictionary[String, Clip] = {}
var _playing: Dictionary[String, Playback] = {}
var _down := {}
var _clock := 0.0
var _gait := ""
var _phase := 0.0
var _settling := {}

func _init() -> void:
	for source: Dictionary in LIBRARY.data:
		var kind: String = source.id.get_slice("-", 0)
		_clips[source.id] = Clip.new(source.frames, STANCE.data.fade_seconds.get(kind, []))

func active(side: String) -> String:
	var take: Playback = _playing.get("both", _playing.get(side))
	return take.kind if take else ""

func held(side: String) -> bool:
	return _down.has("both") or _down.has(side)

func power(side: String) -> float:
	var take: Playback = _playing.get("both", _playing.get(side))
	if not take or take.kind not in ["charge", "single"]:
		return 0.0
	return minf(1.0, minf(take.age, take.released) / take.clip.marks.Charged)

func press(side: String, kind: String) -> void:
	var id := "charge" if side == "both" else kind + "-" + side
	if side == "both":
		if kind != "charge" or not _playing.is_empty() or not _down.is_empty():
			return
	elif side not in ["left", "right"] or id not in _clips or kind == "idle":
		return
	if held(side) or _playing.has("both"):
		return
	if _playing.has(side):
		# A second click can keep auto-fire going, never rewind a launch or recovery.
		if kind == "cast" and active(side) == "cast":
			_down[side] = true
		return
	_down[side] = true
	var take := Playback.new(side, kind, _clips[id])
	_playing[side] = take
	_advance(take, 0.0)

func release(side: String) -> void:
	if not _down.erase(side) or not _playing.has(side):
		return
	var take := _playing[side]
	if take.kind == "sustained" and take.age < take.minimum:
		# Releasing during the reach must not start a stream.
		_settle(side)
		_playing.erase(side)
	elif take.kind in LOOPS:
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

func cancel() -> void:
	for side in ["left", "right"]:
		if active(side):
			_settle(side)
	_playing.clear()
	_down.clear()

func locomotion(kind: String, phase: float) -> void:
	_gait = kind if kind in ["walk", "run", "jump"] else ""
	_phase = clampf(phase, 0.0, 1.0)

func sample(side: String) -> Dictionary:
	var take: Playback = _playing.get("both", _playing.get(side))
	if take:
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
	for take: Playback in _playing.values():
		_advance(take, delta)

func _advance(take: Playback, delta: float) -> void:
	var target := take.age + delta
	while _playing.get(take.side) == take:
		if take.next < take.markers.size():
			var marker: String = take.markers[take.next]
			var time: float = take.clip.marks[marker]
			if time < take.loop_end and time > take.exit_at + EPS:
				take.next += 1 # A partial charge skips the remaining preparation.
				continue
			var due := take.deadline(time)
			if due <= target + EPS:
				take.age = due
				take.next += 1
				marked.emit(take.side, take.kind, marker)
				continue # The receiver may have cancelled both wrists.
		var end := take.deadline(take.clip.duration)
		if target + EPS < end:
			take.age = maxf(take.age, target)
			return
		if take.kind != "cast" or not held(take.side):
			_playing.erase(take.side)
			return
		target = maxf(0.0, target - end)
		take.age = 0.0
		take.next = 0
