extends Control

signal fired(kind: StringName)

## Outward wrist travel, alternating lift in native pixels and outward roll
## in degrees. The jump player keys this independently of each casting wrist.
@export var air_pose := Vector3.ZERO

const REF_HALF_WIDTH := 742.222222
@onready var rig: Node2D = $Frame/Rig
@onready var left := $Frame/Rig/LeftHand
@onready var right := $Frame/Rig/RightHand
@onready var convergence := $Convergence
@onready var plasma: ColorRect = $Frame/Rig/Orb/Plasma
@onready var ink: Array[ShaderMaterial] = [
	$Frame/Rig/LeftHand/Wrist/Paint.material, $Frame/Rig/RightHand/Wrist/Paint.material
]

var _motion := 0.0
var _stride := 0.0
var _kick := 0.0
var _clock := 0.0
var _world_clock := false
var _edge := 0.0
var _lift := 0.0
var _power := 0.0
var _charging := false
var _releasing := false
var _offset_px := Vector2.ZERO
var _angle_rad := 0.0

func set_hand_framing(height_px: float, angle_deg: float, spacing_px := 0.0) -> void:
	_offset_px = Vector2(spacing_px, -height_px)
	_angle_rad = deg_to_rad(angle_deg)
	_apply_sway()

func _ready() -> void:
	resized.connect(_fit)
	convergence.release_reached.connect(_publish_combined)
	convergence.mixer_applied.connect(_update_orb)
	left.player.mixer_applied.connect(_place_hand.bind(left, -1.0, ink[0]))
	right.player.mixer_applied.connect(_place_hand.bind(right, 1.0, ink[1]))
	_fit()

func _fit() -> void:
	var unit := minf(size.y / 835.0, size.x / 1234.0)
	if unit > 0.0:
		rig.scale = Vector2.ONE * unit
		_edge = size.x * 0.5 / unit - REF_HALF_WIDTH
		_lift = clampf((0.032 * size.y + 30.0) / unit - 98.0, 0.0, 105.0)

func set_motion(amount: float, stride := -1.0, kick := 0.0) -> void:
	_motion = clampf(amount, 0.0, 1.0)
	_kick = kick
	if stride >= 0.0:
		_stride = stride

func set_clock(seconds: float) -> void:
	_world_clock = true
	_clock = seconds
	_apply_sway()

func set_retro(enabled: bool) -> void:
	for material in ink:
		material.set_shader_parameter(&"classic", enabled)
	plasma.material.set_shader_parameter(&"classic", enabled)

# Transform the scene's point lights once for both wrists. Indices 0–2 are
# reserved for the player's own light and the two spells in the world.
func set_lights(points: PackedVector4Array, radiance: PackedVector3Array) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var view := camera.get_camera_transform().affine_inverse()
	var local := PackedVector4Array()
	local.resize(23)
	for i in range(3, mini(points.size(), 23)):
		var point := points[i]
		if point.w > 0.0:
			var p := view * Vector3(point.x, point.y, point.z)
			local[i] = Vector4(p.x, p.y, p.z, point.w)
	for material in ink:
		material.set_shader_parameter(&"points", local)
		material.set_shader_parameter(&"radiance", radiance)

func _process(delta: float) -> void:
	if not _world_clock:
		_clock += delta
	_apply_sway()

func _apply_sway() -> void:
	_place_hand(left, -1.0, ink[0])
	_place_hand(right, 1.0, ink[1])
	plasma.material.set_shader_parameter(&"clock", _clock)

