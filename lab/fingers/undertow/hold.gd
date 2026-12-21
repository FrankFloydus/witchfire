extends "res://lab/fingers/grasp/grasp.gd"
## Catch once. Loop only the held part of the selected wrist's timeline.
## Rehearsal plays the complete clip straight through, once per cycle.
const Palm := preload("res://lab/fingers/undertow/hand/tremor.gd")

var holding: bool:
	get:
		return active and elapsed >= _hold_time and elapsed < _release_time
var closing: bool:
	get:
		return active and elapsed >= _release_time and elapsed < _crush_time

## Follow the open palm through the lift, even during a hands-free rehearsal.
## Hold wraps back to full pressure. A tap never pulls the camera in.
var lens_progress: float:
	get:
		if not active or _released or elapsed < _catch_time or elapsed >= _release_time:
			return -1.
		return minf(1., inverse_lerp(_catch_time, _hold_time, elapsed))

var _hold_time := 0.
var _release_time := 0.
var _released := false
var _carry := Transform2D.IDENTITY
var _release_pressure := .70
var _crush_frame := -1

func select_hand(left: bool, motion) -> void:
	super.select_hand(left, motion)
	(cels as Palm).motion = motion

func begin(preview := false) -> void:
	if active:
		return
	_released = false
	_crush_frame = -1
	_carry = Transform2D.IDENTITY
	_release_pressure = .70
	_hold_time = _clip.get_marker_time(&"Hold") if _clip.has_marker(&"Hold") else INF
	_release_time = _clip.get_marker_time(&"Release") if _clip.has_marker(&"Release") else INF
	super.begin(preview)
	if not (_catch_time < _hold_time and _hold_time < _release_time and _release_time < _crush_time and _crush_time <= _clip.length):
		push_warning("Expected Catch, Hold, Release and Crush in order on the selected wrist.")
		cancel()

func let_go() -> void:
	if active and not rehearsing:
		_released = true

func cancel() -> void:
	# A live swap or pause can happen before the sound's next idle tick.
	$Strain.stop()
	super.cancel()

func _advance(step: float) -> void:
	if _released and elapsed < _release_time and elapsed + step >= _hold_time:
		# A tap still completes the reach and lift. Keep any fractional tick.
		if elapsed < _hold_time:
			step -= _hold_time - elapsed
			elapsed = _hold_time
			_sample()
		# Carry the current loop pose into the first key of the closing arc.
		var pose := _wrist.transform
		_release_pressure = _veil_pressure()
		elapsed = _release_time
		_player.seek(elapsed, true, true)
		_carry = _wrist.transform.affine_inverse() * pose
	elapsed = minf(_clip.length, elapsed + step)
	if not _released and not rehearsing and elapsed >= _release_time:
		elapsed = _hold_time + fposmod(elapsed - _release_time, _release_time - _hold_time)
	elif elapsed + .000001 >= _crush_time:
		elapsed = maxf(elapsed, _crush_time)

func _sample() -> void:
	# A long physics step can land past the first fully closed key.
	var at_crush := not _closed and elapsed >= _crush_time
	_player.seek(_crush_time if at_crush else elapsed, true, true)
	if closing:
		var weight := smoothstep(_release_time, _crush_time, elapsed)
		_wrist.transform *= _carry.interpolate_with(Transform2D.IDENTITY, weight)
	if cels.visible:
		_motion.paint.hide()

func _veil_pressure() -> float:
	if elapsed < _hold_time:
		return .70 * smoothstep(_catch_time, _hold_time, elapsed)
	if holding:
		var phase := (elapsed - _hold_time) / (_release_time - _hold_time)
		return .70 + .04 * sin(TAU * phase)
	return lerpf(_release_pressure, 1., smoothstep(_release_time, _crush_time, elapsed))

func _physics_process(delta: float) -> void:
	if not active:
		return
	if _player.assigned_animation != CLIP:
		cancel()
		return
	_advance(delta * playback_speed)
	# Several physics ticks may precede a single draw. Let the clock run,
	# but keep the impact painting until the burst can be seen with it.
	if _crush_frame == Engine.get_process_frames():
		return
	_sample()
	if not rehearsing:
		_bind_victim()
	if not _closed and elapsed >= _crush_time:
		_closed = true
		_crush_frame = Engine.get_process_frames()
		if not rehearsing:
			_impact()
		return
	if elapsed >= _clip.length:
		if rehearsing:
			_elapsed_reset()
		else:
			_rest()

func _bind_victim() -> void:
	if _closed or elapsed + .000001 < _catch_time:
		return
	if not _caught:
		_caught = true
		_seize.pitch_scale = playback_speed
		_seize.play()
		if captive.capture(_hero):
			caught.emit()
	var lift := clampf((elapsed - _catch_time) / (_hold_time - _catch_time), 0., 1.)
	if captive.lift(lift):
		veil.drive(captive.target.get_node("Chest").global_position, _veil_pressure())
	else:
		veil.clear()

func _impact() -> void:
	# Use the ordinary hit, death, shatter and reward path even at full health.
	var original: int = captive.damage
	if is_instance_valid(captive.target):
		captive.damage = captive.target.hp
	super._impact()
	captive.damage = original
