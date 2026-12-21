extends "res://lab/hand_library/corrections/register_turn.gd"
## Reuse the approved palm and forearm. The paired source supplies fingertips
## and the upper palm only. Extra headroom leaves the wrist pivot unchanged.
const OUT := ROOT + "invocation/"
const PAD := 48
const LOCK := 64
const SHEET := "fafe97f4bf9dbf28bb6bde7c41614cfa001ff6e711fd725445887d569a288e3a"

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or FileAccess.get_sha256(OUT+"source/spread_pair.png") != SHEET:
		quit(2)
		return
	var sheet := _load_png(OUT+"source/spread_pair.png")
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DEST+"turn.json"))
	var cell: Array = Library.CELLS.filter(func(c): return c[0] == "turn_palm").front().duplicate()
	cell[3] += PAD
	for side in 2:
		cell[4+side].y += PAD
	for side in 2:
		var name: String = Library.SIDES[side]
		var frame: Dictionary = list.frames.filter(func(it): return it.id == "turn_palm-"+name).front()
		if FileAccess.get_sha256(DEST+frame.file) != frame.sha256:
			push_error("Unrecognized Turn Palm master")
			quit(1)
			return
		var palm := _load_png(DEST+frame.file)
		var base := Image.create_empty(627,cell[3],false,Image.FORMAT_RGBA8)
		base.blit_rect(palm,Rect2i(Vector2i.ZERO,palm.get_size()),Vector2i(0,PAD))
		var tips := _place(sheet,cell,side,PAIRS.turn_palm)
		var combined := _blend_wrist(base,tips,cell,side,Vector2(LOCK,110),true)
		var file := OUT+"palm_spread_"+name+".png"
		if combined.save_png(file) != OK:
			quit(1)
			return
		var result := _load_png(file)
		var changes := _verify(base,result,cell,side)
		print(name," changed=",changes," locked=",locked," inconsistencies=",mismatches," bounds=",result.get_used_rect()," ",FileAccess.get_sha256(file))
		if changes < 1000 or mismatches or result.get_used_rect().position.y <= 1:
			quit(1)
			return
	quit(0)
