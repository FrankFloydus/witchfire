extends Sprite2D
## Layer the charged grip on the painted wrist. The parent wrist keeps its
## authored reach and launch point. The left painting already mirrors X.
const HandMotion := preload("res://lab/fingers/motion/hand_motion.gd")

## Keyed on each wrist. Keep full effort on both sides of the Hold loop.
@export_range(0., 1., .01) var effort := 0.
var motion: HandMotion
var _seconds := 0.

func _process(delta: float) -> void:
	if not visible or effort <= 0.:
		if _seconds > 0.:
			_seconds = 0.
			_pose(Vector4.ZERO)
		return
	# Keep real time across the clip wrap, even with live tuning at zero.
	_seconds += delta
	var strength := motion.channel_tremor if motion else .60
	_pose(HandMotion.channel_strain(_seconds, scale.x < 0.) * (strength * effort))

func _pose(wave: Vector4) -> void:
	# The wrist follows the pull a little later than the fingertips. Weight
	# their difference so fast contractions read over the slow lift.
	var side := signf(scale.x)
	position = Vector2(side * 6.8 * (wave.y - .85 * wave.z), -7.3 * (wave.x - .5 * wave.z))
	rotation = side * .024 * wave.x
	material.set_shader_parameter(&"strain", Vector2(wave.y, wave.w))
