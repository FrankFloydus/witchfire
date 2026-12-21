extends SceneTree
## Authoring utility. Rebuilds the editable Polygon2D only on explicit run.
## The two UV axes map native Rest paint to the 800 x 840 wrist rectangle.
const RIGHT := preload("res://game/characters/witch/hands/materials/MAT_LegacyHand_Materials_Right.tres")
const LEFT := preload("res://game/characters/witch/hands/materials/MAT_LegacyHand_Materials_Left.tres")
const JOINTS := ["Palm", "Palm/Middle", "Palm/Middle/Tip", "Palm/Index", "Palm/Index/Tip", "Palm/Thumb"]
const COLUMNS := [0,310,320,327,334,341,348,356,365,373,379,385,391,398,405,411,417,424,435,451,474,490,512]

const RIGHT_COLUMNS := [0,32,55,67,78,87,98,106,115,124,132,139,145,151,154,161,167,174,181,187,192,198,205,212,220,512]

func _initialize() -> void:
	var right := OS.get_cmdline_user_args().has("--right")
	var stock := RIGHT if right else LEFT
	var sheet_offset := Vector2(63,275) if right else Vector2(225,275)
	var columns := RIGHT_COLUMNS if right else COLUMNS
	var mesh := Polygon2D.new()
	mesh.name = "Paint"
	mesh.texture = stock.get_shader_parameter("illustration")
	mesh.material = stock
	mesh.skeleton = NodePath("../Skeleton2D")
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var faces: Array[PackedInt32Array] = []
	var weights: Array[PackedFloat32Array] = []
	weights.resize(JOINTS.size())
	# Follow the negative space between fingers. Keep the sleeve in the
	# same polygon so even the antialiased edge needs no extra compositing.
	for x in columns:
		var gap := clampf(90.0 - 0.53*(x-341), 68.0, 94.0)
		var rows := [0., 24., 40., 52., gap-10., gap-5., gap+5.,
			lerpf(gap+5.,113.,.33), lerpf(gap+5.,113.,.67), 113., 121., 132.,
			146., 158., 168., 179., 191., 204., 221., 240., 490.]
		if right:
			# Right crop uses x increasing towards the wrist. The two
			# clearances around the index close at different knuckles.
			gap = clampf(73. + .85*(x-163.), 73., 96.)
			rows = [0.,24.,37.,48.,57.,gap-8.,gap-3.,gap+4.,
				lerpf(gap+4.,119.,.43), 110.,119.,126.,132.,139.,148.,
				156.,164.,171.,181.,192.,199.,211.,224.,240.,490.]
		for y in rows:
			var p := Vector2(x,y)
			var id := vertices.size()
			vertices.push_back(p)
			uvs.push_back((p + sheet_offset) / Vector2(800,840) * mesh.texture.get_size())
			var w := _right_influences(p,gap) if right else _influences(p,gap)
			for b in JOINTS.size():
				weights[b].push_back(w[b])
			if x != 0 and y != 0.:
				var previous := id - rows.size()
				faces.append(PackedInt32Array([previous-1,id-1,id]))
				faces.append(PackedInt32Array([previous-1,id,previous]))
	mesh.polygon = vertices
	mesh.uv = uvs
	mesh.polygons = faces
	for b in JOINTS.size():
		mesh.add_bone(NodePath(JOINTS[b]),weights[b])
	var painting := PackedScene.new()
	var result := painting.pack(mesh)
	if result == OK:
		var file := "right_paint.tscn" if right else "paint.tscn"
		result = ResourceSaver.save(painting,"res://lab/fingers/idle/" + file)
	print("Idle hand skin: ", vertices.size(), " vertices, ", faces.size(), " triangles, ",error_string(result))
	mesh.free()
	quit(result)

func _influences(p: Vector2, gap: float) -> PackedFloat32Array:
	var x := p.x
	var y := p.y
	var falloff := 1.0 - smoothstep(474.,512.,x)
	var feather := 5. + 13. * smoothstep(389.,446.,x)
	var split := smoothstep(gap-feather,gap+feather,y)
	var middle := smoothstep(-10.,12.,(p-Vector2(341,65)).dot(Vector2(.899,-.438)))
	middle *= smoothstep(319.,338.,x) * (1.0 - split) * falloff
	var tip_m := smoothstep(-10.,11.,(p-Vector2(380,46)).dot(Vector2(.899,-.438)))
	var index := smoothstep(367.,391.,x) * split * falloff
	# The rear finger passes behind the index and touches the thumb.
	# Hold its root and ease the shared contour into the thumb flex.
	var open := smoothstep(385.,435.,x)
	index *= 1.0 - smoothstep(112.+10.*open,139.+30.*open,y)
	var tip_i := smoothstep(406.,428.,x)
	var thumb := smoothstep(145.,171.,y) * smoothstep(379.,397.,x)
	thumb *= (1.0 - smoothstep(214.,235.,y)) * (1.0 - index) * falloff
	return PackedFloat32Array([maxf(0.,1.-middle-index-thumb), middle*(1.-tip_m),middle*tip_m,index*(1.-tip_i),index*tip_i,thumb])


func _right_influences(p: Vector2, gap: float) -> PackedFloat32Array:
	var x := p.x
	var y := p.y
	var edge := smoothstep(0.,63.,x)
	var feather := 5. + 13. * (1.-smoothstep(105.,148.,x))
	var split := smoothstep(gap-feather,gap+feather,y)
	var axis := Vector2(-39,-14).normalized()
	var middle := smoothstep(-10.,12.,(p-Vector2(192,61)).dot(axis))
	middle *= (1.-smoothstep(192.,205.,x)) * (1.-split) * edge
	var tip_m := smoothstep(-10.,11.,(p-Vector2(153,47)).dot(axis))
	# Keep the rear knuckle fixed behind the moving index. The clear gap
	# between its nail and the thumb absorbs most of the closing movement.
	var index := (1.-smoothstep(143.,166.,x)) * split * edge
	var base := smoothstep(105.,154.,x)
	index *= 1.-smoothstep(132.-13.*base,166.-27.*base,y)
	var tip_i := 1.-smoothstep(104.,126.,x)
	var thumb := (1.-smoothstep(128.,147.,x)) * smoothstep(137.,164.,y)
	thumb *= (1.-smoothstep(218.,240.,y)) * (1.-index) * edge
	return PackedFloat32Array([maxf(0.,1.-middle-index-thumb), middle*(1.-tip_m),middle*tip_m,index*(1.-tip_i),index*tip_i,thumb])