# The keyed gesture is relative to the resting cuff. Continuous breathing
# follows world time. The player supplies one gait phase for both wrists.
func _place_hand(hand: Node2D, side: float, material: ShaderMaterial) -> void:
	var wrist: Node2D = hand.get_node(^"Wrist")
	var reach: float = hand.reach
	var home := 1.0 - reach
	var swing := cos(_stride)
	var walk := Vector2(-11.0 * swing, 9.0 * cos(2.0 * _stride) + side * 6.0 * swing) * _motion
	var offset := walk + side * Vector2(air_pose.x, air_pose.y) + Vector2(side * (_edge - 4.0 * sin(_clock * 2.0 + side)),
		10.0 * _kick + 7.0 * sin(_clock * 1.8 + side * 0.26))
	offset *= home
	var roll := side * (0.017 * sin(_clock * 1.69 + side * 0.74) + deg_to_rad(air_pose.z)) * home
	if _charging:
		var pulse := sin(_clock * 2.7 + side * 0.51)
		roll = side * 0.012 * pulse
		offset += Vector2(side * 2.0, 3.0) * pulse * reach
		offset.y -= _lift
	else:
		offset.y -= _lift * home
	# Keep both hand sets in 720p reference pixels. At full reach the
	# authored launch and convergence markers are independent of tuning.
	if _offset_px != Vector2.ZERO or _angle_rad != 0.0:
		var unit := minf(size.x / 1280.0, size.y / 720.0)
		offset += _offset_px * Vector2(-side, 1.0) * home * unit / rig.scale.y
		roll -= side * _angle_rad * home
	hand.rotation = roll
	hand.position = offset + wrist.position - wrist.position.rotated(roll)
	# The original sheet ends just below the lower edge at the authored height.
	material.set_shader_parameter(&"sleeve_extra", maxf(0.0, -_offset_px.y - 36.0) * 1.65 * home)
	material.set_shader_parameter(&"clock", _clock)
	material.set_shader_parameter(&"pixel_scale", wrist.get_screen_transform().x.length())
	material.set_shader_parameter(&"radius", $Frame/Rig/Orb.scale.x * 94.0 / wrist.scale.x)

func play_cast(kind: StringName) -> void:
	if kind == &"combined":
		release_charge()
		return
	if _charging or _releasing:
		cancel_charge()
	match kind:
		&"void":
			right.cast()
		&"witchfire":
			left.cast()

func begin_charge() -> void:
	if _charging:
		return
	_charging = true
	_releasing = false
	left.channel()
	right.channel()
	convergence.start_clip(&"charge")

func release_charge() -> void:
	if _releasing:
		return
	if not _charging:
		begin_charge()
		convergence.seek(convergence.current_animation_length, true)
	_charging = false
	_releasing = true
	left.push()
	right.push()
	convergence.start_clip(&"release", true)

func cancel_charge() -> void:
	_charging = false
	_releasing = false
	convergence.start_clip(&"RESET")
	left.rest()
	right.rest()

## Canvas coordinates for the world-space projectile, inclusive of aspect
## correction. The Marker2D children can be repositioned in the hand scenes.
func get_launch_position(kind: StringName) -> Vector2:
	var a: Vector2 = $Frame/Rig/LeftHand/Wrist/ReleasePoint.global_position
	var b: Vector2 = $Frame/Rig/RightHand/Wrist/ReleasePoint.global_position
	if kind == &"void":
		return b
	if kind == &"witchfire":
		return a
	return (a + b) * 0.5

func _fire_void() -> void:
	_apply_sway()
	fired.emit(&"void")

func _fire_witchfire() -> void:
	_apply_sway()
	fired.emit(&"witchfire")

# Convergence owns the combined marker and its fallback method track.
# The two arm clips supply only the motion.
func _fire_combined() -> void:
	convergence.method_reached()

# The visible track previews the default timing in the animation editor.
# A moved release marker owns the handoff to the actual projectile in play.
func _update_orb() -> void:
	if convergence.assigned_animation == &"charge":
		_power = convergence.current_animation_position / convergence.current_animation_length
		plasma.material.set_shader_parameter(&"power", _power)
		plasma.position.y = -206.8 - _lift / $Frame/Rig/Orb.scale.y
	if convergence.assigned_animation == &"release":
		$Frame/Rig/Orb.visible = _releasing
		var lift := (1.0 - smoothstep(0.024, 0.115, convergence.current_animation_position))
		plasma.position.y = -206.8 + ((1.0 - _power) * 31.0 - _lift) * lift / $Frame/Rig/Orb.scale.y

func _publish_combined() -> void:
	if _releasing:
		_releasing = false
		$Frame/Rig/Orb.visible = false
		_apply_sway()
		fired.emit(&"combined")
