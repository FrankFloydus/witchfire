extends SceneTree
## Export the bare, painted pairs. Each source row keeps its own pose, UVs and rim.
## All points are local to one hand. X increases from its outer side towards the reticle.
const ROOT := "res://lab/hand_library/"
const OUT := "res://proof/hand_library/"
const SIDES := ["left", "right"]
const MASTER_SHA := "ca396e91e89722382638e8919cf96bb27db506ade2c0f717aeb519efa170471f"
# Name, sheet, top, height, left and right wrist centres, slope, wrist blend length.
# The dividing line crosses the wrist diagonally. Points beyond it toward the fingers are immutable.
const CELLS := [
	["rest", "rest", 0, 868, Vector2(343, 489), Vector2(343, 489), .66, 94],
	["clasp", "cast", 0, 615, Vector2(259, 354), Vector2(245, 379), .75, 68],
	["push", "cast", 627, 627, Vector2(253, 404), Vector2(249, 412), .74, 58],
	["channel", "channel", 0, 941, Vector2(237, 628), Vector2(237, 653), .62, 77],
	["grasp_reach", "grasp0", 0, 617, Vector2(208, 424), Vector2(208, 424), .72, 57],
	["grasp_curl", "grasp0", 627, 616, Vector2(206, 426), Vector2(206, 426), .73, 57],
	["grasp_squeeze", "grasp1", 0, 622, Vector2(211, 368), Vector2(211, 368), .68, 61],
	["grasp_crush", "grasp1", 627, 621, Vector2(205, 384), Vector2(205, 384), .68, 61],
	["turn_back", "turn0", 0, 623, Vector2(218, 323), Vector2(218, 323), .58, 60],
	["turn_edge", "turn0", 627, 627, Vector2(247, 318), Vector2(245, 318), .62, 59],
	["turn_palm", "turn1", 0, 610, Vector2(237, 294), Vector2(237, 294), .60, 58],
	["palm_open", "palm0", 0, 621, Vector2(229, 298), Vector2(229, 298), .63, 56],
	["palm_curl", "palm0", 627, 627, Vector2(222, 298), Vector2(226, 298), .63, 56],
	["palm_closing", "palm1", 0, 623, Vector2(239, 293), Vector2(239, 293), .57, 57],
	["palm_closed", "palm1", 627, 627, Vector2(244, 299), Vector2(244, 299), .57, 57],
]
var references: Dictionary = {}
var failed := false
var manifest: Array = []
var fixed := 0
var altered := 0

func _read(path: String) -> Image:
	var art := Image.new()
	if art.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Missing or invalid hand painting at "+path)
		failed = true
		return art
	art.convert(Image.FORMAT_RGBA8)
	return art

func _save(img: Image, file: String) -> void:
	if img.save_png(file) != OK:
		failed = true
		push_error("Cannot write "+file)

# Find the opaque cross-section of the forearm. The image is inward-facing on both sides.
func _span(art: Image, y: int) -> Vector2i:
	var left := 0
	var right := art.get_width()-1
	while left<right and art.get_pixel(left,y).a < .85:
		left+=1
	while right>left and art.get_pixel(right,y).a < .85:
		right-=1
	return Vector2i(left,right)

func _swatch(art: Image) -> Array:
	var result := []
	for side in 2:
		var w := art.get_width()/2
		var crop := art.get_region(Rect2i(side*w,0,w,art.get_height()))
		if side == 1:
			crop.flip_x()
		crop.resize(450,370,Image.INTERPOLATE_LANCZOS)
		var rows := PackedVector2Array()
		for y in crop.get_height():
			rows.append(_span(crop,y))
		result.append([crop,rows])
	return result

func _apply(original: Image, cel: Array, side: int, swatch: Array) -> Image:
	var copy := original.duplicate() as Image
	if side == 1:
		copy.flip_x()
	var donor: Image = swatch[0]
	var rows: PackedVector2Array = swatch[1]
	var wrist: Vector2 = cel[4+side]
	var arm := Vector2(-float(cel[6]),1.0).normalized()
	var fade: float = cel[7]
	var height := copy.get_height()
	for y in range(int(wrist.y - fade),height):
		var span := _span(copy,y)
		var width := span.y - span.x
		if width < 30:
			continue
		var v := clampf(inverse_lerp(wrist.y - fade*.65,height-1,y),0.,1.)
		var sy := roundi(v * (donor.get_height()-1))
		var band := rows[sy]
		for x in range(span.x,span.y+1):
			var distance := (Vector2(x,y)-wrist).dot(arm)
			if distance <= 0.:
				continue
			var px := copy.get_pixel(x,y)
			# Preserve both rim lights, edge coverage and the original inner shadow.
			var u := float(x-span.x)/width
			var mask := smoothstep(.035,.145,u)*(1.-smoothstep(.80,.98,u))
			mask *= smoothstep(0.,fade,distance)
			if mask < .001 or px.a < .5:
				continue
			var sx := roundi(lerpf(band.x,band.y,u))
			# Retain a trace of the original brushwork and subcutaneous color.
			var graded := px.lerp(donor.get_pixel(sx,sy),.80*mask)
			graded.a = px.a
			copy.set_pixel(x,y,graded)
	if side == 1:
		copy.flip_x()
	return copy

