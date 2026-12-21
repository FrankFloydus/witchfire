extends Node3D
## Split the exact last painting into spinning ice plates. The mesh is shared,
## the crop, light, clock and ground plane are local to each death.
const Ice := preload("res://game/abilities/shared/frozen/ice_shard.gd")
static var _plates: ArrayMesh
var _age := 0.
var _landed := false
@onready var _ink: ShaderMaterial = $Plates.material_override

func break_apart(victim: Node3D) -> void:
	var sprite: Sprite3D = victim.get_node("Sprite3D")
	var paint: ShaderMaterial = sprite.material_override
	var atlas: Texture2D = paint.get_shader_parameter(&"atlas")
	var cell := Vector2(sprite.frame_coords)
	var crop := Vector4(cell.x, cell.y, 1., 1.) / Vector4(4., 2., 4., 2.)
	if paint.get_shader_parameter(&"cantor"):
		crop = Vector4(roundf(cell.x * 443.5) + 2., cell.y * 444., 439., 440. + cell.y * 3.) / Vector4(1774., 887., 1774., 887.)
	var frost: Vector4 = sprite.get_instance_shader_parameter(&"frost")
	var hue := Ice.VIOLET if frost.z > .5 else Ice.MINT
	var eye := get_viewport().get_camera_3d()
	if eye:
		var delta := eye.global_position - global_position
		rotation.y = atan2(delta.x, delta.z)
	if not _plates:
		_plates = _cut()
	$Plates.mesh = _plates
	$Plates.global_position = sprite.global_position
	var extent := sprite.texture.get_size() * sprite.pixel_size / Vector2(sprite.hframes, sprite.vframes)
	_ink.set_shader_parameter(&"extent", extent * Vector2(sprite.scale.x, sprite.scale.y))
	_ink.set_shader_parameter(&"atlas", atlas)
	_ink.set_shader_parameter(&"crop", crop)
	_ink.set_shader_parameter(&"vein", hue)
	_ink.set_shader_parameter(&"seed", randf() * 37.)
	$Flash.light_color = Color(hue.x, hue.y, hue.z).lerp(Color(.45, .8, 1.), .79)
	reset_physics_interpolation()
	$Powder.restart()
	$Slivers.restart()
	$Crack.play()

func _physics_process(delta: float) -> void:
	if not _landed:
		# A victim can die in the air or over a raised tile.
		var probe := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 8., 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(probe)
		if not hit.is_empty():
			_ink.set_shader_parameter(&"ground", hit.position.y - $Plates.global_position.y)
		_landed = true
	_age += delta
	_ink.set_shader_parameter(&"age", _age)
	$Flash.light_energy = 3.35 * exp(-_age * 6.2) + .36 * (1. - smoothstep(.34, 1.5, _age))

static func _cut() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	var points := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	for i in 344:
		points.append(Vector2(rng.randf(), rng.randf()))
	var cuts := Geometry2D.triangulate_delaunay(points)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Individual triangles carry their rotation centre in UV2. The barycentric
	# coordinates in COLOR give every newly exposed edge a frosted bevel.
	for i in range(0, cuts.size(), 3):
		var center := (points[cuts[i]] + points[cuts[i + 1]] + points[cuts[i + 2]]) / 3.
		for j in 3:
			var uv := points[cuts[i + j]]
			mesh.set_uv(uv)
			mesh.set_uv2(center)
			mesh.set_color([Color.RED, Color.GREEN, Color.BLUE][j])
			mesh.add_vertex(Vector3(uv.x - .5, .5 - uv.y, 0.))
	return mesh.commit()
