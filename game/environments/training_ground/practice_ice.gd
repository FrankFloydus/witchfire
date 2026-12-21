extends MultiMeshInstance3D
## One reusable layer per struck effigy. The original weave and target rings
## stay on the opaque mesh and share the same lighting as the other dummies.
const Shard := preload("res://game/abilities/shared/frozen/ice_shard.gd")
# Local anchor and direction times length, in metres. Keep the bullseye clear.
const BLADES := [
	[Vector3(-.31, 1.53, .05), Vector3(-.24, .45, .05)],
	[Vector3(-.39, 1.51, .04), Vector3(-.27, .23, .09)],
	[Vector3(-.25, 1.54, -.03), Vector3(-.04, .27, -.12)],
	[Vector3(.32, 1.54, .04), Vector3(.16, .37, .1)],
	[Vector3(.42, 1.48, -.04), Vector3(.26, .19, -.11)],
	[Vector3(.46, 1.43, .04), Vector3(.12, -.29, .06)],
	[Vector3(.42, 1.41, -.02), Vector3(.03, -.2, -.09)],
	[Vector3(-.16, .88, .07), Vector3(-.21, -.33, .08)],
	[Vector3(-.13, .85, .12), Vector3(-.06, -.22, .09)],
	[Vector3(.18, .88, .03), Vector3(.13, -.23, -.09)],
	[Vector3(.18, .1, .2), Vector3(.18, .41, .05)],
	[Vector3(.22, .1, .2), Vector3(.23, .18, .1)],
	[Vector3(-.2, .1, -.19), Vector3(-.12, .29, -.09)],
	[Vector3(-.17, .1, -.14), Vector3(-.17, .16, .05)],
]
@export var glaze: ShaderMaterial
var _body: MeshInstance3D
var _origin: Vector3
var _age := 0.
var _growth := 0.
var _duration := 0.
var _initial_cover := 0.
var _cover := 0.

func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.instance_count = BLADES.size()
	set_physics_process(false)

func bind_ice(body: MeshInstance3D, point: Vector3, right: bool, duration: float) -> void:
	_body = body
	# Renew the clock without cutting short a spreading edge. After shedding,
	# grow fresh shards at the new point over any ice still on the straw.
	if not is_physics_processing() or _age >= _duration * .825:
		var bounds := body.get_aabb()
		_origin = body.to_local(point).clamp(bounds.position, bounds.end)
		_growth = 0.
		_initial_cover = _cover
		glaze.set_shader_parameter(&"origin", _origin)
	_body.material_overlay = glaze
	glaze.set_shader_parameter(&"vein", Shard.VIOLET if right else Shard.MINT)
	multimesh.mesh = Shard.mesh(right)
	_duration = duration
	_age = 0.
	set_physics_process(true)
	show()
	_update_ice()

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _duration - .00001:
		_cover = 0.
		_body.material_overlay = null
		hide()
		set_physics_process(false)
		return
	_growth += delta / _duration
	_update_ice()

func _update_ice() -> void:
	var phase := _age / _duration
	# Match Rimebind's fracture at 1.98 s and release at 2.4 s at normal speed.
	var drop := smoothstep(.825, 1., phase)
	_cover = lerpf(_initial_cover, 1., smoothstep(0., .17, _growth)) * (1. - drop)
	glaze.set_shader_parameter(&"cover", _cover)
	glaze.set_shader_parameter(&"fracture", smoothstep(.71, .825, phase))
	for i in BLADES.size():
		var anchor: Vector3 = BLADES[i][0]
		var blade: Vector3 = BLADES[i][1]
		var delay := .021 + .042 * anchor.distance_to(_origin) + .008 * (i % 3)
		var grow := smoothstep(delay, delay + .075, _growth)
		var fall := maxf(0., phase - .825 - .006 * (i % 4)) * 2.4
		var size := blade.length() * grow * (1. - smoothstep(.1, .36, fall))
		var direction := blade.normalized()
		var center := anchor + direction * size * .29
		center += Vector3(signf(anchor.x) * (.55 + .16 * (i % 4)), .52, signf(anchor.z) * .74) * fall
		center.y = maxf(size * .25, center.y - 7. * fall * fall)
		var turn := Basis(Quaternion(Vector3.UP, direction)).rotated(Vector3.FORWARD, fall * (8. + i) * signf(anchor.x))
		multimesh.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(1.16, 1., 1.) * maxf(.001, size)), center))
