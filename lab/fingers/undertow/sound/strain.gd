extends AudioStreamPlayer
## Bed beneath the existing catch and impact. Never sound in rehearsal.
@export_range(-42., -6., .5, "suffix:dB") var sustain_db := -17.
@onready var spell := get_parent()
var _level := 0.

func _ready() -> void:
	set_process(false)
	spell.caught.connect(_start)
	spell.crushed.connect(_silence.unbind(1))

func _start() -> void:
	_level = 0.
	volume_db = -70.
	pitch_scale = 1.
	play()
	set_process(true)

func _process(delta: float) -> void:
	if not spell.active or not is_instance_valid(spell.captive.target):
		_silence()
		return
	_level = move_toward(_level, 1., delta * 2.45)
	pitch_scale = move_toward(pitch_scale, 1.26 if spell.closing else 1., delta * 1.83)
	volume_db = sustain_db + linear_to_db(maxf(.001, _level)) + (pitch_scale - 1.) * 10.

func _silence() -> void:
	stop()
	set_process(false)
