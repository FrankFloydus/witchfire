extends SceneTree
## Static mesh source. Rebuild with godot --headless --path . --script res://game/environments/training_ground/props/bake_training_dummy.gd

const OAK := Color("976740aa")
const LINEN := Color("cda36b")
const BIND := Color("cf9654")
const TAR := Color("37211b")
const HAY := Color("f4c769")
const IRON := Color("554548")
const RED := Color("972327")
const UP := Vector3.UP
const FACE := Vector3.BACK
const SIDE := Vector3.RIGHT

var tool := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed = 7649
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stand()
	_tunic()
	_hood()
	# Face paint is masked by zero vertex alpha.
	_rod(UP*1.35 + FACE*.152, UP*1.35 + FACE*.212, .273, .274, TAR, 32)
	_rod(UP*1.35 + FACE*.211, UP*1.35 + FACE*.223, .274, .261, BIND, 32)
	_rod(UP*1.35 + FACE*.222, UP*1.35 + FACE*.234, .258, .254, Color(1,1,1,0), 32)
	for i in 8:
		var p := UP*1.35 + FACE*.23 + Vector3(cos(i*PI/4),sin(i*PI/4),0)*.235
		_rod(p,p+FACE*.014,.015,.008,IRON,6)
	tool.index()
	var mesh := tool.commit()
	mesh.resource_name = "Straw penitent"
	print(mesh.get_aabb())
	quit(ResourceSaver.save(mesh, "res://game/environments/training_ground/props/meshes/MSH_Prop_TrainingDummy.res", ResourceSaver.FLAG_COMPRESS))

func _stand() -> void:
	for i in 4:
		var dir := SIDE.rotated(UP,PI*.25+i*PI*.5)
		_rod(UP*.078, UP*.078+dir*.412,.07,.07,OAK,8)
		_rod(UP*.078+dir*.31, UP*.078+dir*.369,.078,.078,IRON,8)
		_rod(UP*.41,UP*.113+dir*.276,.041,.046,OAK,6)
		_rod(UP*.37+dir*.088,UP*.37+dir*.12,.022,.015,IRON,6)
	_rod(Vector3.ZERO,UP*1.77,.116,.075,OAK,9)
	for h in [.14,.416,.788]:
		_rod(UP*h,UP*(h+.052),.123,.123,IRON)
	for i in 7:
		var h := .584+i*.025
		_rod(UP*h,UP*(h+.023),.11,.115,BIND)
	_rod(Vector3(-.078,.785,.072),Vector3(.088,.58,.067),.019,.015,BIND,6)
	_rod(Vector3(-.046,.6,.094),Vector3(-.07,.445,.11),.014,.007,BIND,5)

func _tunic() -> void:
	_rod(UP*.76,UP*.94,.171,.194,LINEN)
	_rod(UP*.94,UP*1.485,.195,.315,LINEN,12,.605)
	_rod(UP*1.485,UP*1.625,.315,.145,LINEN,12,.605)
	_rod(UP*.944,UP*1.019,.206,.224,TAR)
	for i in 4:
		_rod(UP*(.925+i*.027),UP*(.95+i*.027),.213+i*.004,.215+i*.004,BIND)
	for i in 24:
		var d := FACE.rotated(UP,i*TAU/24)
		var a := UP*.94 + d*.18
		var b := UP*rng.randf_range(.65,.82) + d*rng.randf_range(.205,.246)
		_rod(a,b,.033,.014,RED if i%7<3 else LINEN,5)
		for j in 3:
			var offset := d*.029 + SIDE.rotated(UP,i*TAU/24)*rng.randf_range(-.035,.035)
			_rod(b.lerp(a,.25), b+offset-UP*rng.randf_range(.04,.138),.011,.001,HAY,4)
	for side: int in [-1,1]:
		var arm := (SIDE*side-UP*.064).normalized()
		var base := UP*1.49
		_rod(base,base+arm*.537,.108,.073,OAK,8)
		_rod(base+arm*.16,base+arm*.423,.149,.108,RED)
		for i in 6:
			var x := .319+i*.021
			_rod(base+arm*x,base+arm*(x+.019),.132-i*.003,.135-i*.003,BIND)
		for i in 21:
			var d := FACE.rotated(arm,i*TAU/21)
			_rod(base+arm*.409+d*.084,base+arm*rng.randf_range(.476,.556)+d*rng.randf_range(.082,.151),.019,.002,HAY,5)
		var strip := base+arm*.356
		_rod(strip,strip-UP*.23+arm*.03,.049,.036,RED,6)
		_rod(strip-UP*.23+arm*.03,strip-UP*(.36+side*.07),.036,.003,RED,6)
		_rod(base+arm*.209+FACE*.103,UP*.967-SIDE*.093*side+FACE*.191,.026,.022,TAR,6)
		_rod(base+arm*.209-FACE*.103,UP*.967-SIDE*.093*side-FACE*.191,.026,.022,TAR,6)