func _validate(raw: Image, art: Image, cel: Array, side: int) -> void:
	var wrist: Vector2 = cel[4+side]
	var arm := Vector2(-float(cel[6]),1.0).normalized()
	var diff := 0
	for y in art.get_height():
		for x in art.get_width():
			var p := raw.get_pixel(x,y)
			var q := art.get_pixel(x,y)
			var inward := x if side==0 else art.get_width()-1-x
			var locked := (Vector2(inward,y)-wrist).dot(arm) <= 0.
			if p.a != q.a or (locked and p != q):
				push_error("Changed silhouette or hand in %s %s at (%d,%d)"%[cel[0],SIDES[side],x,y])
				failed = true
				return
			if locked and p.a > .5:
				fixed += 1
			if p != q:
				diff += 1
	if diff < 3000:
		push_error("Missing arm patch on "+cel[0])
		failed = true
	altered += diff

func _view(art: Image, width: int, height: int) -> Image:
	var preview := art.duplicate() as Image
	# Match cutout coverage on a dark field. This only touches the proof.
	for y in preview.get_height():
		for x in preview.get_width():
			var p := preview.get_pixel(x,y)
			p.a = smoothstep(.10,.9,p.a)
			preview.set_pixel(x,y,p)
	var s := minf(float(width)/art.get_width(),float(height)/art.get_height())
	preview.resize(roundi(art.get_width()*s),roundi(art.get_height()*s),Image.INTERPOLATE_LANCZOS)
	return preview

func _draw(target: Image, art: Image, box: Rect2i, side: int) -> void:
	var pos := box.position + Vector2i((box.size.x-art.get_width())*side,box.size.y-art.get_height())
	target.blend_rect(art,Rect2i(Vector2i.ZERO,art.get_size()),pos)

func _board(w: int,h: int) -> Image:
	var board := Image.create_empty(w,h,false,Image.FORMAT_RGBA8)
	board.fill(Color("#201e28"))
	return board

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	if FileAccess.get_sha256(ROOT+"source/rest.png") != MASTER_SHA:
		push_error("Rest reference differs from the original painted pair.")
		quit(1)
		return
	for path in [OUT,ROOT+"poses",ROOT+"masters"]:
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))!=OK:
			quit(1)
			return
	var donor := _swatch(_read(ROOT+"source/forearms.png"))
	var overview := _board(1336,1192)
	overview.fill(Color("#100e15"))
	var before_after := _board(1208,1204)
	before_after.fill(Color("#100e15"))
	var short_run := "--sample" in OS.get_cmdline_user_args()
	for i in CELLS.size():
		if short_run and i not in [0,6,7]:
			continue
		var cel: Array = CELLS[i]
		var name: String = cel[0]
		var source := "source/%s.png"%cel[1]
		if not references.has(source):
			references[source] = _read(ROOT+source)
		var sheet: Image = references[source]
		var w := sheet.get_width()/2
		var h: int = cel[3]
		var tile := Vector2i(i%3*448,i/3*240)
		overview.fill_rect(Rect2i(tile,Vector2i(440,232)),Color("#201e28"))
		var pair := Image.create_empty(2*w,h,false,Image.FORMAT_RGBA8)
		for side in 2:
			var rect := Rect2i(side*w,cel[2],w,h)
			var raw := sheet.get_region(rect)
			var art := _apply(raw,cel,side,donor[side])
			var file: String = ("masters/" if i==0 else "poses/")+name+"_"+SIDES[side]+".png"
			_save(art,ROOT+file)
			_validate(raw,_read(ROOT+file),cel,side)
			manifest.append({"pose":name,"side":SIDES[side],"source":source,
				"rect":[rect.position.x,rect.position.y,w,h],"file":file,
				"sha256":FileAccess.get_sha256(ROOT+file)})
			pair.blit_rect(art,Rect2i(0,0,w,h),Vector2i(w*side,0))
			var brush := _view(art,220,207)
			_draw(overview,brush,Rect2i(tile+Vector2i(side*220,0),Vector2i(220,232)),side)
			if i in [0,6,7]:
				var slot := [0,6,7].find(i)
				for col in 2:
					var frame := Rect2i(col*608,slot*404,600,396)
					if side==0:
						before_after.fill_rect(frame,Color("#201e28"))
					var sample := _view(raw if col==0 else art,300,355)
					_draw(before_after,sample,Rect2i(frame.position+Vector2i(side*300,0),Vector2i(300,396)),side)
		if i == 0:
			_save(pair,ROOT+"masters/rest_pair.png")
		if i in [0,6,7,9,10]:
			var matte := _board(2*w,h)
			matte.blend_rect(pair,Rect2i(0,0,w*2,h),Vector2i.ZERO)
			_save(matte,OUT+name+".png")
	_save(before_after,OUT+"comparison.png")
	if not short_run and not failed:
		_save(overview,OUT+"overview.png")
		var file := FileAccess.open(ROOT+"poses.json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"version":"painted-forearms-v1","status":"forearm_treatment_accepted","integration":"study_only","frames":manifest},"\t")+"\n")
		file.close()
	print("%d hand sprites. %d protected visible pixels. %d forearm pixels updated. Failed %s."%[manifest.size(),fixed,altered,failed])
	quit(1 if failed else 0)
