extends "res://lab/hand_library/undertow_v2/register.gd"
## Two contact poses registered to Bare Rest, each with a matching release.
## The lower wrist and cuff use the exact same downsampled master on both rows.
const OUT := ROOT + "snap/"
const SHEET := "b95055a71c81cef52456f2484bd0859fe6c58193def7b455ef6160da59bf54fd"
const SIZE := 627
const SCALE := 527.0 / SIZE
const PAD := 16
const PIVOT := Vector2(237,338+PAD)
const ANCHORS := [Vector2(260,420),Vector2(259,420)]
const NAMES := ["snap_press","snap_strike"]

# Silhouettes in native pixels measured inwards from the outside of each cell.
# Both sides sample their own art. The second row of snap.png is retired.
const WEB := "bcbf28eb7f9ed7379a803bfbb7550a9752331d47bb68d6b8607689d4b44651b3"
const RELEASE := -12.0
const HINGE := [Vector2(356,245), Vector2(359,248)]
# x along the thumb, y at its contact with the folded fingers.
const UPPER := [
	[Vector2(340,225),Vector2(350,225),Vector2(358,221),Vector2(370,214),Vector2(382,199),Vector2(393,186),Vector2(402,179),Vector2(411,174),Vector2(421,173),Vector2(434,172),Vector2(445,175),Vector2(452,175),Vector2(457,174),Vector2(465,174),Vector2(478,173)],
	[Vector2(340,238),Vector2(356,237),Vector2(363,233),Vector2(370,226),Vector2(378,215),Vector2(389,196),Vector2(398,184),Vector2(407,177),Vector2(416,173),Vector2(425,172),Vector2(433,171),Vector2(441,172),Vector2(448,175),Vector2(455,175),Vector2(464,174),Vector2(478,174)]
]
const LOWER := [
	[Vector2(350,289),Vector2(359,279),Vector2(375,259),Vector2(385,250),Vector2(397,239),Vector2(406,237)],
	[Vector2(350,310),Vector2(367,288),Vector2(379,270),Vector2(389,256),Vector2(400,244),Vector2(406,242)]
]
# y down the extended index, x at its inner edge.
const INSIDE := [
	[Vector2(110,394),Vector2(116,385),Vector2(122,377),Vector2(130,372),Vector2(141,368),Vector2(151,362),Vector2(165,352),Vector2(176,344),Vector2(190,340)],
	[Vector2(110,395),Vector2(116,386),Vector2(123,377),Vector2(130,373),Vector2(141,370),Vector2(154,364),Vector2(165,357),Vector2(178,348),Vector2(190,346)]
]

func _profile(points: Array, t: float) -> float:
	for i in range(1,points.size()):
		var p: Vector2 = points[i-1]
		var q: Vector2 = points[i]
		if t <= q.x:
			return lerpf(p.y,q.y,clampf((t-p.x)/(q.x-p.x),0,1))
	return points.back().y

func _column(side: int, x: int) -> int:
	return SIZE-1-x if side else x

func _sample(image: Image, p: Vector2) -> Color:
	var i := floori(p.x)
	var j := floori(p.y)
	return image.get_pixel(i,j).lerp(image.get_pixel(i+1,j),p.x-i).lerp(
		image.get_pixel(i,j+1).lerp(image.get_pixel(i+1,j+1),p.x-i),p.y-j)

# The visible knuckle belongs to the middle finger from Press. The joint
# turns behind the extended index and comes to rest behind the thumb.
const CONTACT := [Vector2(401,135), Vector2(401,135)]
const FOLDED := [Vector2(359,190), Vector2(362,194)]
const CURL := 35.0

func _middle(press: Image, side: int, x: int, y: int) -> Color:
	if x<331 or x>395 or y<157 or y>231: return Color.TRANSPARENT
	var p: Vector2 = (Vector2(x,y)-FOLDED[side]).rotated(deg_to_rad(-CURL))+CONTACT[side]
	var finger := _sample(press, Vector2((SIZE-1)-p.x if side else p.x, p.y))
	# Keep the rest of the palm out of this layer.
	finger.a *= smoothstep(371,379,p.x)*smoothstep(168+4*side,170+4*side,y)*(1.0-smoothstep(156,162,p.y))
	finger.a *= 1.0-smoothstep(386,394,x)
	# The palm behind the fold is in deep shadow, with no second lit joint.
	var palm := press.get_pixel(_column(side,x),y).darkened(0.65)
	palm.a *= smoothstep(190,201,y)*(1.0-smoothstep(366,379,x))
	return palm.blend(finger.darkened(0.13))

