extends RefCounted
## Flight needs a long point and a broken, snowy heel even when seen from
## behind. Impact and thaw keep the smaller pointed shards from shard.gd.
## Each cross section gives height, radius and the wandering center X/Z.
const CUTS := [
	Vector4(-.47, .075, -.013, .013),
	Vector4(-.38, .138, -.013, .007),
	Vector4(-.26, .114, -.021, .002),
	Vector4(-.19, .12, -.014, .001),
	Vector4(-.12, .09, -.009, .004),
	Vector4(.085, .072, .013, -.004),
	Vector4(.14, .065, .018, -.002),
	Vector4(.17, .072, .012, .002),
	Vector4(.42, .036, .008, -.005),
	Vector4(.53, .028, .004, .002),
	Vector4(.78, .002, .0, .0)
]
const SIDES := 11
static var _mesh: ArrayMesh

static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grow(tool, Vector3.ZERO, Vector3.UP, 1., 0)
	# Finer drips fused to the two shoulders of the icicle.
	_grow(tool, Vector3(.104, -.23, .017), Vector3(.115, 1., .07), .39, 1)
	_grow(tool, Vector3(-.111, -.28, .03), Vector3(-.24, 1., -.04), .29, 2)
	_grow(tool, Vector3(.023, -.29, -.081), Vector3(-.18, 1., -.20), .27, 3)
	_mesh = tool.commit()
	return _mesh

static func _grow(tool: SurfaceTool, center: Vector3, direction: Vector3, size: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 713 + seed_value
	var turn := Basis(Quaternion(Vector3.UP, direction.normalized()))
	var previous: Array[Vector3] = []
	for section: Vector4 in CUTS:
		var ring: Array[Vector3] = []
		for i in SIDES:
			# Vary the edge cuts. Keep the point fine and leave irregular
			# lengths of ice along the shattered back edge.
			var angle := TAU * i / SIDES + section.x * .34
			var radius := section.y * rng.randf_range(.8, 1.12)
			var y := section.x + rng.randf_range(-.014, .014)
			if previous.is_empty():
				y -= rng.randf_range(.0, .13)
			var point := Vector3(section.z + radius * cos(angle), y, section.w + radius * sin(angle))
			ring.append(center + turn * point * size)
		for i in SIDES:
			var j := (i + 1) % SIDES
			if previous.is_empty():
				_face(tool, ring[j], ring[i], center - turn.y * .424 * size)
			else:
				_face(tool, previous[i], previous[j], ring[i])
				_face(tool, ring[i], previous[j], ring[j])
		previous = ring
	for i in SIDES:
		_face(tool, previous[i], previous[(i + 1) % SIDES], center + turn.y * .81 * size)

static func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	tool.set_normal((c - a).cross(b - a).normalized())
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
