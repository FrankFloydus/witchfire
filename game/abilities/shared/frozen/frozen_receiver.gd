extends MultiMeshInstance3D
## The clock belongs to the victim. A grip can suspend pursuit and move the
## whole actor without suspending this clock or shifting the contact shadow.
signal thawed

const Shard := preload("res://game/abilities/shared/frozen/ice_shard.gd")
const BREAK := 1.98
const DURATION := 2.4
const WARDEN_HEIGHT := 1.031714
# Blade roots in metres on the two hurt paintings, angle from up, length.
# Leave the helmet and mitre clear. Shorter cuts flank each long point.
const WARDEN := [
	Vector4(-.44, 1.63, -.44, .57), Vector4(-.46, 1.57, -1.02, .38),
	Vector4(-.33, 1.66, -.18, .27), Vector4(.34, 1.58, .48, .43),
	Vector4(.51, 1.44, .95, .29), Vector4(.43, 1.44, .69, .21),
	Vector4(-.71, .94, -2.63, .28), Vector4(-.67, .92, -2.98, .16),
	Vector4(.58, .66, 1.03, .32), Vector4(.52, .69, .65, .21),
	Vector4(-.61, .095, -.41, .47), Vector4(-.63, .09, -1.01, .28),
	Vector4(.46, .18, .44, .31), Vector4(.49, .19, .94, .19)
]
const CANTOR := [
	Vector4(-.20, 1.76, -.59, .50), Vector4(-.29, 1.70, -1.17, .30),
	Vector4(.31, 1.73, .41, .53), Vector4(.34, 1.67, .94, .27),
	Vector4(-.64, 1.39, -2.72, .40), Vector4(-.58, 1.38, -2.97, .24),
	Vector4(.60, 1.42, 2.88, .33), Vector4(.68, 1.43, 2.48, .49),
	Vector4(.64, 1.46, 2.76, .23), Vector4(-.38, .68, -2.60, .46),
	Vector4(-.30, .65, -2.97, .26), Vector4(.34, .70, 2.66, .30)
]
var active := false
var _sprite: Sprite3D
var _ranged := false
var _roots: Array
var _age := 0.
var _duration := DURATION
var _speed := 1.
var _height := 0.
var _rest_y := 0.
var _color := 0.
var _growth := 0.
var _cover := 0.
var _base_cover := 0.

func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	set_physics_process(false)

func bind_ice(sprite: Sprite3D, ranged: bool, point: Vector3, right: bool, rest_y: float,
		duration := DURATION) -> void:
	_sprite = sprite
	_ranged = ranged
	_roots = CANTOR if ranged else WARDEN
	_rest_y = rest_y
	_color = float(right)
	_face_camera()
	# Preserve the spreading edge on a second hit. Once the shards have
	# fallen a new blow grows a new set over any remaining frost.
	if not active or _thaw_time() >= BREAK:
		_height = sprite.position.y
		_growth = 0.
		_base_cover = _cover if active else 0.
		var hit := to_local(point)
		var origin := Vector2(.5 + hit.x / 2.30, .5 - (hit.y - _height) / 2.30)
		_sprite.set_instance_shader_parameter(&"frost_origin", origin.clamp(Vector2.ZERO, Vector2.ONE))
	multimesh.mesh = Shard.mesh(right)
	if multimesh.instance_count == 0:
		multimesh.instance_count = _roots.size()
	$Thaw.stop()
	$Spill.light_color = Color(.22, .58, 1.) if right else Color(.12, .8, 1.)
	_age = 0.
	_duration = duration
	_speed = maxf(1., DURATION / duration)
	active = true
	show()
	set_physics_process(true)
	_update_pose(_thaw_time())

func _face_camera() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye:
		var to_eye := eye.global_position - global_position
		if Vector2(to_eye.x, to_eye.z).length_squared() > .00001:
			global_rotation = Vector3(0., atan2(to_eye.x, to_eye.z), 0.)

# Short freezes compress the animation. Longer freezes extend only the hold.
func _thaw_time() -> float:
	return _age * _speed - maxf(0., _duration - DURATION)

func _physics_process(delta: float) -> void:
	var before := _thaw_time()
	_age += delta
	_growth += delta * _speed
	var time := _thaw_time()
	if before < BREAK and time >= BREAK:
		$Thaw.play()
	if _age >= _duration - .00001:
		active = false
		hide()
		set_physics_process(false)
		$Spill.light_energy = 0.
		_sprite.set_instance_shader_parameter(&"frost", Vector4.ZERO)
		_sprite.scale = Vector3.ONE
		thawed.emit()
		return
	if time < BREAK:
		_face_camera()
	_update_pose(time)

func _update_pose(time: float) -> void:
	var drop := maxf(0., time - BREAK)
	_cover = lerpf(_base_cover, 1., smoothstep(.0, .39, _growth)) * (1. - smoothstep(.0, .23, drop))
	var fracture := smoothstep(1.70, BREAK, time)
	var spill := smoothstep(.0, .33, _growth) * (1. - smoothstep(.0, .31, drop))
	$Spill.light_energy = spill * (.87 + .48 * fracture)
	$Spill.omni_range = 1. + 1.45 * spill
	var shake := sin(time * 90.) * fracture * .022 * (1. - smoothstep(.0, .13, drop))
	var recoil := sin(PI * clampf(_growth / .21, 0., 1.))
	var release := sin(PI * clampf(drop / .37, 0., 1.))
	var grounded := get_parent().is_physics_processing()
	if _ranged:
		# The Cantor loses buoyancy, then dips and catches the air again.
		_sprite.frame = 0 if drop > .26 and grounded else 6
		_sprite.scale = Vector3.ONE
		var floating := lerpf(_height, 1.24, smoothstep(.0, .33, _growth)) + .07 * recoil
		_sprite.position.y = lerpf(floating - .06 * release, _rest_y, smoothstep(.22, .42, drop))
	else:
		# Brace behind the shield before standing up. The boots stay planted.
		_sprite.frame = 5 if drop > .19 and grounded else 7
		_sprite.scale.y = 1. - .047 * recoil - .066 * release
		_sprite.position.y = WARDEN_HEIGHT * _sprite.scale.y
	_sprite.set_instance_shader_parameter(&"frost", Vector4(_cover, fracture, _color, shake))
	for i in _roots.size():
		_blade(i, _roots[i], drop, shake)

func _blade(i: int, blade: Vector4, drop: float, shake: float) -> void:
	var delay := .055 + .031 * (i % 7)
	var growth := smoothstep(delay, delay + .19, _growth)
	var t := maxf(0., drop - .015 * (i % 4))
	var size := blade.w * growth * (1. - smoothstep(.12, .36, t))
	var root := Vector3(blade.x + shake * blade.y * .45, blade.y, .057)
	# Stagger the shedding. Chips leave the painted plane and fall under gravity.
	var axis := Vector3(sin(blade.z), cos(blade.z), .08).normalized()
	var center := root + axis * size * .29
	center += Vector3(signf(blade.x) * (.79 + .24 * (i % 5)), .62 + .35 * (i % 3), .86) * t
	center.y = maxf(size * .35, center.y - 6.85 * t * t)
	var turn := Basis(Quaternion(Vector3.UP, axis)).rotated(Vector3.FORWARD, t * (8. + i) * signf(blade.x))
	multimesh.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(1.12, 1., 1.) * maxf(.001, size)), center))
