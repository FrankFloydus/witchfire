extends SceneTree
## Offline silhouettes on the original ornaments sheet. All UVs are in source pixels.
## The jar in the painting overlaps part of the barrel. Fill only that occluded
## area with a strip of staves sampled from the far edge. Each object stands alone.
const SHEET := Vector2(1536, 1024)
const SCALE := 0.00233
const SEAM := [[1138,760],[1160,764],[1175,773],[1176,788],[1186,793],[1191,808],[1191,822],[1180,838],[1188,860],[1191,889],[1188,901],[1244,904],[1265,909],[1278,918],[1274,936],[1289,947],[1303,973],[1303,998]]

func _initialize() -> void:
	var jug := [[1025,760]]
	jug.append_array(SEAM)
	jug.append([1025,998])
	save_cutout("jug", jug, Vector2(1146, 994))
	var barrel := [[1060,534],[1534,534],[1534,999],[1303,999]]
	var reverse := SEAM.duplicate()
	reverse.reverse()
	barrel.append_array(reverse)
	barrel.append([1060,760])
	save_cutout("barrel", barrel, Vector2(1328, 986))
	quit()

func save_cutout(id: String, outline: Array, foot: Vector2) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path := PackedVector2Array()
	for point in outline:
		path.append(Vector2(point[0], point[1]))
	var faces := Geometry2D.triangulate_polygon(path)
	assert(faces.size() > 0)
	for i in faces:
		add_corner(surface, path[i], path[i], foot)
	if id == "barrel":
		# The seam and fill share exact vertices. The artwork above the jar stays intact.
		for i in SEAM.size() - 3:
			var a := Vector2(SEAM[i][0], SEAM[i][1])
			var b := Vector2(SEAM[i+1][0], SEAM[i+1][1])
			var edge_a := Vector2(1159.0 + maxf(a.y - 844.0, 0.0) * 0.25, a.y)
			var edge_b := Vector2(1159.0 + maxf(b.y - 844.0, 0.0) * 0.25, b.y)
			a.x = maxf(a.x, edge_a.x)
			b.x = maxf(b.x, edge_b.x)
			for xy: Vector2 in [edge_a, a, b, b, edge_b, edge_a]:
				var src := Vector2(1485.0 - (xy.x - 1159.0), xy.y)
				add_corner(surface, xy, src, foot)
	var result := ResourceSaver.save(surface.commit(), "res://game/environments/catacombs/props/meshes/MSH_Prop_BarrelSprite.res" if id == "barrel" else "res://game/environments/catacombs/props/meshes/MSH_Prop_JugSprite.res")
	assert(result == OK)

func add_corner(surface: SurfaceTool, xy: Vector2, uv: Vector2, foot: Vector2) -> void:
	surface.set_normal(Vector3.BACK)
	surface.set_uv(uv / SHEET)
	surface.add_vertex(Vector3(xy.x - foot.x, foot.y - xy.y, 0.0) * SCALE)
