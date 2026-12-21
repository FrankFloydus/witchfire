extends Control
## Reference view using the actual foreground material, isolated from spell light.
const FONT = preload("res://ui/fonts/Cinzel-SemiBold.ttf")
const PIVOT = [Vector2(175,275), Vector2(175,268), Vector2(175,316), Vector2(130,364)]
@export var fitting: PackedScene

func _ready():
	var kit = fitting.instantiate()
	for i in 6:
		var pose: int = [0,2,3][i%3]
		var panel: Control = get_child(i)
		var art: Control = panel.get_node("Illustration")
		var paint := ShaderMaterial.new()
		paint.shader = kit.wear_shader
		for j in 4:
			var src: String = ["hands","hands-relief","channel","channel-relief"][j]
			paint.set_shader_parameter(["illustration","relief","cupped","cupped_relief"][j],load("res://player/hands/art/"+src+".png"))
			paint.set_shader_parameter(["bare_sheet","bare_detail","bare_cupped","bare_cupped_detail"][j],[kit.hands_sheet,kit.hands_volume,kit.casting_sheet,kit.casting_volume][j])
		kit.bind_skin(paint,true)
		kit.left.bind_to(paint, 15 if i<3 else 8)
		var rect: Vector4 = [kit.ink_rest,kit.ink_clasp,kit.ink_push,kit.ink_channel][pose]
		var focus := Vector2(rect.x,rect.y)/(1672./1024. if pose==3 else 1.)
		var target := Vector2(panel.size.x*.515,panel.size.y*.61 if i<3 else panel.size.y*.5)
		var k: float = [1.01,1.02,.92,1.84,1.78,1.88][i]
		art.scale = Vector2.ONE*k
		art.position = target-(focus-PIVOT[pose]+Vector2(400.,550.))*k
		art.material = paint
		paint.set_shader_parameter("pixel_scale",k)
		paint.set_shader_parameter("pose",pose)
		var points := PackedVector4Array()
		points.resize(23)
		points[3]=Vector4(-.4,.15,1.,6.)
		var colors := PackedVector3Array()
		colors.resize(23)
		colors[3]=Vector3(6.,5.75,5.6)
		paint.set_shader_parameter("points",points)
		paint.set_shader_parameter("radiance",colors)
	kit.free()

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("120f17"))
	draw_string(FONT,Vector2(23,43),"A6    /    The Fanged Moon",HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("eedcbe"))
	draw_string(FONT,Vector2(858,39),"Left hand    ·    Ink study",HORIZONTAL_ALIGNMENT_RIGHT,398,16,Color("b8a78d"))
	for i in 3:
		draw_string(FONT,Vector2(22+i*414,91),["Idle","Left attack","Charged"][i],HORIZONTAL_ALIGNMENT_CENTER,406,18,Color("eac28c"))
	draw_line(Vector2(24,58),Vector2(1256,58),Color("705744"),1.)
