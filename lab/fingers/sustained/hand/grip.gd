extends Node
## Plays a separate wrist library on the selected instance. No cast method
## track is armed. The caller owns the jet and reads emitting and strength.

const PRESS := &"sustain/press"
@export var wrist_clips: AnimationLibrary
@export var right_hand := false

var active := false
var emitting := false
var strength := 0.0

@onready var _push: Node2D = $Push
@onready var _flex: AnimationPlayer = $Push/AnimationPlayer
@onready var _index: Bone2D = $Push/Skeleton2D/Palm/Index
@onready var _middle: Bone2D = $Push/Skeleton2D/Palm/Middle
@onready var _thumb: Bone2D = $Push/Skeleton2D/Palm/Thumb
@onready var _joints: Array[Bone2D] = [_index, $Push/Skeleton2D/Palm/Index/Tip,
	_middle, $Push/Skeleton2D/Palm/Middle/Tip, $Push/Skeleton2D/Palm/Ring,
	$Push/Skeleton2D/Palm/Little, _thumb]

var _motion
var _hand
var _wrist: Node2D
var _release_home: Vector2
var _direction := 1.
var _player: AnimationPlayer
var _clip: Animation
var _held := false
var _time := 0.
var _flow := 0.
var _cycle := 0.
var _strain := 0.

func bind(hands, motion) -> void:
	_motion = motion
	_hand = hands.right if right_hand else hands.left
	_direction = -1. if right_hand else 1.
	_wrist = _hand.get_node("Wrist")
	_player = _hand.player
	_player.add_animation_library(&"sustain", wrist_clips)
	_clip = _player.get_animation(PRESS)
	_push.reparent(_motion, false)
	_push.get_node("Paint").material = _motion.ink
	_flex.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_flex.play(&"pressure", 0.)

func begin() -> void:
	if _held:
		return
	_held = true
	if not active:
		active = true
		if right_hand:
			# The right press keys its own palm origin during the jet.
			_release_home = _wrist.get_node("ReleasePoint").position
		_hand.player.start_clip(PRESS)
		_player.pause()
	_sample(0.)

func end() -> void:
	_held = false
	emitting = false

func cancel() -> void:
	if not active:
		return
	active = false
	_held = false
	emitting = false
	strength = 0.
	_time = 0.
	_flow = 0.
	_cycle = 0.
	_strain = 0.
	_push.hide()
	_flex.seek(0., true, true)
	if right_hand:
		_wrist.get_node("ReleasePoint").position = _release_home
	# Leave a replacement gesture alone if the controller already switched.
	if _player.assigned_animation == PRESS:
		_hand.rest()

func _process(delta: float) -> void:
	if not active:
		return
	if _player.assigned_animation != PRESS:
		cancel()
		return
	# Traverse the same gesture backwards, including a tap cut short in Clasp.
	_time = clampf(_time + (delta if _held else -delta), 0., _clip.length)
	if not _held and _time <= 0.:
		cancel()
		return
	_sample(delta)

func _sample(delta: float) -> void:
	# The pose track uses nearest interpolation with continuous sampling so
	# a backward seek shows the same drawing at the same wrist position.
	_player.seek(_time, true, true)
	var push: bool = _motion.ink.get_shader_parameter(&"pose") == 2
	var gate := _clip.get_marker_time(&"Emit") if _clip.has_marker(&"Emit") else _clip.length
	emitting = _held and _time + 0.000001 >= gate
	_flow = move_toward(_flow, 1. if emitting else 0., delta / (.09 if emitting else .08))
	_strain += delta
	var t := _strain * 1.073 + .37 if right_hand else _strain
	var pulse_phase := 13.7 * t + .9 * sin(4.4 * t)
	var tremor_phase := 53. * t + 1.2 * sin(9. * t)
	var pulse := sin(pulse_phase)
	var noise := clampf(_motion.finger_noise, 0., 1.)
	var flicker := noise * sin(tremor_phase)
	strength = smoothstep(0., 1., _flow) * (.935 + .04 * pulse + .025 * flicker)
	_push.visible = push and _motion._mode != 0
	_motion.paint.visible = not _push.visible
	if not push:
		return
	# Seek rewrites the wrist every frame. Recoil follows the current jet
	# pressure and therefore moves ReleasePoint with the illustrated palm.
	_wrist.position += Vector2(_direction * (-4.2 + 2.8 * pulse), -1.7 * pulse + 1.6 * flicker) * strength
	_wrist.rotation += _direction * (.013 * pulse + .006 * flicker) * strength
	_motion.ink.set_shader_parameter(&"heat", _motion.ink.get_shader_parameter(&"heat") + .025 * strength)
	_cycle += delta * clampf(_motion.finger_speed, .6, 2.5)
	if not _push.visible:
		return
	_flex.seek(fposmod(_cycle, _flex.current_animation_length), true, true)
	var tension := _direction * (.58 * pulse + .42 * flicker)
	var follow := _direction * (.58 * sin(pulse_phase - .55) + .42 * noise * sin(tremor_phase - 1.25))
	_index.rotation += .027 * tension
	_joints[1].rotation += .035 * follow
	_middle.rotation -= .019 * follow
	_joints[3].rotation -= .025 * tension
	_joints[4].rotation -= .02 * follow
	_joints[5].rotation -= .033 * follow
	_thumb.rotation += .047 * tension
	var amount := strength * (.46 if _motion._mode == 1 else 1.)
	for bone in _joints:
		bone.rotation *= amount
