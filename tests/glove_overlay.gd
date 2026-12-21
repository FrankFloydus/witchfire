extends SceneTree
## Inspect the actual Paint pass at half native drawing resolution.
const OUT := "res://proof/glove_overlay/"
const ART := preload("res://game/characters/witch/atelier/paint/pose_data.gd").ART
const TILE := 627
const GLOVES := ["kid", "lace", "scale", "chapel"]
const COMPARE := ["rest", "push", "turn_palm"]
const CROP := Rect2i(96, 84, 416, 404)
# Centres of unobscured plum claw patches, measured on the left Bare proof.
const NAILS := {
	"rest": [Vector2i(436, 172), Vector2i(468, 250), Vector2i(429, 306), Vector2i(369, 323), Vector2i(441, 333)],
	"clasp": [Vector2i(429, 215), Vector2i(453, 296), Vector2i(437, 351)],
	"channel": [Vector2i(396, 148), Vector2i(423, 237), Vector2i(392, 274), Vector2i(355, 319), Vector2i(440, 333)],
	"push": [Vector2i(145, 210), Vector2i(239, 136), Vector2i(323, 122), Vector2i(413, 165), Vector2i(460, 366)],
	"grasp_reach": [Vector2i(154, 214), Vector2i(232, 142), Vector2i(322, 118), Vector2i(402, 160), Vector2i(453, 358)],
	"grasp_curl": [Vector2i(384, 190), Vector2i(434, 236), Vector2i(430, 321), Vector2i(336, 225)],
	"grasp_squeeze": [Vector2i(429, 324), Vector2i(406, 308)],
	"grasp_crush": [Vector2i(355, 358)],
	"turn_edge": [Vector2i(438, 161), Vector2i(478, 188), Vector2i(463, 248), Vector2i(413, 315), Vector2i(335, 294)],
	"turn_palm": [Vector2i(219, 192), Vector2i(383, 207), Vector2i(435, 205), Vector2i(459, 238), Vector2i(453, 291)],
	"palm_closing": [Vector2i(287, 224), Vector2i(299, 306), Vector2i(312, 333), Vector2i(329, 358), Vector2i(353, 389)],
	"palm_closed": [Vector2i(244, 299), Vector2i(223, 372), Vector2i(242, 399), Vector2i(258, 429)],
	"snap_press": [Vector2i(405, 152), Vector2i(433, 302), Vector2i(353, 387)],
	"snap_strike": [Vector2i(416, 161), Vector2i(419, 282), Vector2i(341, 385), Vector2i(338, 403)],
	"ward_seal": [Vector2i(359, 119), Vector2i(413, 291)],
}
var view: SubViewport
var bare := {}
var comparison := Image.create_empty(CROP.size.x * 3, CROP.size.y * 4, false, Image.FORMAT_RGBA8)
var changed_min := 1.0
var alpha_errors := 0
var nail_errors := 0
var paint
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		if errors < 8:
			push_error(message)
		errors += 1

func _nails(pose: String, frame: Image, id: String) -> void:
	for center: Vector2i in NAILS[pose]:
		for side in 2:
			var p := center if not side else Vector2i(TILE * 2 - 1 - center.x, center.y)
			for y in range(p.y - 1, p.y + 2):
				for x in range(p.x - 1, p.x + 2):
					var color := frame.get_pixel(x, y)
					if id.is_empty():
						_check(color.a8 == 255 and color.r8 < 115 and color.b8 > color.r8 and color.b8 > color.g8 + 8,
							"Invalid bare nail sample %s (%d, %d) %s" % [pose, x, y, color])
					elif color != bare[pose].get_pixel(x, y):
						nail_errors += 1
						_check(false, "%s repainted a nail on %s at (%d, %d)" % [id, pose, x, y])

func _compare(pose: String, frame: Image, id: String) -> void:
	var src: PackedByteArray = bare[pose].get_data()
	var dst := frame.get_data()
	for side in 2:
		var alpha := 0
		var skin := 0
		var changed := 0
		for y in TILE:
			var start := (y * 2 + side) * TILE * 4
			for i in range(start, start + TILE * 4, 4):
				if src[i + 3] != dst[i + 3]:
					alpha += 1
				# Ignore the extended forearm and transparent or antialiased edges.
				if y >= 425 or src[i + 3] != 255 or src[i] < 85:
					continue
				skin += 1
				if absi(src[i] - dst[i]) + absi(src[i + 1] - dst[i + 1]) + absi(src[i + 2] - dst[i + 2]) >= 18:
					changed += 1
		var label := "%s %s %s" % [id, pose, "right" if side else "left"]
		alpha_errors += alpha
		_check(alpha == 0, "%s changed %d alpha pixels" % [label, alpha])
		var ratio := float(changed) / maxi(skin, 1)
		changed_min = minf(changed_min, ratio)
		_check(skin > 1000 and ratio > 0.1, "%s recolored %d/%d skin pixels" % [label, changed, skin])

