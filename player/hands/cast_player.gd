extends AnimationPlayer

signal release_reached

## Move the orange Release marker to change only the launch time.
## Disable this option to follow the method key instead.
@export var follow_release_marker := true

var release_pending := false
var _marker_time := -1.0
var _method_reached := false

func _ready() -> void:
	mixer_applied.connect(_after_pose)

func start_clip(clip_name: StringName, arm_release := false) -> void:
	stop(true)
	release_pending = arm_release
	_method_reached = false
	_marker_time = -1.0
	var clip := get_animation(clip_name)
	if arm_release and follow_release_marker and clip.has_marker(&"Release"):
		_marker_time = clampf(clip.get_marker_time(&"Release"), 0.0, clip.length)
	play(clip_name, 0.0)
	advance(0.0)

func method_reached() -> void:
	_method_reached = true

# Method tracks run before the mixer writes the interpolated transforms.
# Emit once the launch points match the wrist positions for this frame.
func _after_pose() -> void:
	if not release_pending:
		return
	if _marker_time >= 0.0:
		if current_animation_position + 0.000001 < _marker_time:
			return
	elif not _method_reached:
		return
	release_pending = false
	release_reached.emit()
