extends Node2D

signal launched

## Keyed on the animation timeline. When a hand reaches the centre, its
## position no longer depends on the distance to the edge of the viewport.
@export_range(0.0, 1.0) var reach := 0.0
@onready var player := $AnimationPlayer
var _repeat := false

func _ready() -> void:
	player.release_reached.connect(_publish_launch)
	player.mixer_applied.connect(_finish_gesture)

func cast() -> void:
	# A repeat on the last rendered frame must not erase a late release.
	if player.release_pending:
		_repeat = true
		return
	_repeat = false
	player.start_clip(&"cast", true)

func channel() -> void:
	_repeat = false
	player.start_clip(&"charge")

func push() -> void:
	_repeat = false
	player.start_clip(&"release")

func rest() -> void:
	_repeat = false
	player.start_clip(&"idle")

func _finish_gesture() -> void:
	# animation_finished precedes mixer_applied. Let the final pose fire first.
	if player.is_playing():
		return
	var clip: StringName = player.assigned_animation
	if clip == &"cast" and _repeat:
		cast()
	elif clip == &"cast" or clip == &"release":
		rest()

func _release() -> void:
	player.method_reached()

func _publish_launch() -> void:
	launched.emit()
