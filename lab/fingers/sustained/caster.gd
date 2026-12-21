extends "res://player/witch.gd"
## RMB sustains a left-hand flame. LMB still uses the normal Void timeline.
## The inherited controller keeps movement, recoil, launch projection and input.
var grip
var stream
var _sorcery_on_left := false

func bind(left_grip, flame) -> void:
	grip = left_grip
	stream = flame
	stream.bind(self, grip)

func trigger(bit: int, down: bool) -> void:
	if down:
		if _buttons & bit:
			return
		_buttons |= bit
		_wake()
		if bit == 2:
			_charge()
		else:
			_repeat()
	elif _buttons & bit:
		_buttons &= ~bit
		if bit == 2:
			_charging = false
			charge = 0.
			grip.end()
			stream.stop()

func _charge() -> void:
	_charging = true
	charge = 0.
	grip.begin()

func _repeat() -> void:
	if (_buttons & 1) and _delays[0] <= 0.:
		_delays[0] = cast_period
		hands.play_cast(&"void")

func _launch(kind: StringName) -> void:
	# The hand is drawn in screen space. Project its marker through the lens
	# that is actually visible, even as the green spell narrows the FoV.
	if kind != &"void":
		super._launch(kind)
		return
	var lens := get_viewport().get_camera_3d()
	var origin := lens.project_position(hands.get_launch_position(kind), .78)
	launch.emit(kind, origin, -eye.global_basis.z, .33)
	_kick = .145 * kick_scale
	_shock = _kick * .38
	$Audio/Void.play()

func preview_only() -> void:
	# Continue the current grip, but never let a pending shot or damage tick
	# escape while the user is dragging the tuning sliders.
	_buttons = 0
	_free_look = false
	hands.right.rest()

func cancel() -> void:
	if grip:
		grip.cancel()
		stream.clear()
	super.cancel()

func _process(delta: float) -> void:
	super._process(delta)
	# A second green/purple orb is never part of this gesture. Drive the
	# existing coloured lights from the two independent animations.
	if grip:
		var heat: float = hands.ink[0 if _sorcery_on_left else 1].get_shader_parameter(&"heat")
		_sorcery.light_energy = void_light * heat * .64
		_flame.light_energy = witchfire_light * grip.strength * (1. + .11 * sin(24. * _clock))
