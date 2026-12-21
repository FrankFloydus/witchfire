extends Resource
## Choose one source. A JSON array contains complete frames in local seconds.
## A library clip uses its stem for a wrist or its full ID for both hands.
@export var source: JSON
@export var clip := ""
## A paired JSON can carry both variants for independent one-handed casts.
@export var extract_wrist := false
## Optional slice. Include the start marker and leave the end to the next phase.
@export var start_marker := ""
@export var end_marker := ""

func append_to(side: String, library: Dictionary, frames: Array, seen: Dictionary) -> bool:
	if (source != null) == (not clip.is_empty()):
		return false
	if extract_wrist and (not source or side not in ["left", "right"]):
		return false
	var samples: Array
	if source:
		if not source.data is Array:
			return false
		samples = source.data
	else:
		var id := clip if side == "both" else clip + "-" + side
		if not library.has(id):
			return false
		samples = library[id].frames
	if samples.is_empty():
		return false
	var indices := {}
	var expected := 0.0
	for i in samples.size():
		var frame = samples[i]
		if not frame is Dictionary or not _number(frame.get("time")) or not _number(frame.get("duration")):
			return false
		if frame.duration <= 0.0 or absf(frame.time - expected) > 0.00001:
			return false
		if (i == 0 and frame.time != 0.0) or (i > 0 and frame.time <= samples[i - 1].time):
			return false
		expected = frame.time + frame.duration
		if not is_finite(expected) or not frame.get("marker") is String:
			return false
		if frame.marker:
			if indices.has(frame.marker) or frame.marker != frame.marker.strip_edges():
				return false
			indices[frame.marker] = i
	var first: int = 0 if start_marker.is_empty() else indices.get(start_marker, -1)
	var end: int = samples.size() if end_marker.is_empty() else indices.get(end_marker, -1)
	if first < 0 or first >= end:
		return false
	var offset: float = 0.0 if frames.is_empty() else frames.back().time + frames.back().duration
	for i in range(first, end):
		var frame: Dictionary = samples[i]
		if not _valid_hands(frame.get("hands"), "both" if extract_wrist else side):
			return false
		if frame.marker:
			if seen.has(frame.marker):
				return false
			seen[frame.marker] = true
		# Retain the painted samples. Only the playback clock belongs to this cast.
		var key := frame.duplicate()
		if extract_wrist:
			key.hands = [frame.hands[int(side == "right")]]
		key.time = offset + (frame.time - samples[first].time)
		frames.append(key)
	return true

static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)

static func _valid_hands(hands: Variant, side: String) -> bool:
	if not hands is Array or hands.size() != (2 if side == "both" else 1):
		return false
	for i in hands.size():
		var hand = hands[i]
		var wrist: String = ["left", "right"][i] if side == "both" else side
		if not hand is Dictionary or hand.get("side") != wrist:
			return false
		if not hand.get("pose") is String or hand.pose.is_empty() or not hand.get("bones") is Dictionary:
			return false
		if not hand.get("matrix") is Array or hand.matrix.size() != 6 or not _number(hand.get("stance", 1.0)):
			return false
		for value in hand.matrix:
			if not _number(value):
				return false
		for joint in hand.bones:
			if not joint is String or not _number(hand.bones[joint]):
				return false
	return true
