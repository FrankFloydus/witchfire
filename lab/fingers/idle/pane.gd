extends Control
## Compare the same equipment, exposure and UVs at a fixed wrist position.
const PAINT := preload("res://lab/painted_casts/play.gd")
@export_enum("Original", "Subtle", "Expressive") var motion := 0
@onready var skin := $Skin
@onready var right_skin := get_node_or_null("RightSkin")
@onready var ink: ShaderMaterial = $Skin/Flex/Paint.material

func _ready() -> void:
	PAINT.bind_emerald(ink)
	ink.set_shader_parameter(&"equipped",false)
	if right_skin:
		PAINT.bind_emerald(right_skin.paint.material)
		right_skin.paint.material.set_shader_parameter(&"equipped",false)
	resized.connect(queue_redraw)

func frame(detail: bool, solo: bool) -> void:
	# Hand coordinates are in the native 512 x 490 Rest crop.
	var scale_px := (2.0 if detail else 1.33) if solo else (1.55 if detail else .88)
	var centre := Vector2(365,134) if detail else (Vector2(280,157) if solo else Vector2(273,223))
	if right_skin:
		scale_px = 1.85 if detail else 1.23
		centre = Vector2(517,133 if detail else 188)
		_place(right_skin, Vector2(512. - centre.x,centre.y), scale_px)
	_place(skin,centre,scale_px)

func _place(hand: Node2D, centre: Vector2, factor: float) -> void:
	hand.scale = Vector2.ONE * factor
	hand.position = (size * .5 - centre * factor).round()
	hand.paint.material.set_shader_parameter(&"pixel_scale", hand.get_screen_transform().x.length())
	hand.get_node("Flex/Skeleton2D").force_update_transform()

func outfit(equipped: bool, torch: bool, retro: bool) -> void:
	PAINT.set_full_set(ink,equipped)
	ink.set_shader_parameter(&"classic",retro)
	var points := PackedVector4Array()
	var colors := PackedVector3Array()
	points.resize(23)
	colors.resize(23)
	if torch:
		points[3] = Vector4(-.76, .2, -.09, 2.45)
		colors[3] = Vector3(3.2, 1.83, .95)
		points[4] = Vector4(.25, .6, -.34, 2.0)
		colors[4] = Vector3(.4, .72, 1.4)
	ink.set_shader_parameter(&"points",points)
	ink.set_shader_parameter(&"radiance",colors)
	if right_skin:
		# The right sheet retains the original amethyst layout.
		var violet: ShaderMaterial = right_skin.paint.material
		violet.set_shader_parameter(&"show_original",equipped)
		violet.set_shader_parameter(&"classic",retro)
		violet.set_shader_parameter(&"points",points)
		violet.set_shader_parameter(&"radiance",colors)

func _draw() -> void:
	# Keep the engraving still so a few pixels of fingertip motion read.
	var core := size * Vector2(.5 if right_skin else .53,.49)
	var r := minf(size.x,size.y)*.45
	var bronze := Color(.87,.675,.39,.17)
	for d in [0.,5.]:
		draw_arc(core,r+d,0.,TAU,160,bronze,1.,true)
	for i in 48:
		var ray := Vector2.from_angle(i*TAU/48.)
		draw_line(core+ray*(r+5.),core+ray*(r+(12. if i%4==0 else 8.)),bronze,1.,true)
	var edge := Color(.67,.51,.30,.72)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.66,.5,.3,.45),false,2.)
	for corner: Vector2 in [Vector2.ZERO,Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
		var sign_v := Vector2.ONE - 2.*corner
		var point := corner*size + sign_v*6.
		draw_polyline(PackedVector2Array([point+sign_v*Vector2(24,0),point,point+sign_v*Vector2(0,24)]),edge,1.,true)
		draw_line(point + sign_v * Vector2(0,10),point + sign_v * Vector2(10,0),edge,1.,true)
