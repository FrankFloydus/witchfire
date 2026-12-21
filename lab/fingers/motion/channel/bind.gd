extends SceneTree
## Offline bind only. Writes the two editable Channel polygons. All measurements
## are in 1024-wide hand space. The outer rows retain the shader's flame halo.
const JOINTS := ["Palm", "Palm/Index", "Palm/Index/Tip", "Palm/Middle", "Palm/Middle/Tip", "Palm/Thumb", "Palm/Ring"]
const LEFT := preload("res://lab/fingers/motion/channel/left_ink.tres")
const RIGHT := preload("res://lab/fingers/motion/channel/right_ink.tres")
const COLUMNS := [0,186,206,220,227,233,238,244,249,254,259,264,269,274,279,284,289,294,299,304,309,314,319,324,330,337,346,358,369,382,402,438,482,512]

func _initialize() -> void:
	var a := _write(false)
	var b := _write(true)
	quit(0 if a == OK and b == OK else 1)

func _write(right: bool) -> Error:
	var mesh := Polygon2D.new()
	mesh.name = "Paint"
	var stock := RIGHT if right else LEFT
	mesh.texture = stock.get_shader_parameter(&"cupped")
	mesh.material = stock
	mesh.skeleton = NodePath("../Skeleton2D")
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var faces: Array[PackedInt32Array] = []
	var weights: Array[PackedFloat32Array] = []
	weights.resize(JOINTS.size())
	var wrist := Vector2(385,381) if right else Vector2(130,364)
	var cols := COLUMNS.duplicate()
	cols.push_front(112 - wrist.x if right else wrist.x - 400)
	cols.push_back(912 - wrist.x if right else wrist.x + 400)
	if right:
		cols.reverse()
	for x in cols:
		# Follow the air gaps between the digits. Each hand has its own
		# painted contour. Only the measurement axis points inward on both.
		var a := clampf(176. - .22*(x-277.), 157., 178.) if right else clampf(164. - .27*(x-254.), 137., 166.)
		var b := clampf(227. + .14*(x-273.), 223., 242.) if right else clampf(199. + .12*(x-266.), 197., 211.)
		var c := clampf(263. + .12*(x-254.), 263., 274.) if right else clampf(232. + .1*(x-252.), 232., 243.)
		var rows := [wrist.y-550., 0., 58., a-62., a-50., a-39., a-28., a-20., a-13., a-7., a-3., a+3., a+10.,
			lerpf(a,b,.42), b-14., b-8., b-4., b+4., b+9., c-13., c-5., c+4., c+10.,
			c+16., c+22., c+31., c+42., c+54., c+66., c+80., c+105., 420., 576., wrist.y+290.]
		for y in rows:
			var p := Vector2(512.-x if right else x,y)
			var id := vertices.size()
			vertices.push_back(p)
			uvs.push_back(((p-wrist) + Vector2(400.,550.)) / Vector2(800.,840.) * mesh.texture.get_size())
			var w := _influences(Vector2(x,y), Vector3(a,b,c),right)
			for j in JOINTS.size():
				weights[j].push_back(w[j])
			if id >= rows.size() and id % rows.size() != 0:
				var previous := id - rows.size()
				faces.append(PackedInt32Array([previous-1,id-1,id]))
				faces.append(PackedInt32Array([previous-1,id,previous]))
	mesh.polygon = vertices
	mesh.uv = uvs
	mesh.polygons = faces
	for j in JOINTS.size():
		mesh.add_bone(NodePath(JOINTS[j]),weights[j])
	var packed := PackedScene.new()
	var result := packed.pack(mesh)
	if result == OK:
		var file := "right_paint.tscn" if right else "left_paint.tscn"
		result = ResourceSaver.save(packed, "res://lab/fingers/motion/channel/" + file)
	print("Channel ", mesh.polygon.size(), " vertices, ", faces.size(), " faces, ", error_string(result))
	mesh.free()
	return result

func _influences(p: Vector2, gap: Vector3, right: bool) -> PackedFloat32Array:
	var x := p.x
	var y := p.y
	var edge := 1. - smoothstep(382., 438., x)
	var width := 6. + 28.*smoothstep(260.,340.,x)
	var below_index := smoothstep(gap.x-width,gap.x+width,y)
	var below_middle := smoothstep(gap.y-width*.69,gap.y+width*.69,y)
	var below_ring := smoothstep(gap.z-10.-20.*smoothstep(335.,380.,x),gap.z+10.,y)
	# Use the phalanx axis to keep each claw rigid through its last joint.
	var axis := Vector2(32,-12).normalized() if right else Vector2(33,-15).normalized()
	var knuckle := Vector2(259,149) if right else Vector2(244,138)
	var joint := Vector2(291,137) if right else Vector2(277,123)
	var index := smoothstep(-8.,12.,(p-knuckle).dot(axis))
	index *= smoothstep(knuckle.x-9.,knuckle.x+4.,x) * (1.-below_index) * smoothstep(56.,84.,y) * (1.-smoothstep(337.,398.,x))
	var tip_i := smoothstep(-11.,11.,(p-joint).dot(axis))
	var middle := smoothstep(266.,289.,x) if right else smoothstep(254.,278.,x)
	middle *= below_index * (1.-below_middle) * (1.-smoothstep(362.,410.,x))
	var tip_m := smoothstep(301.,321.,x) if right else smoothstep(294.,314.,x)
	var ring := smoothstep(272.,295.,x) if right else smoothstep(260.,280.,x)
	ring *= below_middle * (1.-below_ring) * (1.-smoothstep(327.,369.,x))
	var thumb := smoothstep(313.,335.,x) if right else smoothstep(300.,322.,x)
	thumb *= below_ring * (1.-smoothstep(gap.z+68.,gap.z+105.,y)) * edge
	return PackedFloat32Array([maxf(0.,1.-index-middle-ring-thumb),index*(1.-tip_i),index*tip_i,middle*(1.-tip_m),middle*tip_m,thumb,ring])
