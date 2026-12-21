extends Resource
const Phase := preload("res://framework/abilities/gestures/gesture_phase.gd")
## Baked clip stem for a wrist, or the full clip ID for a paired action.
@export var clip := ""
## Alternatively, leave clip empty and join these phases on one playback clock.
@export var phases: Array[Phase] = []
@export_range(0.01, 10.0, 0.01, "or_greater") var speed := 1.0
@export_group("Held interval")
@export var loop_start := ""
@export var loop_end := ""
## Earliest exit. Defaults to loop_start when omitted.
@export var minimum := ""
@export var expressive := false
@export var blend_loop := true
@export_range(0., 1., 0.001, "suffix:s") var settle := 0.075
@export_group("Optional pose sequence")
## Select intermediate poses from the baked clip for a tap or repeat.
## Reusing a pose on the way back fires its marker only on the first visit.
@export var key_markers := PackedStringArray()
@export var key_times := PackedFloat64Array()
## Total time including the first and last samples of the source clip.
@export_range(0., 10., 0.001, "suffix:s") var duration := 0.0

func clip_id(side: String) -> String:
	return clip if side == "both" else clip + "-" + side

func minimum_time(marks: Dictionary) -> float:
	return marks.get(minimum, marks.get(loop_start, 0.0))

func valid_for(marks: Dictionary, loops: bool) -> bool:
	if not is_finite(speed) or speed <= 0.0 or not is_finite(settle) or settle < 0.0:
		return false
	if key_markers.size() != key_times.size():
		return false
	if not key_markers.is_empty():
		if loops or not is_finite(duration) or duration < 0.001:
			return false
		var previous := 0.0
		for i in key_markers.size():
			var time := key_times[i]
			if not marks.has(key_markers[i]) or not is_finite(time) or time <= previous or time >= duration:
				return false
			previous = time
	if not loops:
		return loop_start.is_empty() and loop_end.is_empty() and minimum.is_empty()
	if not marks.has(loop_start) or not marks.has(loop_end) or marks[loop_start] >= marks[loop_end]:
		return false
	return minimum.is_empty() or (marks.has(minimum) and marks[minimum] <= marks[loop_start])
