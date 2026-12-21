extends RefCounted
## Preparation follows the authored wrist clock. Release and contact impulses
## are in real seconds so faster casting cannot stretch the physical response.
const Profile := preload("res://game/characters/witch/camera/camera_profile.gd")

var rotation := Vector3.ZERO # degrees
var depth := 0. # cm, positive towards the target
var fov := 0. # additive degrees
var _amount := 1.
var _profiles := {}
var _pulses: Array[Dictionary] = []
var _generation := 0

func configure(settings: Dictionary) -> void:
	var values := Profile.restore(settings)
	_amount = values.amount
	for id in Profile.TITLES:
		var parameters := {}
		for key in Profile.BASE:
			parameters[key] = values[id + "." + key]
		_profiles[id] = parameters
	if _amount == 0.:
		cancel()

func cancel() -> void:
	_generation += 1
	_pulses.clear()
	_clear()

func _clear() -> void:
	rotation = Vector3.ZERO
	depth = 0.
	fov = 0.

func launch(ctx) -> Dictionary:
	if _amount == 0. or not _profiles.has(ctx.motion_profile):
		return {}
	var p: Dictionary = _profiles[ctx.motion_profile]
	var gain: float = 1. + p.boost * ctx.charge_fraction
	_pulses.append({"age": 0., "profile": p, "strength": gain,
		"side": -1. if ctx.side == "left" else 1., "launch": true})
	if p.impact == 0.:
		return {}
	return {"generation": _generation, "profile": ctx.motion_profile, "strength": gain}

func contact(distance: float, feedback: Dictionary) -> void:
	if feedback.get("generation") != _generation:
		return
	var p: Dictionary = _profiles[feedback.profile]
	var strength: float = feedback.strength * (1. - smoothstep(0., p.radius, distance))
	if strength > 0.:
		_pulses.append({"age": 0., "profile": p, "strength": strength, "side": 1., "launch": false})

func sample(playback, delta: float) -> void:
	_clear()
	if _amount == 0.:
		return
	if playback:
		var both = playback.current("both")
		if both:
			_prepare(both, playback)
		else:
			_prepare(playback.current("left"), playback)
			_prepare(playback.current("right"), playback)
	for i in range(_pulses.size() - 1, -1, -1):
		var pulse := _pulses[i]
		var p: Dictionary = pulse.profile
		_impulse(pulse, p)
		pulse.age += delta
		if pulse.age >= maxf(p.duration, p.recovery if pulse.launch else 0.):
			_pulses.remove_at(i)
	# Bound overlapping impulses independently of fire rate and target count.
	rotation = (rotation * _amount).limit_length(4.)
	depth = clampf(depth * _amount, -12., 12.)
	fov = clampf(fov * _amount, -15., 10.)

func _prepare(take, playback) -> void:
	if not take or take.delay > 0.:
		return
	var look = take.definition.presentation
	if not _profiles.has(look.motion_profile):
		return
	var shot: float = take.first_shot() * take.speed
	if not is_finite(shot) or shot <= 0.:
		return
	var fire: float = take.deadline(shot)
	if take.age >= fire:
		return
	var p: Dictionary = _profiles[look.motion_profile]
	var mirrored := -1. if take.side == "left" else 1.
	# Quick throws lead with the shoulder. A thrust waits at the back of
	# the stroke for the live release, even when the hold is cut short.
	var start: float = shot * .32
	var draw_end := start
	if not look.thrust_marker.is_empty():
		var marker: float = take.clip.marks[look.thrust_marker]
		start = take.deadline(marker)
		draw_end = minf(marker, take.loop_start) if take.definition.rules.loops() else marker
	var draw := smoothstep(0., draw_end, take.age)
	var drive := smoothstep(start, fire, take.age) if is_finite(start) else 0.
	var strength: float = playback.power(take.side)
	var tension := (1. - drive) * draw
	rotation.y += mirrored * p.yaw * (drive - .21 * tension)
	depth += p.travel * (drive - .72 * tension)
	var lens := smoothstep(0., 1., strength) if take.definition.rules.loops() else draw
	fov -= p.pull * lens * (1. - drive)
	if p.tremor > 0. and tension > 0.:
		rotation += _vibration(take.age * p.rate * TAU) * p.tremor * tension * strength

func _impulse(pulse: Dictionary, p: Dictionary) -> void:
	var t: float = pulse.age
	if pulse.launch:
		var u := clampf(t / p.recovery, 0., 1.)
		var recoil := smoothstep(0., .18, u) * (1. - smoothstep(.18, 1., u))
		var follow := 1. - smoothstep(0., .7, u)
		var settle := smoothstep(.32, .68, u) * (1. - smoothstep(.68, 1., u))
		rotation.y += pulse.side * p.yaw * (follow - .18 * settle)
		rotation.x += p.pitch * pulse.strength * (recoil - .12 * settle)
		depth += p.travel * (follow - .42 * recoil)
		fov += p.burst * pulse.strength * smoothstep(0., .12, u) * (1. - smoothstep(.12, .8, u))
	if t >= p.duration:
		return
	var attack := minf(p.attack * .001, p.duration * .5)
	var envelope := smoothstep(0., attack, t) if t < attack else pow(1. - (t - attack) / (p.duration - attack), p.decay)
	var amp: float = p.shake if pulse.launch else p.impact
	var wave := _vibration(t * TAU * p.frequency + (0. if pulse.launch else 2.2))
	rotation += wave * Vector3(p.vertical, p.horizontal * pulse.side, p.roll * pulse.side) * amp * envelope * pulse.strength

func _vibration(t: float) -> Vector3:
	return Vector3(.69 * sin(t) + .31 * sin(.51*t + .9),
			.71 * sin(.79*t + 1.3) + .29 * sin(1.17*t),
			.62 * sin(.58*t - .8) + .38 * sin(.93*t))
