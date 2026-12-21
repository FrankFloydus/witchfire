extends "res://lab/hand_library/undertow_v2/register.gd"
## Register the two guard cels. The left reference is
## an opaque study on an aubergine matte. The right sheet has native alpha.
const OUT := ROOT+"ward/"
const SIZE := 627
const PAD := 16
const WRIST := Vector2(237,354)
const ART := [
	["approved-left.png","3cbd994525860b02c9530c42b83615682ced6c5223c5aa7e2fedc1b512a93867",Vector2(408,905),470],
	["pair.png","38a74cf439ab73736dd195d9d7b353b67f5bbb966baed8a251faba14832dcc89",Vector2(269,713),353]
]

# Select the exterior and the aperture under the hook by connected matte
# coverage. Leave the dark nail interiors and all painted RGB untouched.
func _coverage(image: Image) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var seen := PackedByteArray()
	seen.resize(w*h)
	var todo := PackedInt32Array([0,385*w+635])
	while not todo.is_empty():
		var i := todo[-1]
		todo.resize(todo.size()-1)
		if seen[i]: continue
		seen[i]=1
		var x := i%w
		@warning_ignore("integer_division")
		var y := i/w
		var c := image.get_pixel(x,y)
		var d := maxi(absi(c.r8-33),maxi(absi(c.g8-26),absi(c.b8-39)))
		if d>=14: continue
		c.a = smoothstep(5,14,d)
		image.set_pixel(x,y,c)
		if d>8: continue
		if x>0: todo.append(i-1)
		if x<w-1: todo.append(i+1)
		if y>0: todo.append(i-w)
		if y<h-1: todo.append(i+w)

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"poses.json")).frames
	var cell := ["ward_seal","ward",0,617,WRIST,WRIST,.66]
	for side in 2:
		var hand: String = Library.SIDES[side]
		var row: Array = ART[side]
		var raw: String = OUT+"source/"+row[0]
		var source: Dictionary = manifest.filter(func(f): return f.pose=="rest" and f.side==hand).front()
		if FileAccess.get_sha256(raw)!=row[1] or FileAccess.get_sha256(ROOT+source.file)!=source.sha256:
			push_error("Wrong Ward or Idle source for "+hand)
			quit(2)
			return
		var art := _load_png(raw)
		if side:
			art = art.get_region(Rect2i(768,0,768,1024))
		else:
			_coverage(art)
		# One uniform screen scale and translation, with no finger transforms.
		var scale := float(row[3])/art.get_width()
		var offset := Vector2i((WRIST-row[2]*scale).round())
		art.fix_alpha_edges()
		art.resize(row[3],roundi(art.get_height()*scale),Image.INTERPOLATE_LANCZOS)
		if side: offset.x=SIZE-art.get_width()-offset.x
		var sign := Image.create_empty(SIZE,617,false,Image.FORMAT_RGBA8)
		sign.blit_rect(art,Rect2i(Vector2i.ZERO,art.get_size()),offset)
		var rest := _load_png(ROOT+source.file)
		rest.resize(SIZE,601,Image.INTERPOLATE_LANCZOS)
		var base := Image.create_empty(SIZE,617,false,Image.FORMAT_RGBA8)
		base.blit_rect(rest,Rect2i(Vector2i.ZERO,rest.get_size()),Vector2i(0,PAD))
		# Transition only along the forearm, below the wrist.
		var result := _blend_wrist(base,sign,cell,side,Vector2(-55,0),true)
		# The shared compositor thresholds the feathered edges. Copy the
		# complete registered hand above the wrist with its original alpha.
		for y in 617:
			for x in SIZE:
				if _depth(x,y,cell,side)>=0:
					result.set_pixel(x,y,sign.get_pixel(x,y))
		var file := OUT+"ward_seal_"+hand+".png"
		if result.save_png(file)!=OK:
			quit(1)
			return
		var check := _load_png(file)
		for y in 617:
			for x in SIZE:
				var depth := _depth(x,y,cell,side)
				if depth<0 and depth > -55: continue
				var expected := sign if depth>=0 else base
				if expected.get_pixel(x,y)!=check.get_pixel(x,y): mismatches+=1
				if expected.get_pixel(x,y).a>.5: locked+=1
		print(hand," offset=",offset," sha256=",FileAccess.get_sha256(file))
	print("Protected hand and forearm pixels: ",locked,", mismatches: ",mismatches)
	quit(0 if mismatches==0 and locked>0 else 1)