func _hood() -> void:
	_rod(UP*1.58,UP*1.674,.163,.104,RED)
	_rod(UP*1.652,UP*1.78,.106,.157,LINEN)
	_rod(UP*1.78,UP*1.916,.157,.142,LINEN)
	_rod(UP*1.916,UP*1.977,.142,.061,LINEN)
	_rod(UP*1.784,UP*1.861,.16,.154,TAR)
	_rod(UP*1.85,UP*1.869,.155,.156,RED)
	for i in 3:
		_rod(UP*(1.619+.022*i),UP*(1.639+.022*i),.148-.009*i,.147-.009*i,BIND)
	for side: int in [-1,1]:
		var edge := SIDE*side
		for j in 4:
			var p := edge*(.087-j*.011) + UP*(1.92+j*.01)
			_rod(p+FACE*(.067-j*.005),p+FACE*(.099-j*.009)+UP*.012,.006,.005,TAR,5)
		for i: int in [-1,1]:
			var p := UP*1.816 + edge*.063 + FACE*.142
			var stroke := UP*.031*i + edge*.025 - FACE*.012
			_rod(p-stroke,p+stroke,.011,.008,RED,5)
	_rod(Vector3(-.058,1.744,.13),Vector3(0,1.736,.144),.009,.008,TAR,5)
	_rod(Vector3(.058,1.727,.123),Vector3(0,1.736,.144),.009,.008,TAR,5)
	for i in range(-2,3):
		var p := Vector3(.021*i,1.736-i*.003,.145-absf(i)*.006)
		_rod(p-UP*.016-FACE*.007,p+UP*.017+FACE*.006,.006,.005,TAR,5)

# Tapered polygon sections. Map each facet in metres, with flat normals.
func _rod(a: Vector3,b: Vector3,r: float,s: float,dye: Color,n := 12,depth := 1.0) -> void:
	var axis := a.direction_to(b)
	var tip := axis.cross(UP if absf(axis.y)<.98 else SIDE).normalized()
	var color := dye
	var squash := Vector3(1,1,depth)
	for i in n:
		var f := tip.rotated(axis,TAU*i/n)*squash
		var g := tip.rotated(axis,TAU*(i+1)/n)*squash
		if dye.a > 0.0:
			color = dye.darkened(rng.randf_range(.0,.24))
		tool.set_color(color)
		_face(a+f*r,b+f*s,b+g*s)
		_face(a+f*r,b+g*s,a+g*r)
		_face(a,a+f*r,a+g*r)
		_face(b,b+g*s,b+f*s)

func _face(a: Vector3,b: Vector3,c: Vector3) -> void:
	var norm := (c-a).cross(b-a).normalized()
	var u := norm.cross(UP if absf(norm.y)<.98 else SIDE).normalized()
	var v := norm.cross(u)
	tool.set_normal(norm)
	for p: Vector3 in [a,b,c]:
		tool.set_uv(Vector2(p.dot(u),p.dot(v))*2.0)
		tool.add_vertex(p)
