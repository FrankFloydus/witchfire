extends Node2D
## Two skins share a wrist and its one live material. Clasp and Push always
## use the original rectangle. This node follows the wrist after binding.
const MOTION_STRENGTH := [0., .46, 1.]

@onready var gait := $Gait
@onready var channel := $Channel
@onready var flex: AnimationPlayer = $Channel/AnimationPlayer
@onready var index: Bone2D = $Channel/Skeleton2D/Palm/Index
@onready var thumb: Bone2D = $Channel/Skeleton2D/Palm/Thumb
@onready var _index_tip: Bone2D = $Channel/Skeleton2D/Palm/Index/Tip
@onready var _middle: Bone2D = $Channel/Skeleton2D/Palm/Middle
@onready var _middle_tip: Bone2D = $Channel/Skeleton2D/Palm/Middle/Tip
@onready var _ring: Bone2D = $Channel/Skeleton2D/Palm/Ring

var player: AnimationPlayer
var paint: ColorRect
var ink: ShaderMaterial
var pressure := 0.
var finger_speed := 1.65
var finger_noise := 0.60
var channel_tremor: float:
	get:
		return minf(finger_noise, 1.) * MOTION_STRENGTH[_mode]

var _mode := 2
var _rest_time := -1.
var _hold_time := 0.
var _strain_time := 0.
var _gather := 0.
var _direction := 1.
var _open_time: float
var _joints: Array[Bone2D] = []

func bind(hand: Node2D) -> void:
	player = hand.player
	paint = hand.get_node("Wrist/Paint")
	ink = paint.material
	reparent(paint.get_parent(), false)
	gait.bind_ink(ink)
	$Channel/Paint.material = ink
	flex.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var mesh: Polygon2D = $Channel/Paint
	for i in mesh.get_bone_count():
		var bone: Bone2D = $Channel/Skeleton2D.get_node(mesh.get_bone_path(i))
		if bone.name != &"Palm":
			_joints.append(bone)
	_direction = -1. if ink.get_shader_parameter(&"right_hand") else 1.
	_open_time = player.get_animation(&"release").get_marker_time(&"Open")
	player.mixer_applied.connect(_pose)
	_pose()

func set_intensity(level: int) -> void:
	_mode = level
	_pose()

func _pose() -> void:
	var pose: int = ink.get_shader_parameter(&"pose")
	var clip := player.assigned_animation
	var idle := pose == 0 and clip == &"idle"
	# Keep the bend on the very first Rest key of cast until Clasp replaces it.
	var winding_up: bool = pose == 0 and clip == &"cast" and gait.visible
	gait.visible = _mode != 0 and (idle or winding_up)
	channel.visible = _mode != 0 and pose == 3
	paint.visible = not (gait.visible or channel.visible)
	if not idle:
		_rest_time = -1.
	elif _rest_time < 0. and gait.visible:
		# Cancel may pause the scene before another process tick.
		gait.show_at(_mode, 0.)
	if pose != 3:
		_gather = 0.
		_hold_time = 0.
		_strain_time = 0.
	if not channel.visible:
		pressure = 0.

func sample(hero, delta: float) -> void:
	var clip := player.assigned_animation
	if clip == &"idle":
		_rest_time = 0. if _rest_time < 0. else _rest_time + delta
		if gait.visible:
			gait.sample(hero, _mode, _rest_time, delta)
		return
	if clip == &"charge":
		_gather = clampf(player.current_animation_position / player.current_animation_length, 0., 1.)
		# Integrate the rate so a live adjustment preserves the current grip.
		# Tremor runs in real seconds. Both clocks freeze at release.
		_hold_time = _hold_time + delta * clampf(finger_speed, .6, 2.5) if _gather >= 1. else 0.
		_strain_time += delta
	if not channel.visible:
		return
	var strength: float = MOTION_STRENGTH[_mode]
	if clip == &"release":
		# Uncurl the last sampled shape into the existing forward thrust.
		strength *= 1. - smoothstep(0., _open_time, player.current_animation_position)
	_bend(strength)

func _bend(strength: float) -> void:
	var holding := _gather >= 1.
	var clip := &"hold" if holding else &"gather"
	if flex.assigned_animation != clip:
		flex.play(clip, 0.)
	var duration := flex.current_animation_length
	flex.seek(fposmod(_hold_time, duration) if holding else _gather * duration, true, true)
	if finger_noise > 0.:
		_strain()
	if strength < 1.:
		for bone in _joints:
			bone.rotation *= strength
	pressure = clampf(_direction * (index.rotation - thumb.rotation) / .29, -1., 1.)

func _strain() -> void:
	# Layer a tightening grip and short bursts of tension on the keyed pose.
	var amount := _direction * minf(finger_noise, 1.) * smoothstep(.06, 1., _gather)
	var wave := channel_strain(_strain_time, _direction > 0.)
	index.rotation += .032 * amount * wave.x
	_index_tip.rotation += .046 * amount * wave.y
	_middle.rotation += .028 * amount * wave.y
	_middle_tip.rotation += .045 * amount * wave.z
	_ring.rotation += .046 * amount * wave.z
	thumb.rotation -= .06 * amount * wave.w

# Pull, curl, follow and opposing thumb pressure in real seconds.
# Each wrist applies its own amplitude and local direction.
static func channel_strain(seconds: float, left: bool) -> Vector4:
	var t := seconds if left else seconds * 1.073 + .37
	var grip := TAU * 3.25 * t + .87 * sin(TAU * 1.12 * t)
	var tremor := TAU * 8.31 * t + .96 * sin(TAU * 1.51 * t)
	var burst := .68 + .32 * sin(TAU * 1.69 * t + sin(TAU * .79 * t))
	# The pull travels from the index toward the ring finger. The last
	# joint follows its parent slightly later and the thumb pushes back.
	var pull := .56 * sin(grip) + .44 * burst * sin(tremor)
	var curl := .56 * sin(grip - .36) + .44 * burst * sin(tremor - .92)
	var follow := .56 * sin(grip - .81) + .44 * burst * sin(tremor - 2.05)
	return Vector4(pull, curl, follow, .72 * pull + .28 * sin(grip + .54))
