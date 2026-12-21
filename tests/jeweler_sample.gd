extends SceneTree
## Inspect the saved sockets on the live 2D rig. All equipment stays in memory.
const HANDS := preload("res://game/characters/witch/hands/SCN_LegacyHand_Hands.tscn")
const WEAR := preload("res://lab/ring/hand.gdshader")
const DIAL := preload("res://lab/ring/bench/plate.gd")
const GUIDES := [
	Vector4(273.29,229.72,436.29,170.43),
	Vector4(301.81,241.55,415.59,224.95),
	Vector4(361,279,406,266),
	Vector4(425,518.5,500,472.5),
]
const GEM := preload("res://lab/ring/domani.tres")
const BAND := preload("res://lab/ring/band.tres")
const POSES := ["Rest", "Clasp", "Push", "Channel"]
const FOCUS := [Vector2(295,153), Vector2(296,166), Vector2(298,193), Vector2(239,243)]
var hands
var kits := [preload("res://lab/ring/slots/left.tres").duplicate(),
		preload("res://lab/ring/slots/right.tres").duplicate()]
var post: ShaderMaterial = preload("res://game/ui/display/MAT_Retro.tres").duplicate()
var caption := Label.new()
var errors := 0
var candidate := false

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture") or DisplayServer.get_name() == "headless":
		quit(2)
		return
	root.unfocusable = true
	_run.call_deferred()

func _bind(ink: ShaderMaterial) -> void:
	# Use the rig's current bare atlases on both sides of the old cleanup mask.
	# No cuff, replacement skin or tattoo is needed for this fitting.
	var old := ink.duplicate()
	ink.shader = WEAR
	for pair in [["illustration","bare_sheet"], ["relief","bare_detail"],
			["cupped","bare_cupped"], ["cupped_relief","bare_cupped_detail"]]:
		for key in pair:
			ink.set_shader_parameter(key, old.get_shader_parameter(pair[0]))
	var clear := ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_RGBA8))
	ink.set_shader_parameter("untattooed_sheet", clear)
	ink.set_shader_parameter("untattooed_channel", clear)
	var off := PackedVector4Array()
	off.resize(4)
	off.fill(Vector4(-1000,-1000,1,1))
	ink.set_shader_parameter("ink_basis", off)
	var points := PackedVector4Array()
	var colors := PackedVector3Array()
	points.resize(23)
	colors.resize(23)
	points[3] = Vector4(-.4,.15,1.,6.)
	colors[3] = Vector3(6.,5.75,5.6)
	ink.set_shader_parameter("points", points)
	ink.set_shader_parameter("radiance", colors)

func _measure_thumb(image: Image, pose: int, zoom: float) -> void:
	# Signed distances in the native painting. Positive points down the screen.
	var line: Vector4 = GUIDES[pose]
	var base := Vector2(line.x,line.y)
	var axis := base.direction_to(Vector2(line.z,line.w))
	var fit = kits[0].thumb_fit
	var band: Vector2 = fit.frame(pose).origin
	var stone: Vector2 = fit.seat(pose)
	var factor := zoom / (1672./1024. if pose == 3 else 1.)
	var center := Vector2(320,382)
	var area := 0
	var total := Vector2.ZERO
	for y in range(270,494):
		for x in range(208,432):
			var c := image.get_pixel(x,y)
			if c.b > c.r+.14 and c.g > c.r+.04 and c.b > .36:
				total += Vector2(x+.5,y+.5)
				area += 1
	if area < 20:
		push_error("Missing blue gemstone in " + POSES[pose])
		errors += 1
		return
	var sample := band + (total / area - center) / factor
	print("%s left thumb in native px   band %.2f   seat %.2f   blue pixels %.2f" % [
		POSES[pose], axis.cross(band-base), axis.cross(stone-base), axis.cross(sample-base)])

func _sheet(slot: String, zoom: float, suffix := "") -> void:
	var retro := suffix.begins_with("-retro")
	post.set_shader_parameter("retro", retro)
	hands.set_retro(retro)
	for side in 2:
		var kit = kits[side]
		kit.index = BAND
		kit.middle = BAND
		kit.thumb = BAND
		kit.set(slot, GEM)
		kit.bind_to(hands.ink[side])
	var sheet := Image.create_empty(1280, 4*450, false, Image.FORMAT_RGBA8)
	for pose in 4:
		caption.text = "%s     /     Domani on %s     ·     Two silver bands     /     %s %.2f×" % [
			POSES[pose], slot if slot=="thumb" else slot+" finger", "Retro" if retro else "Native", zoom]
		for side in 2:
			var wrist: Node2D = [hands.left,hands.right][side].get_node("Wrist")
			var focus: Vector2 = FOCUS[pose]
			if suffix == "-detail":
				focus = kits[side].thumb_fit.frame(pose).origin / (1672./1024. if pose==3 else 1.)
			var offset: Vector2 = (DIAL.WRISTS[side][pose]-focus) * Vector2(-1 if side else 1,1)
			var center := Vector2(320+640*side, 382)
			wrist.global_transform = Transform2D(0., Vector2.ONE*zoom, 0., center+offset*zoom)
			var ink: ShaderMaterial = hands.ink[side]
			ink.set_shader_parameter("pose", pose)
			ink.set_shader_parameter("right_hand", side == 1)
			ink.set_shader_parameter("pixel_scale", zoom)
			ink.set_shader_parameter("heat", 0.)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		if suffix == "-detail":
			_measure_thumb(image,pose,zoom)
		sheet.blit_rect(image,Rect2i(0,135,1280,450),Vector2i(0,450*pose))
	var path := ("res://proof/fit-" if candidate else "res://proof/jeweler-") + slot + suffix + ".png"
	if sheet.save_png(path) != OK:
		errors += 1
	print(path)

func _run() -> void:
	var background := ColorRect.new()
	background.color = Color("231f2d")
	background.size = Vector2(1280,720)
	root.add_child(background)
	hands = HANDS.instantiate()
	root.add_child(hands)
	hands.process_mode = Node.PROCESS_MODE_DISABLED
	for ink in hands.ink:
		_bind(ink)
	var screen := ColorRect.new()
	screen.material = post
	post.set_shader_parameter("vignette", 0.)
	screen.size = background.size
	root.add_child(screen)
	var header := ColorRect.new()
	header.position = Vector2(0,135)
	header.size = Vector2(1280,38)
	header.color = Color("100d16")
	root.add_child(header)
	header.add_child(caption)
	caption.size = header.size
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color",Color("f0dec0"))
	await process_frame
	for slot in ["thumb","index","middle"]:
		await _sheet(slot, 1.52)
		await _sheet(slot, 1.52, "-retro")
	await _sheet("thumb", 1., "-retro-1x")
	await _sheet("thumb", 3.2, "-detail")
	candidate = true
	preload("res://tests/ring_proposal.gd").apply(kits)
	for slot in ["thumb","index","middle"]:
		await _sheet(slot, 1.52)
		await _sheet(slot, 1., "-retro")
	await _sheet("thumb", 3.2, "-detail")
	print("Ring inspection errors ",errors)
	quit(1 if errors or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else 0)
