extends SceneTree
## Draw captions in the contact-sheet gutters only. The transparent cels are never edited.
const OUT := "res://proof/hand_library/"
const DATA := preload("res://lab/hand_library/build.gd")
var face := FontFile.new()
var size := Vector2i(16, 0)
var tint := Color("#d6c6b6")

func _caption(page: Image, label: String, center: Vector2i) -> void:
	var pen := center.x
	var indices := []
	var length := 0.
	for c in label.length():
		var idx := face.get_glyph_index(size.x,label.unicode_at(c),0)
		indices.append(idx)
		length += face.get_glyph_advance(0,size.x,idx).x+1
	pen -= roundi(length/2)
	for idx in indices:
		var texture := face.get_glyph_texture_idx(0,size,idx)
		var clip := Rect2i(face.get_glyph_uv_rect(0,size,idx))
		if texture>=0 and clip.has_area():
			var off := Vector2i(face.get_glyph_offset(0,size,idx))
			var pixels := face.get_texture_image(0,size,texture)
			for y in clip.size.y:
				for x in clip.size.x:
					var alpha := pixels.get_pixelv(clip.position+Vector2i(x,y)).a
					var dest := Vector2i(pen,center.y)+off+Vector2i(x,y)
					var prev := page.get_pixelv(dest)
					page.set_pixelv(dest,prev.lerp(tint,alpha))
		pen += roundi(face.get_glyph_advance(0,size.x,idx).x)+1

func _open(name: String) -> Image:
	var page := Image.new()
	page.load_png_from_buffer(FileAccess.get_file_as_bytes(OUT+name+".png"))
	return page

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	face.load_dynamic_font("res://game/ui/fonts/FNT_CinzelSemiBold.ttf")
	face.render_range(0,size,32,126)
	var sheet := _open("overview")
	for i in DATA.CELLS.size():
		var text: String = DATA.CELLS[i][0].capitalize()
		_caption(sheet,text,Vector2i(220+448*(i%3),22+240*(i/3)))
	var check := _open("comparison")
	for i in 3:
		var title: String = ["Rest","Grasp Squeeze","Grasp Crush"][i]
		_caption(check,title+"  /  Before",Vector2i(300,32+404*i))
		_caption(check,title+"  /  After",Vector2i(908,32+404*i))
	if sheet.save_png(OUT+"poses.png") != OK or check.save_png(OUT+"forearms.png") != OK:
		quit(1)
		return
	quit(0)
