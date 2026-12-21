extends "res://lab/hand_library/undertow_v2/register.gd"
## Rebuild only the four Bare Atelier corrections from the paired drawings.
## Each hand has one rigid placement and one uniform scale. The forearm
## and its cuff anchor stay on the original side of the wrist line.
const DEST := ROOT + "corrections/"
const PAIRS := {
	"turn_edge": ["edge_pair.png", Vector2(382, 515), .745, .155, 73],
	"turn_palm": ["palm_pair.png", Vector2(344, 474), .634, -.07, 58],
}

func _place(sheet: Image, cell: Array, side: int, config: Array) -> Image:
	var source := sheet.get_region(Rect2i(side * 887, 0, 887, 887))
	source.fix_alpha_edges()
	var w := roundi(887 * float(config[2]))
	source.resize(w, w, Image.INTERPOLATE_LANCZOS)
	var sprite := Image.create_empty(627, cell[3], false, Image.FORMAT_RGBA8)
	var pivot: Vector2 = cell[4 + side]
	var anchor: Vector2 = config[1]
	var angle: float = config[3]
	if side == 1:
		anchor.x = 886 - anchor.x
		pivot.x = 626 - pivot.x
		angle *= -1.
	var registration := Transform2D(-angle, (anchor + Vector2(.5,.5)) * (w / 887.) - Vector2(.5,.5))
	for y in sprite.get_height():
		for x in sprite.get_width():
			if _depth(x,y,cell,side) <= 0.:
				continue
			var q := registration * (Vector2(x,y) - pivot)
			var u := floori(q.x)
			var v := floori(q.y)
			if u < 0 or v < 0 or u >= w - 1 or v >= w - 1:
				continue
			var a := source.get_pixel(u,v).lerp(source.get_pixel(u+1,v),q.x-u)
			var b := source.get_pixel(u,v+1).lerp(source.get_pixel(u+1,v+1),q.x-u)
			var color := a.lerp(b, q.y - v)
			if color.a > .1:
				sprite.set_pixel(x,y,color)
	return sprite

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or FileAccess.get_sha256(ROOT+"source/rest.png") != Library.MASTER_SHA:
		quit(2)
		return
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE+"revision.json"))
	for cell: Array in Library.CELLS:
		var pose: String = cell[0]
		if not PAIRS.has(pose):
			continue
		var config: Array = PAIRS[pose]
		var sheet := _load_png(DEST+config[0])
		if sheet.get_size() != Vector2i(1774,887):
			push_error("Unexpected dimensions for "+pose)
			quit(1)
			return
		for side in 2:
			var id: String = pose+"-"+Library.SIDES[side]
			var frame: Dictionary = before.frames.filter(func(it): return it.id == id).front()
			var original: String = ROOT+frame.file
			if FileAccess.get_sha256(original) != frame.sha256:
				push_error("Unknown wrist source "+id)
				quit(1)
				return
			var base := _load_png(original)
			var art := _place(sheet,cell,side,config)
			var out := _blend_wrist(base,art,cell,side,Vector2(1,config[4]),true)
			var file := id.replace("-","_")+".png"
			if out.save_png(DEST+file) != OK:
				quit(1)
				return
			var saved := _load_png(DEST+file)
			var changed := 0
			for y in saved.get_height():
				for x in saved.get_width():
					var equal := saved.get_pixel(x,y) == base.get_pixel(x,y)
					if _depth(x,y,cell,side) <= 1:
						if not equal:
							mismatches += 1
						if saved.get_pixel(x,y).a > .5:
							locked += 1
					elif not equal:
						changed += 1
			if changed < 400:
				quit(1)
				return
			print(id, "   ", saved.get_used_rect(), "   ", FileAccess.get_sha256(DEST+file))
	print("Protected forearm pixels: ", locked, ", mismatches: ", mismatches)
	quit(0 if mismatches==0 and locked>0 else 1)
