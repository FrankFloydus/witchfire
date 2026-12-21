extends SceneTree
## Offline bind for the right Push. The atlas crop starts at (512, 1000)
## and its wrist is (343, 332) measured from the crop's upper left.
const INK := preload("res://lab/fingers/grasp/right_sustain/ink.tres")
const JOINTS := ["Palm", "Palm/Index", "Palm/Index/Tip", "Palm/Middle", "Palm/Middle/Tip",
	"Palm/Ring", "Palm/Little", "Palm/Thumb"]
const X := [-57, -22, 0, 18, 38, 48, 65, 83, 96, 106, 115, 124, 132, 143, 152, 162,
	173, 185, 196, 205, 215, 225, 236, 248, 260, 273, 284, 294, 305, 319, 331,
	340, 350, 360, 374, 390, 411, 450, 512, 743]
const Y := [-218, -110, -68, -26, 0, 17, 30, 42, 52, 62, 74, 84, 94, 104, 115,
	125, 136, 146, 156, 167, 182, 198, 218, 234, 246, 258, 270, 282, 300, 322, 354, 530, 622]

func _initialize() -> void:
	var mesh := Polygon2D.new()
	mesh.name = "Paint"
	mesh.texture = INK.get_shader_parameter(&"illustration")
	mesh.material = INK
	mesh.skeleton = NodePath("../Skeleton2D")
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var faces: Array[PackedInt32Array] = []
	var weights: Array[PackedFloat32Array] = []
	weights.resize(JOINTS.size())
	for x in X:
		for y in Y:
			var p := Vector2(x, y)
			var j := vertices.size()
			vertices.append(p)
			uvs.append((p + Vector2(57, 218)) / Vector2(800, 840) * mesh.texture.get_size())
			var w := _influences(p)
			for b in JOINTS.size():
				weights[b].append(w[b])
			if x != X[0] and y != Y[0]:
				var prev := j - Y.size()
				faces.append(PackedInt32Array([prev - 1, j - 1, j]))
				faces.append(PackedInt32Array([prev - 1, j, prev]))
	mesh.polygon = vertices
	mesh.uv = uvs
	mesh.polygons = faces
	for b in JOINTS.size():
		mesh.add_bone(NodePath(JOINTS[b]), weights[b])
	var packed := PackedScene.new()
	var result := packed.pack(mesh)
	if result == OK:
		result = ResourceSaver.save(packed, "res://lab/fingers/grasp/right_sustain/paint.tscn")
	print("Right Push: ", vertices.size(), " vertices, ", faces.size(), " faces, ", error_string(result))
	mesh.free()
	quit(result)

func _influences(p: Vector2) -> PackedFloat32Array:
	var x := p.x
	var y := p.y
	# Split at the gaps in the right painting and let the flame margins
	# return to their resting shape above the tips.
	var edge := smoothstep(-64., 9., y)
	var a := smoothstep(-19., 19., x - clampf(190. + (y - 116.) * .63, 135., 214.))
	var b := smoothstep(-13., 13., x - clampf(254. + (y - 96.) * .28, 236., 266.))
	var c := smoothstep(305., 333., x)
	var axis := Vector2(-29, -30).normalized()
	var index := smoothstep(-10., 12., (p - Vector2(158, 124)).dot(axis))
	var end_y := 145. + 33. * (1. - smoothstep(94., 148., x))
	index *= (1. - a) * smoothstep(-40., 48., y) * (1. - smoothstep(125., end_y, y)) * smoothstep(19., 87., x)
	var index_tip := smoothstep(-10., 11., (p - Vector2(129, 94)).dot(axis))
	axis = Vector2(-24, -37).normalized()
	var middle := smoothstep(-10., 12., (p - Vector2(225, 94)).dot(axis))
	middle *= a * (1. - b) * edge * (1. - smoothstep(88., 107., y))
	var middle_tip := smoothstep(-10., 11., (p - Vector2(201, 57)).dot(axis))
	var ring := b * (1. - c) * edge * (1. - smoothstep(92., 114., y))
	var little := c * (1. - smoothstep(142., 163., y))
	little *= (1. - smoothstep(378., 440., x)) * smoothstep(42., 100., y)
	var thumb := (1. - smoothstep(103., 128., x)) * smoothstep(-20., 46., x)
	thumb *= smoothstep(180., 231., y) * (1. - smoothstep(282., 345., y))
	return PackedFloat32Array([1. - index - middle - ring - little - thumb, index * (1. - index_tip),
		index * index_tip, middle * (1. - middle_tip), middle * middle_tip, ring, little, thumb])
