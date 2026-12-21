extends Camera3D
## Render-only lens. The witch's Eye still owns targeting and projectile rays.
@export_group("Channel")
@export_range(0., 15., .5, "suffix:°") var fov_pull := 5.
@export_range(0., 1., .01) var shake := .26
@export_range(2., 24., 1., "suffix:Hz") var shake_rate := 11.
@export_range(.05, .6, .01, "suffix:s") var recovery := .20
## Optional independent cast. Its lens_progress runs from 0 to 1, or -1 on release.
@export var other_cast: Node

class Response:
	var pull := 0.
	var tremor := 0.
	var _return_from := 0.
	var _shake_from := 0.
	var _return_time := 0.

	func sample(progress: float, delta: float, recovery: float) -> void:
		if progress >= 0.:
			# A fresh press during recovery should not snap the lens open.
			pull = maxf(smoothstep(0., 1., progress), pull - delta / recovery)
			tremor = smoothstep(0., .86, progress)
			_return_from = pull
			_shake_from = tremor
			_return_time = 0.
		elif pull > 0.:
			# Ease out over recoil, fading the tremor before projectile release.
			_return_time += delta
			pull = _return_from * (1. - smoothstep(0., recovery, _return_time))
			tremor = _shake_from * (1. - smoothstep(0., .075, _return_time)) if pull > 0. else 0.

var amount := 0.
var jitter := Vector3.ZERO
var _eye: Camera3D
var _hero
var _phase := 0.
var _charge := Response.new()
var _other := Response.new()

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

func cancel() -> void:
	amount = 0.
	_charge = Response.new()
	_other = Response.new()
	jitter = Vector3.ZERO
	_restore()

func _restore() -> void:
	if current:
		_eye.make_current()
	fov = _eye.fov
	global_transform = _eye.global_transform

func _process(delta: float) -> void:
	if not _eye:
		return
	var progress := clampf(_hero.charge, 0., 1.) if _hero._charging else -1.
	_charge.sample(progress, delta, recovery)
	amount = _charge.pull
	var intensity := _charge.tremor
	if other_cast:
		# Each hand fades independently. Share one lens and one shake phase.
		_other.sample(other_cast.lens_progress, delta, recovery)
		amount = maxf(amount, _other.pull)
		intensity = maxf(intensity, _other.tremor)
	if amount <= 0. or (shake == 0. and fov_pull == 0.):
		jitter = Vector3.ZERO
		if current:
			_restore()
		return
	# Integrate the frequency so dragging the rate slider cannot skip phase.
	_phase += TAU * shake_rate * delta
	var t := _phase
	var x := .56 * sin(t) + .29 * sin(.53*t+.7) + .15 * sin(1.19*t)
	var y := .47 * sin(.83*t+1.6) + .32 * sin(.39*t) + .14 * sin(1.12*t)
	var z := .30 * sin(.64*t-.35) + .16 * sin(.93*t)
	jitter = Vector3(x, y, z) * deg_to_rad(.95) * intensity * shake
	fov = maxf(1., _eye.fov - fov_pull * amount)
	global_transform = _eye.global_transform * Transform3D(Basis.from_euler(jitter), Vector3.ZERO)
	if not current:
		make_current()
