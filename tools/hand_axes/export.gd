extends SceneTree
## Export annotation plates directly from the 2D cels. No pose deformations or gear.
const OUT := "res://proof/hand_axes/"
const BG := Color("#211e28")
const BASE := "res://game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_"
const FINGERS := "res://lab/fingers/"
const CARD := Vector2i(264, 208)
const MAG := 3
var entries: Array[Dictionary] = []
var overview: Image
var sheet: Image
var path: String
var digest: String
var limits: Vector2
var failed := false

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	for folder in ["png", "web"]:
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT+folder)) != OK:
			push_error("Cannot create "+OUT+folder)
			quit(1)
			return
	overview = Image.create_empty(CARD.x * 4, CARD.y * 5, false, Image.FORMAT_RGB8)
	overview.fill(Color("#120f18"))
	_paired()
	_shared()
	_save(overview, OUT+"overview.png")
	var manifest := FileAccess.open(OUT+"poses.json", FileAccess.WRITE)
	if not manifest or failed:
		quit(1)
		return
	manifest.store_string(JSON.stringify(entries, "  ")+"\n")
	manifest.close()
	print("Exported %d unique hand drawings to %s" % [entries.size(), OUT])
	quit(0)

func _sheet(file: String, edge: Vector2) -> void:
	path = file
	limits = edge
	digest = FileAccess.get_sha256(file)
	sheet = Image.new()
	if sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Failed to load "+path)
		failed = true
		return
	sheet.convert(Image.FORMAT_RGBA8)

func _paired() -> void:
	_sheet(BASE+"Hands.png", Vector2(.04,.87))
	for row in 3:
		for col in 2:
			var cell := Rect2i(512*col, 500*row, 512, [490,490,530][row])
			var crop := Rect2i(32 if not col else 0, 0, 480, [346,355,403][row])
			_plate(["Rest","Clasp","Push"][row], cell, crop, col == 0, false)
	_sheet(BASE+"Channel.png", Vector2(.04,.87))
	for col in 2:
		_plate("Channel", Rect2i(836*col,0,836,941), Rect2i(35 if not col else 101,70,700,660), col == 0, false)

func _shared() -> void:
	_sheet(FINGERS+"grasp/hand/bare/gauntlet.png", Vector2(.055,.91))
	_grid(Vector2i(627,627), ["Grasp Reach","Grasp Curl","Grasp Squeeze","Grasp Crush"],
		[Rect2i(25,0,530,500),Rect2i(80,40,480,438),Rect2i(111,62,455,405),Rect2i(118,103,450,356)])
	_sheet(FINGERS+"undertow/hand/turn.png", Vector2(.075,.91))
	_grid(Vector2i(701,561), ["Turn Back","Turn Edge","Turn Palm"],
		[Rect2i(60,0,405,325),Rect2i(44,0,423,325),Rect2i(53,0,395,324)])
	_sheet(FINGERS+"undertow/hand/palm.png", Vector2(.075,.91))
	_grid(Vector2i(701,561), ["Palm Open","Palm Curl","Palm Closing","Palm Closed"],
		[Rect2i(10,0,410,315),Rect2i(10,0,410,315),Rect2i(54,8,355,303),Rect2i(65,8,345,303)])

func _grid(size: Vector2i, names: Array, crops: Array) -> void:
	for i in names.size():
		_plate(names[i], Rect2i(Vector2i(i%2,i>>1)*size, size), crops[i], false, true)

func _array(r: Rect2i) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]

func _save(image: Image, file: String) -> void:
	if image.save_png(file) != OK:
		push_error("Cannot write "+file)
		failed = true

func _plate(title: String, cell: Rect2i, crop: Rect2i, left: bool, mirror: bool) -> void:
	if failed:
		return
	var side := "left" if left else "right"
	var num := entries.size()
	var id := "%02d-%s-%s" % [num+1, title.to_lower().replace(" ","-"), side]
	var file := "png/"+id+".png"
	var meta := {"id":id, "title":title, "side":side, "mirror":mirror, "source":path,
		"sha256":digest, "rect":_array(cell), "crop":_array(crop), "scale":MAG, "file":file}
	entries.append(meta)
	var tile := sheet.get_region(Rect2i(cell.position+crop.position, crop.size))
	# Just the coverage used by the hand shader over a uniform matte.
	for y in tile.get_height():
		for x in tile.get_width():
			var p := tile.get_pixel(x,y)
			var coverage := smoothstep(limits.x, limits.y, p.a)
			p.a = 1.
			tile.set_pixel(x,y, BG.lerp(p,coverage))
	tile.convert(Image.FORMAT_RGB8)
	_save(tile, OUT+"web/"+file.get_file())
	var slot := num + int(num >= 15)
	var origin := Vector2i(slot%4, slot>>2)*CARD
	var usable := CARD-Vector2i(4,4)
	var size := Vector2i(Vector2(crop.size) * minf(float(usable.x)/crop.size.x, float(usable.y)/crop.size.y))
	var small := tile.duplicate() as Image
	small.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	overview.fill_rect(Rect2i(origin+Vector2i(2,2),usable), BG)
	overview.blit_rect(small, Rect2i(Vector2i.ZERO,size),origin+((CARD-size)/Vector2i(2,2)))
	tile.resize(crop.size.x * MAG, crop.size.y * MAG, Image.INTERPOLATE_CUBIC)
	_save(tile, OUT+file)
