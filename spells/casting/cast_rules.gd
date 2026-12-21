extends Resource
## How one input drives a gesture. Menu and focus loss always cancel gameplay.
@export_enum("tap", "repeat", "hold", "charge", "channel") var activation := "tap"
@export_enum("either", "left", "right", "both") var hands := "either"
@export var cancel_before_minimum := false
@export var interruptible := true
@export var power_marker := ""

func allows(side: String) -> bool:
	if side == "both":
		return hands == "both"
	return side in ["left", "right"] and (hands == "either" or hands == side)

func loops() -> bool:
	return activation in ["hold", "charge", "channel"]

func valid_for(marks: Dictionary) -> bool:
	if not loops() and activation not in ["tap", "repeat"]:
		return false
	if activation == "charge" or not power_marker.is_empty():
		return marks.get(power_marker, 0.0) > 0.0
	return true

## Stateful actions must be paired even when the player releases immediately.
## An early exit skips part of the authored interval and shifts the exit markers.
func valid_pairs(gesture: Resource, marks: Dictionary, emissions: Array) -> bool:
	var held := loops()
	var minimum: float = gesture.minimum_time(marks) if held else INF
	var exit: float = marks[gesture.loop_end] if held else 0.
	for pair in [["gather", "projectile"], ["guard", "lower"], ["stream", "stop_stream"], ["catch", "crush"]]:
		var start := INF
		var finish := INF
		for event in emissions:
			var time: float = marks[event.marker]
			if event.action == pair[0]:
				if start != INF or time + event.delay > minimum:
					return false
				start = time + event.delay
			elif event.action == pair[1] and time >= exit:
				finish = minf(finish, time + event.delay)
		if start != INF and (finish == INF or finish <= start):
			return false
	return true
