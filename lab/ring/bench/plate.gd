extends Control
## The exact wardrobe material at a fixed light. Coordinates in fit files
## start at the outer edge of each hand on its original sheet.
const WRISTS := [
	[Vector2(175,275), Vector2(175,268), Vector2(175,316), Vector2(130,364)],
	[Vector2(175,275), Vector2(179,279), Vector2(169,332), Vector2(127,381)]
]
var paint := ShaderMaterial.new()
var focus: Vector2
var pixels: Vector2
var zoom := 1.0

func prepare(kit: Node) -> void:
	paint.shader = kit.wear_shader
	$Illustration.material = paint
	var bare := [kit.hands_sheet, kit.hands_volume, kit.casting_sheet, kit.casting_volume]
	for i in 4:
		var src: String = ["hands", "hands-relief", "channel", "channel-relief"][i]
		paint.set_shader_parameter(["illustration", "relief", "cupped", "cupped_relief"][i],
			load("res://game/characters/witch/hands/art/TEX_LegacyHand_Art_" + src.replace("-", "_").to_pascal_case() + ".png"))
		paint.set_shader_parameter(["bare_sheet", "bare_detail", "bare_cupped", "bare_cupped_detail"][i], bare[i])
	kit.bind_skin(paint)
	var points := PackedVector4Array()
	points.resize(23)
	points[3] = Vector4(-.4, .15, 1., 6.)
	var colors := PackedVector3Array()
	colors.resize(23)
	colors[3] = Vector3(6., 5.75, 5.6)
	paint.set_shader_parameter("points", points)
	paint.set_shader_parameter("radiance", colors)

func display(hand: int, pose: int, loadout: Resource, mask: int, centre: Vector2, magnification: float) -> void:
	var ratio := 1672.0 / 1024.0 if pose == 3 else 1.0
	focus = centre
	zoom = magnification
	pixels = Vector2(-zoom if hand else zoom, zoom)
	$Illustration.scale = Vector2.ONE * ratio * zoom
	$Illustration.position = project(WRISTS[hand][pose] * ratio) - Vector2(400,550) * ratio * zoom
	paint.set_shader_parameter("pose", pose)
	paint.set_shader_parameter("right_hand", hand == 1)
	paint.set_shader_parameter("pixel_scale", zoom * ratio)
	loadout.bind_to(paint, mask)
	$Guides.queue_redraw()

func project(native: Vector2) -> Vector2:
	return size * 0.5 + (native - focus) * pixels

func unproject(point: Vector2) -> Vector2:
	return focus + (point - size * 0.5) / pixels
