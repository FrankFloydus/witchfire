extends "res://lab/fingers/idle/skin.gd"
## Rest stays on the idle skin. Gait adds poses keyed against the two foot
## contacts, then follows the player's actual lift, flight and impact clips.

@onready var gait: AnimationPlayer = $Gait
@onready var _joints: Array[Bone2D] = [
	$Flex/Skeleton2D/Palm/Middle, $Flex/Skeleton2D/Palm/Middle/Tip,
	$Flex/Skeleton2D/Palm/Index, $Flex/Skeleton2D/Palm/Index/Tip,
	$Flex/Skeleton2D/Palm/Thumb
]
var _angles := PackedFloat32Array()
var _entry := PackedFloat32Array()
var _flight := &""
var _last_time := -1.0
var _fade_duration := 0.0
var _remaining := 0.0


func _ready() -> void:
	super()
	_angles.resize(_joints.size())
	_entry.resize(_joints.size())


func sample(hero, mode: int, elapsed: float, delta: float) -> void:
	var motion: AnimationPlayer = hero.motion
	var clip := StringName(motion.current_animation)
	if clip != &"takeoff" and clip != &"airborne" and clip != &"land":
		# A long fall can outlast the jump. Keep the final brace until contact.
		clip = &"airborne" if hero._in_flight else &""
	var progress := 1.0
	if clip and motion.is_playing():
		progress = clampf(motion.current_animation_position / motion.current_animation_length, 0.0, 1.0)
	var previous := _transition(clip, elapsed, delta)
	show_at(mode, elapsed)
	if not clip and hero._pace < 0.0001:
		if gait.is_playing():
			gait.stop(true)
		return

	# The controller derives both values from ground travel. One turn spans
	# two contacts. Keep a little asynchronous idle movement between steps.
	var walk_speed := clampf(hero.walk_speed / hero.sprint_speed, 0.001, 0.999)
	var moving := smoothstep(0.0, walk_speed, hero._pace)
	var running := smoothstep(walk_speed, 1.0, hero._pace)
	var phase := fposmod(hero._stride, TAU) / TAU
	var flight := 1.0 if clip else 0.0
	if clip == &"land":
		flight = 1.0 - smoothstep(0.48, 1.0, progress)
	var steps := moving * lerpf(0.82, 0.94, running)
	var idle := (1.0 - steps) * (1.0 - flight)
	var intensity := (0.46 if mode == 1 else 1.0) * smoothstep(0.0, 0.09, elapsed)
	for i in _joints.size():
		_angles[i] = _joints[i].rotation * idle
	var ground := steps * (1.0 - flight) * intensity
	_add_pose(&"walk", phase, ground * (1.0 - running))
	_add_pose(&"run", phase, ground * running)
	_add_pose(clip, progress, flight * intensity)
	for i in _joints.size():
		_joints[i].rotation = lerpf(_angles[i], _entry[i], previous)


func _add_pose(clip: StringName, phase: float, weight: float) -> void:
	if weight < 0.00001:
		return
	if gait.current_animation != clip:
		gait.play(clip, 0.0)
	gait.seek(phase * gait.current_animation_length, true, true)
	for i in _joints.size():
		_angles[i] += _joints[i].rotation * weight


# Blend out of the last visible pose on lift, a drop from a ledge or an
# early landing. Resuming after a cast always starts with the neutral bind.
func _transition(clip: StringName, elapsed: float, delta: float) -> float:
	# Don't blend in a stale pose after switching back from Original.
	var skipped := elapsed > _last_time + delta + 0.001
	if skipped or elapsed <= 0.0 or elapsed < _last_time or not clip:
		_remaining = 0.0
	elif clip != _flight:
		_fade_duration = 0.068 if clip == &"land" else 0.045
		if clip == &"airborne":
			_fade_duration = 0.0 if _flight == &"takeoff" else 0.08
		_remaining = _fade_duration
		for i in _joints.size():
			_entry[i] = _joints[i].rotation
	_flight = clip
	_last_time = elapsed
	_remaining = maxf(0.0, _remaining - delta)
	return smoothstep(0.0, _fade_duration, _remaining) if _remaining > 0.0 else 0.0