func _strike(press: Image, release: Image, side: int) -> Image:
	var result := press.duplicate() as Image
	var pivot: Vector2 = HINGE[side]
	var web := release.get_region(Rect2i(side*887,0,887,887))
	web.fix_alpha_edges()
	web.resize(589,589,Image.INTERPOLATE_LANCZOS)
	var origin := Vector2i(16,10) if side else Vector2i(10,3)
	# Carry the original pad, joint and nail in one rigid local transform.
	var thumb := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for x in range(315,490):
		var top := _profile(UPPER[side],x)
		var bottom := _profile(LOWER[side],x)
		for y in range(160,311):
			var color := press.get_pixel(_column(side,x),y)
			color.a *= smoothstep(top-1.1,top+0.9,y)
			if x<=405: color.a *= 1.0-smoothstep(bottom-1.0,bottom+1.0,y)
			thumb.set_pixel(x,y,color)
	thumb.fix_alpha_edges()
	for y in range(110,300):
		var edge := _profile(INSIDE[side],y)
		for x in range(315,490):
			var column := _column(side,x)
			var base := press.get_pixel(column,y)
			# Only the small web which was hidden under the middle finger is new.
			var open := smoothstep(edge-1.1,edge+0.8,x)
			var reveal := smoothstep(143,177,y)
			open = lerpf(open,smoothstep(316,333,x),reveal)
			# The far curled fingers only peek out below the thumb.
			var fold := smoothstep(218+side*10,226+side*10,y)
			var seam := 393.5+(y-239)*0.84
			if side: seam = 395.0+absf(y-243)*0.57
			var lower := 1.0-smoothstep(seam-0.8,seam+0.8,x)
			var shadow := fold*lower*smoothstep(378,397,x)*(1.0-smoothstep(230+side*10,242+side*10,y))
			if shadow>0: base = base.darkened(0.45*shadow)
			open *= 1.0-fold*maxf(lower,smoothstep(239+side*10,241+side*10,y))
			if open>0:
				var patch := Color.TRANSPARENT
				if y>143 and x<385 and y<242:
					var u := x-origin.x
					patch = web.get_pixel(588-u if side else u,y-origin.y)
					patch.a *= reveal*(1.0-smoothstep(366,384,x))
				# Interpolate coverage separately to keep zero-alpha RGB off the ink.
				var a := lerpf(base.a,patch.a,open)
				base = base.lerp(patch,open*patch.a/a) if a>0 else Color.TRANSPARENT
				base.a = a
			var folded := _middle(press,side,x,y)
			if folded.a>0: base = folded.blend(base)
			var q := (Vector2(x,y)-pivot).rotated(deg_to_rad(-RELEASE))+pivot
			var moving := _sample(thumb,q)
			moving.a *= smoothstep(320,358,q.x)*(1.0-smoothstep(270,295,y))
			if moving.a>0: base = base.blend(moving)
			result.set_pixel(column,y,base)
	return result

func _initialize() -> void:
	var raw := OUT+"source/snap.png"
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or FileAccess.get_sha256(raw)!=SHEET:
		quit(2)
		return
	if FileAccess.get_sha256(OUT+"source/release.png")!=WEB:
		quit(2)
		return
	var release := _load_png(OUT+"source/release.png")
	var sheet := _load_png(raw)
	var cell := ["snap","snap",0,601+PAD,PIVOT,PIVOT,.66]
	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"poses.json")).frames
	for side in 2:
		var hand: String = Library.SIDES[side]
		var source: Dictionary = manifest.filter(func(f): return f.pose=="rest" and f.side==hand).front()
		if FileAccess.get_sha256(ROOT+source.file)!=source.sha256:
			push_error("Bare Rest master changed")
			quit(1)
			return
		var rest := _load_png(ROOT+source.file)
		rest.resize(SIZE,601,Image.INTERPOLATE_LANCZOS)
		var base := Image.create_empty(SIZE,601+PAD,false,Image.FORMAT_RGBA8)
		base.blit_rect(rest,Rect2i(Vector2i.ZERO,rest.get_size()),Vector2i(0,PAD))
		var crop := sheet.get_region(Rect2i(side*SIZE,0,SIZE,SIZE))
		crop.fix_alpha_edges()
		crop.resize(527,527,Image.INTERPOLATE_LANCZOS)
		var tips := Image.create_empty(SIZE,601+PAD,false,Image.FORMAT_RGBA8)
		var offset := Vector2i((PIVOT - ANCHORS[side]*SCALE).round())
		if side: offset.x = SIZE-crop.get_width()-offset.x
		tips.blit_rect(crop,Rect2i(Vector2i.ZERO,crop.get_size()),offset)
		var press := _blend_wrist(base,tips,cell,side,Vector2(1,74),true)
		for row in 2:
			var result := _strike(press,release,side) if row else press
			var file: String = OUT+NAMES[row]+"_"+hand+".png"
			if result.save_png(file)!=OK:
				quit(1)
				return
			var check := _load_png(file)
			for y in check.get_height():
				for x in SIZE:
					if _depth(x,y,cell,side)<=1:
						if check.get_pixel(x,y)!=base.get_pixel(x,y): mismatches+=1
						if base.get_pixel(x,y).a>.5: locked+=1
			print(file," ",offset," ",check.get_used_rect()," ",FileAccess.get_sha256(file))
	print("Protected forearm pixels: ",locked,", mismatches: ",mismatches)
	quit(0 if mismatches==0 and locked>0 else 1)