func _sheet(id: String, moving := false) -> void:
	paint.set_glove(id)
	var sheet := Image.create_empty(TILE * 4, TILE * 4, false, Image.FORMAT_RGBA8) if not moving else null
	var i := 0
	for pose: String in ART:
		if moving and pose not in ["rest", "channel", "turn_palm", "push", "ward_seal"]:
			continue
		# Align full source paintings without the game camera crop or arm extension.
		for side in 2:
			var bones := {}
			if moving:
				var sign_x := -1. if side else 1.
				bones = {"Index": sign_x * .07, "Index/Tip": sign_x * .04, "Middle": -sign_x * .065, "Thumb": sign_x * .05}
			paint.show_hand({"side": "right" if side else "left", "pose": pose, "bones": bones, "matrix": [1, 0, 0, 1, 0, 0]})
			var sprite: Sprite2D = paint.get_node("Right" if side else "Left")
			sprite.transform = Transform2D(0.0, Vector2.ONE * 0.5, 0.0, Vector2(TILE * side, 0) - sprite.offset * 0.5)
			sprite.material.set_shader_parameter("arm_extra", 0.0)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		frame.convert(Image.FORMAT_RGBA8)
		if not moving:
			_nails(pose, frame, id)
		if id.is_empty():
			bare[pose] = frame
		else:
			_compare(pose, frame, id)
			if not moving and pose in COMPARE:
				comparison.blit_rect(frame, CROP, Vector2i(COMPARE.find(pose), GLOVES.find(id)) * CROP.size)
		if moving:
			continue
		sheet.blit_rect(frame, Rect2i(0, 0, TILE, TILE), Vector2i(i % 4, i / 4) * TILE)
		if pose == "rest":
			sheet.blit_rect(frame, Rect2i(TILE, 0, TILE, TILE), Vector2i(3, 3) * TILE)
		i += 1
	var name := "bare" if id.is_empty() else id
	if not moving:
		_check(sheet.save_png(OUT + name + ".png") == OK, "Save " + name)
	else:
		name += " flexed"
	print(name, "  alpha differences ", alpha_errors, "  nail differences ", nail_errors)
	alpha_errors = 0
	nail_errors = 0

func _labels(canvas: Node2D, image: Texture2D) -> void:
	var font := ThemeDB.fallback_font
	var gold := Color("efc88b")
	canvas.draw_rect(Rect2(Vector2.ZERO, view.size), Color("17141a"))
	for col in COMPARE.size():
		var x := 120 + col * (CROP.size.x + 4)
		canvas.draw_string(font, Vector2(x, 32), COMPARE[col].capitalize(), HORIZONTAL_ALIGNMENT_CENTER, CROP.size.x, 20, gold)
		for row in GLOVES.size():
			var y := 48 + row * (CROP.size.y + 4)
			var rect := Rect2i(x, y, CROP.size.x, CROP.size.y)
			canvas.draw_rect(rect, Color("2a2630"))
			canvas.draw_texture_rect_region(image, rect, Rect2i(Vector2i(col, row) * CROP.size, CROP.size))
			if col == 0:
				canvas.draw_string(font, Vector2(0, y + CROP.size.y / 2), GLOVES[row].capitalize(), HORIZONTAL_ALIGNMENT_CENTER, 120, 20, gold)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	view = SubViewport.new()
	paint = preload("res://game/characters/witch/atelier/paint/SCN_Witch_Paint.tscn").instantiate()
	view.size = Vector2i(TILE * 2, TILE)
	view.transparent_bg = true
	root.add_child(view)
	view.add_child(paint)
	if ART.size() != 15 or not NAILS.has_all(ART.keys()):
		push_error("Expected 15 poses with claw samples")
		quit(1)
		return
	await _sheet("")
	for id in GLOVES:
		await _sheet(id)
	paint.set_retro(true)
	await _sheet("", true)
	for id in GLOVES:
		await _sheet(id, true)
	paint.hide()
	view.size = comparison.get_size() + Vector2i(132, 64)
	var canvas := Node2D.new()
	canvas.draw.connect(_labels.bind(canvas, ImageTexture.create_from_image(comparison)))
	view.add_child(canvas)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_check(view.get_texture().get_image().save_png(OUT + "comparison.png") == OK, "Save comparison")
	print("Glove overlay. 120 static + 40 flexed drawings, minimum recolored skin %.1f%%, errors %d" % [changed_min * 100, errors])
	quit(1 if errors else 0)
