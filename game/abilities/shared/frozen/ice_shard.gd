extends RefCounted
## Shared mesh for the impact, its splinters and the victim's ice. The long
## point faces +Y, the heel ends at -0.5 and the whole shard is one metre.
const FROST := Vector3(.42, .81, 1.)
const MINT := Vector3(.075, 1., .62)
const VIOLET := Vector3(.74, .29, 1.)
const GLASS := preload("res://game/abilities/shared/frozen/SHD_Frozen_Shard.gdshader")
const GIRDLE := [
	Vector3(.16, -.22, .025), Vector3(.055, -.12, .12),
	Vector3(-.084, -.27, .104), Vector3(-.16, -.15, -.01),
	Vector3(-.041, -.07, -.12), Vector3(.108, -.31, -.078)
]
static var _mesh := {}

static func mesh(right: bool) -> ArrayMesh:
	if _mesh.has(right):
		return _mesh[right]
	var material := ShaderMaterial.new()
	material.shader = GLASS
	material.set_shader_parameter(&"vein", VIOLET if right else MINT)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone.set_material(material)
	for i in GIRDLE.size():
		var a: Vector3 = GIRDLE[i]
		var b: Vector3 = GIRDLE[(i + 1) % GIRDLE.size()]
		_facet(stone, a, b, Vector3(-.044, .50, .031))
		_facet(stone, b, a, Vector3(.037, -.50, -.048))
	_mesh[right] = stone.commit()
	return _mesh[right]

static func _facet(stone: SurfaceTool, a: Vector3, b: Vector3, tip: Vector3) -> void:
	# Barycentric coordinates give chipped frost edges without a UV seam.
	stone.set_normal((tip - a).cross(b - a).normalized())
	stone.set_uv(Vector2.ZERO)
	stone.add_vertex(a)
	stone.set_uv(Vector2.RIGHT)
	stone.add_vertex(b)
	stone.set_uv(Vector2.DOWN)
	stone.add_vertex(tip)
