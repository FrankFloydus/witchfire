extends SceneTree
## The two wrists share one unmarked skin. Reuse the painted
## Push skin from the wardrobe on the four dorsal planes of the fist.
const LAB := "res://lab/fingers/grasp/hand/"
const SOURCE := "res://lab/ring/art/skin.png"
const DONOR := Vector2(788,1230)
# Centre and scale of each back-of-hand patch, in the unflipped atlas.
const BASES := [Vector3(371,302,1.22), Vector3(994,302,1.16),
	Vector3(368,902,1.16), Vector3(973,904,1.16)]
const MID := [Color(.643,.520,.567), Color(.623,.499,.547),
	Color(.616,.493,.541), Color(.607,.485,.533)]
const PUSH_MID := Color(.722,.546,.600)

func _sheet(file: String) -> Image:
	var tex := Image.new()
	if tex.load_png_from_buffer(FileAccess.get_file_as_bytes(file)) != OK:
		push_error(file)
	return tex

func _sample(tex: Image, uv: Vector2) -> Color:
	var i := Vector2i(uv)
	var f := uv-Vector2(i)
	var a := tex.get_pixel(i.x,i.y).lerp(tex.get_pixel(i.x+1,i.y),f.x)
	var b := tex.get_pixel(i.x,i.y+1).lerp(tex.get_pixel(i.x+1,i.y+1),f.x)
	return a.lerp(b,f.y)

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var palm := _sheet(SOURCE)
	var atlas := _sheet(LAB+"gauntlet.png")
	if palm.get_size() != Vector2i(1024,1536) or atlas.get_size() != Vector2i(1254,1254):
		quit(1)
		return
	for i in BASES.size():
		var seat: Vector3 = BASES[i]
		var at := Vector2i(seat.x,seat.y)
		for y in range(-95,116):
			for x in range(-112,104):
				var uv := Vector2(x,y)/seat.z
				var across := uv.dot(Vector2(.86,-.51))
				var down := uv.dot(Vector2(.51,.86))
				var d := Vector2(across/69.,(down-7.)/81.).length()
				var weight := 1.-smoothstep(.79,1.,d)
				if weight <= 0.:
					continue
				var pos := at + Vector2i(x,y)
				var src := atlas.get_pixelv(pos)
				var bare := _sample(palm, DONOR+uv)
				var inkless: Color = (bare-PUSH_MID)*.84+MID[i]
				inkless.a = src.a
				atlas.set_pixelv(pos, src.lerp(inkless,weight))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LAB+"bare"))
	quit(0 if atlas.save_png(LAB+"bare/gauntlet.png") == OK else 1)
