extends SceneTree
## Offline authoring utility for the painted Push pose. Positions use the
## left half of hands.png, starting 1000 pixels below its top edge.
const INK := preload("res://lab/fingers/sustained/hand/ink.tres")
const JOINTS := ["Palm", "Palm/Index", "Palm/Index/Tip", "Palm/Middle", "Palm/Middle/Tip",
	"Palm/Ring", "Palm/Little", "Palm/Thumb"]
const X := [-225, 0, 70, 107, 130, 143, 156, 169, 180, 193, 205, 217, 230, 240,
	249, 259, 271, 281, 292, 303, 314, 325, 337, 347, 357, 367, 378, 388, 397,
	406, 418, 431, 447, 471, 496, 523, 575]
const Y := [-234, -110, -68, -26, 0, 15, 30, 42, 52, 62, 74, 84, 94, 104, 115,
	125, 136, 146, 156, 167, 182, 198, 218, 234, 246, 258, 270, 282, 300, 322, 354, 530, 606]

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
			uvs.append((p + Vector2(225, 234)) / Vector2(800, 840) * mesh.texture.get_size())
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
		result = ResourceSaver.save(packed, "res://lab/fingers/sustained/hand/paint.tscn")
	print("Push: ", vertices.size(), " vertices, ", faces.size(), " faces, ", error_string(result))
	mesh.free()
	quit(result)

func _influences(p: Vector2) -> PackedFloat32Array:
	var x := p.x
	var y := p.y
	# Split along the open wedges between the fingers. Ease the halo back
	# to the palm at the outside of each flame and keep all ring seats rigid.
	var edge := smoothstep(-63., 8., y)
	var a := smoothstep(179., 206., x)
	var b := smoothstep(-13., 13., x - clampf(250. + (95. - y) * .17, 244., 268.))
	var c := smoothstep(-21., 21., x - clampf(320. + (124. - y) * .5, 314., 369.))
	var axis := Vector2(25, -34).normalized()
	var index := smoothstep(-10., 12., (p - Vector2(357, 125)).dot(axis))
	var index_end := 146. + 30. * smoothstep(368., 418., x)
	index *= c * smoothstep(-40., 48., y) * (1. - smoothstep(126., index_end, y)) * (1. - smoothstep(431., 496., x))
	var index_tip := smoothstep(-10., 11., (p - Vector2(382, 91)).dot(axis))
	axis = Vector2(21, -39).normalized()
	var middle := smoothstep(-10., 12., (p - Vector2(282, 94)).dot(axis))
	middle *= b * (1. - c) * edge * (1. - smoothstep(88., 107., y))
	var middle_tip := smoothstep(-10., 11., (p - Vector2(303, 55)).dot(axis))
	var ring := a * (1. - b) * edge * (1. - smoothstep(94., 114., y))
	var little := (1. - a) * (1. - smoothstep(145., 163., y))
	little *= smoothstep(70., 130., x) * smoothstep(38., 96., y)
	var thumb := smoothstep(397., 418., x) * (1. - smoothstep(471., 542., x))
	thumb *= smoothstep(178., 232., y) * (1. - smoothstep(280., 344., y))
	return PackedFloat32Array([1. - index - middle - ring - little - thumb, index * (1. - index_tip),
		index * index_tip, middle * (1. - middle_tip), middle * middle_tip, ring, little, thumb])
