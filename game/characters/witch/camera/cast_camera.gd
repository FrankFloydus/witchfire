extends Camera3D
## Render only. Keep the witch's Eye unchanged for aiming and spell launches.
@export_range(.05, .6, .01, "suffix:s") var recovery := .20

class Response:
	var pull := 0.
	var tremor := 0.
	var _return_from := 0.
	var _shake_from := 0.
	var _return_time := 0.

	func sample(progress: float, delta: float, duration: float) -> void:
		if progress >= 0.:
			# A fresh press during recovery should not snap the lens open.
			pull = maxf(smoothstep(0., 1., progress), pull - delta / duration)
			tremor = smoothstep(0., .86, progress)
			_return_from = pull
			_shake_from = tremor
			_return_time = 0.
		elif pull > 0.:
			_return_time += delta
			pull = _return_from * (1. - smoothstep(0., duration, _return_time))
			tremor = _shake_from * (1. - smoothstep(0., .075, _return_time)) if pull > 0. else 0.

var motion := preload("res://game/characters/witch/camera/camera_motion.gd").new()
var jitter := Vector3.ZERO
var _eye: Camera3D
var _hero
var _phase := 0.
var _charge := Response.new()
var _lift := Response.new()
var _channel := {}
var _grasp := {}

func bind(hero) -> void:
	_hero = hero
	_eye = hero.eye
	near = _eye.near
	far = _eye.far
	keep_aspect = _eye.keep_aspect
	cull_mask = _eye.cull_mask
	environment = _eye.environment
	attributes = _eye.attributes
	cancel()

func configure(channel: Dictionary, grasp: Dictionary) -> void:
	_channel = channel.duplicate()
	_grasp = grasp.duplicate()

func contact(point: Vector3, feedback: Dictionary) -> void:
	motion.contact(_eye.global_position.distance_to(point), feedback)

func cancel() -> void:
	motion.cancel()
	_charge = Response.new()
	_lift = Response.new()
	_restore()

func _restore() -> void:
	jitter = Vector3.ZERO
	if not _eye:
		return
	if current:
		_eye.make_current()
	fov = _eye.fov
	global_transform = _eye.global_transform

func _process(delta: float) -> void:
	if not _eye:
		return
	var progress := Vector2(-1., -1.)
	if _hero.gestures:
		progress = _hero.gestures.playback.lens_progress()
	_charge.sample(progress.x, delta, recovery)
	_lift.sample(progress.y, delta, recovery)
	# Two wrists can hold unrelated spells. Take the stronger of each effect,
	# keeping one phase when the stronger tremor or its frequency changes.
	var zoom := maxf(_charge.pull * _channel.get("fov_pull", 5.), _lift.pull * _grasp.get("fov_pull", 3.))
	var channel_shake: float = _charge.tremor * _channel.get("shake", .26)
	var grasp_shake: float = _lift.tremor * _grasp.get("shake", .14)
	var shake := maxf(channel_shake, grasp_shake)
	motion.sample(_hero.gestures.playback if _hero.gestures else null, delta)
	if zoom <= 0. and shake <= 0. and motion.rotation.is_zero_approx() and is_zero_approx(motion.depth) and is_zero_approx(motion.fov):
		if current:
			_restore()
		return
	var profile := _grasp if grasp_shake > channel_shake else _channel
	_phase += TAU * profile.get("shake_rate", 11.) * delta
	var t := _phase
	var x := .56 * sin(t) + .29 * sin(.53*t+.7) + .15 * sin(1.19*t)
	var y := .47 * sin(.83*t+1.6) + .32 * sin(.39*t) + .14 * sin(1.12*t)
	var z := .30 * sin(.64*t-.35) + .16 * sin(.93*t)
	jitter = Vector3(x, y, z) * deg_to_rad(.95) * shake
	jitter += motion.rotation * (PI / 180.)
	fov = clampf(_eye.fov - zoom + motion.fov, 1., 179.)
	global_transform = _eye.global_transform * Transform3D(Basis.from_euler(jitter), Vector3.FORWARD * motion.depth * .01)
	if not current:
		make_current()
