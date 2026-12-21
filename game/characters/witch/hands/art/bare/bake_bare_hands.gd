extends SceneTree
## Offline bake for the dorsal hand sprites. Run from the project root using
## godot --headless --path . --script res://game/characters/witch/hands/art/bare/bake_bare_hands.gd -- --test-no-mouse-capture
## The Atelier originals stay available for fitting and reference.
const OUT := "res://game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_%s"
const ORIGINAL := "res://game/characters/witch/hands/art/TEX_LegacyHand_Art_%s"
const RING := "res://lab/ring/art/"

# Rest, Clasp, Push and Channel. The two sides of each pose are measured
# inward from the outer sheet edge. Finger seats use native texture pixels.
# These follow lab/ring/middle.gdshaderinc, including the extra Push bands.
const SEATS := [
	[Vector4(304,101,47,40), Vector4(339,124,37,52), Vector4(356,204,30,36)],
	[Vector4(304,101,47,40), Vector4(350,143,37,44), Vector4(335,221,30,36)],
	[Vector4(306,83,39,37), Vector4(354,117,37,38), Vector4(382,226,27,35)],
	[Vector4(297,98,39,37), Vector4(348,151,37,38), Vector4(350,266,27,35)],
	[Vector4(179,181,38,32), Vector4(225,140,35,30), Vector4(277,129,39,37),
		Vector4(335,165,36,34), Vector4(381,276,30,37)],
	[Vector4(164,149,38,32), Vector4(225,135,35,30), Vector4(276,139,39,37),
		Vector4(320,171,36,34), Vector4(349,282,30,37)],
	[Vector4(349,291,67,66), Vector4(450,502,53,64)],
	[Vector4(376,314,67,66), Vector4(467,546,53,64)]
]
const WRISTS := [
	Vector2(175,275), Vector2(175,275), Vector2(175,268), Vector2(179,279),
	Vector2(175,316), Vector2(169,332), Vector2(130,364), Vector2(127,381)
]

# Dorsal ink. Each span is a pair of endpoints and a radius in absolute
# sheet pixels. The right Rest index star is already inside its finger seat.
const INK := [
	# Rest, left then right
	[Vector2(273,145), Vector2(265,162), 6.],
	[Vector2(260,162), Vector2(256,172), 5.],
	[Vector2(265,172), Vector2(271,170), 12.],
	[Vector2(284,167), Vector2(290,167), 10.],
	[Vector2(249,186), Vector2(265,190), 8.],
	[Vector2(258,197), Vector2(266,194), 5.],
	[Vector2(278,196), Vector2(283,191), 5.],
	[Vector2(251,191), Vector2(233,221), 6.],
	[Vector2(757,181), Vector2(768,188), 9.],
	[Vector2(780,159), Vector2(796,187), 8.],
	[Vector2(780,190), Vector2(800,188), 13.],
	[Vector2(799,198), Vector2(823,234), 5.],
	# Clasp
	[Vector2(252,650), Vector2(254,652), 4.],
	[Vector2(281,637), Vector2(272,659), 7.],
	[Vector2(265,667), Vector2(276,668), 14.],
	[Vector2(246,681), Vector2(273,689), 10.],
	[Vector2(261,685), Vector2(237,718), 6.],
	[Vector2(304,691), Vector2(298,701), 7.],
	[Vector2(740,700), Vector2(751,714), 7.],
	[Vector2(760,658), Vector2(772,678), 7.],
	[Vector2(766,687), Vector2(783,685), 14.],
	[Vector2(772,709), Vector2(788,709), 11.],
	[Vector2(788,706), Vector2(801,700), 10.],
	[Vector2(801,684), Vector2(805,693), 5.],
	[Vector2(791,708), Vector2(814,738), 6.],
	# Push
	[Vector2(266,1189), Vector2(258,1214), 8.],
	[Vector2(251,1221), Vector2(263,1223), 15.],
	[Vector2(213,1221), Vector2(213,1231), 6.],
	[Vector2(236,1231), Vector2(237,1243), 10.],
	[Vector2(248,1245), Vector2(267,1244), 12.],
	[Vector2(246,1246), Vector2(230,1276), 7.],
	[Vector2(301,1244), Vector2(292,1259), 7.],
	[Vector2(741,1250), Vector2(751,1264), 7.],
	[Vector2(775,1192), Vector2(787,1219), 8.],
	[Vector2(779,1227), Vector2(796,1226), 16.],
	[Vector2(784,1251), Vector2(802,1251), 12.],
	[Vector2(802,1245), Vector2(813,1244), 11.],
	[Vector2(819,1221), Vector2(824,1231), 5.],
	[Vector2(806,1252), Vector2(826,1289), 7.]
]
const CHANNEL_INK := [
	[Vector2(302,392), Vector2(287,425), 14.],
	[Vector2(276,454), Vector2(290,456), 28.],
	[Vector2(242,471), Vector2(235,486), 10.],
	[Vector2(312,483), Vector2(303,499), 12.],
	[Vector2(263,493), Vector2(261,506), 20.],
	[Vector2(260,506), Vector2(233,549), 9.],
	[Vector2(1357,424), Vector2(1374,453), 16.],
	[Vector2(1366,480), Vector2(1390,474), 30.],
	[Vector2(1341,507), Vector2(1353,521), 13.],
	[Vector2(1426,490), Vector2(1436,505), 10.],
	[Vector2(1401,511), Vector2(1414,524), 18.],
	[Vector2(1413,523), Vector2(1443,570), 8.]
]

func _initialize() -> void:
	var ok := _bake("hands", "fabric", Vector2i(1024,1536))
	if ok:
		ok = _bake("channel", "fabric-channel", Vector2i(1672,941))
	quit(0 if ok else 1)

func _sheet(path: String) -> Image:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path+".png")) != OK:
		push_error("Missing or invalid sheet " + path)
	return image

func _masks(size: Vector2i) -> Image:
	var mask := Image.create(size.x, size.y, false, Image.FORMAT_RG8)
	var ratio := size.x / 1024.
	for slot in (range(6,8) if ratio > 1. else range(6)):
		var offset := Vector2(size.x if slot%2 else 0., 0. if ratio > 1. else floorf(slot*.5)*500.)
		var mirror := Vector2(-1. if slot%2 else 1., 1.)
		for seat: Vector4 in SEATS[slot]:
			var center := offset + Vector2(seat.x,seat.y) * mirror
			var radius := Vector2(seat.z,seat.w)
			for y in range(int(center.y-radius.y),int(center.y+radius.y)):
				for x in range(int(center.x-radius.x),int(center.x+radius.x)):
					var p := (Vector2(x+.5,y+.5)-center)/radius
					var weight := 1.-smoothstep(.84,1.,p.length())
					mask.set_pixel(x,y,Color(maxf(mask.get_pixel(x,y).r, weight),0.,0.))
		# Use the cloth coordinates of the wardrobe, extending through the
		# two tapered tips of the bracelet. Leave the dorsal marks untouched.
		var wrist: Vector2 = offset + WRISTS[slot]*mirror*ratio
		var radius_px := ceili(175.*ratio)
		for y in range(maxi(0,wrist.y-radius_px),mini(size.y,wrist.y+radius_px)):
			for x in range(maxi(0,wrist.x-radius_px),mini(size.x,wrist.x+radius_px)):
				var p := (Vector2(x+.5,y+.5)-wrist)*mirror/ratio
				var d := Vector2(p.dot(Vector2(.78,.626)),p.dot(Vector2(-.626,.78)))-Vector2(16,13)
				var extent := Vector2(146.,145. if d.y > 0. else 93.)
				var weight := 1.-smoothstep(.84,1.,(d/extent).length())
				if weight > 0.:
					mask.set_pixel(x,y,Color(0.,weight,0.))
	return mask

func _height(image: Image, x: int, y: int) -> float:
	var p := image.get_pixel(x,y)
	return p.a*(.46+.54*p.get_luminance())

func _slope(image: Image, x: int, y: int) -> Vector2:
	return Vector2(_height(image,x-1,y)-_height(image,x+1,y),
		_height(image,x,y+1)-_height(image,x,y-1))

func _relief(sheet: Image, relief: Image, fingers: Image, mask: Image) -> void:
	# Rebuild the slopes of exposed skin and cloth from the new colors and
	# silhouette. No ink, bracelet normals or baked metal highlights underneath.
	var size := relief.get_size()
	mask.resize(size.x,size.y,Image.INTERPOLATE_BILINEAR)
	var fine: Image = sheet.duplicate()
	fine.resize(size.x,size.y,Image.INTERPOLATE_BILINEAR)
	var broad: Image = fine.duplicate()
	for i in 3:
		broad.resize(broad.get_width()/2,broad.get_height()/2,Image.INTERPOLATE_BILINEAR)
	broad.resize(size.x,size.y,Image.INTERPOLATE_CUBIC)
	for y in range(1,size.y-1):
		for x in range(1,size.x-1):
			var w := mask.get_pixel(x,y)
			if w.r > 0.:
				relief.set_pixel(x,y,relief.get_pixel(x,y).lerp(fingers.get_pixel(x,y),w.r))
			elif w.g > 0.:
				var p := fine.get_pixel(x,y)
				var slope := _slope(fine,x,y)*1.6 + _slope(broad,x,y)*6.
				var n := Vector3(slope.x,slope.y,1.).normalized()
				var value := Color(.5+.5*n.x,.5+.5*n.y,.75+.23*p.b)
				if p.a < .05:
					value = Color(.502,.502,1.)
				relief.set_pixel(x,y,relief.get_pixel(x,y).lerp(value,w.g))

func _clear_ink(sheet: Image, skin: Image, channel: bool) -> Image:
	var mask := Image.create(sheet.get_width(),sheet.get_height(),false,Image.FORMAT_RG8)
	var feather := 8. if channel else 5.
	for span in (CHANNEL_INK if channel else INK):
		var a: Vector2 = span[0]
		var b: Vector2 = span[1]
		var r: float = span[2]
		var area := Rect2i(Rect2(a,Vector2.ZERO).expand(b).grow(r+feather))
		for y in range(area.position.y,area.end.y):
			for x in range(area.position.x,area.end.x):
				var p := Vector2(x+.5,y+.5)
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
				var w := 1.-smoothstep(r,r+feather,d)
				if w > mask.get_pixel(x,y).g:
					mask.set_pixel(x,y,Color(0.,w,0.))
	for y in sheet.get_height():
		for x in sheet.get_width():
			var w := mask.get_pixel(x,y).g
			if w > 0.:
				var original := sheet.get_pixel(x,y)
				var clean := skin.get_pixel(x,y)
				clean.a = original.a
				sheet.set_pixel(x,y,original.lerp(clean,w))
	return mask

func _bake(name: String, wrist_name: String, size: Vector2i) -> bool:
	var source := ORIGINAL % name.to_pascal_case()
	var target := OUT % name.to_pascal_case()
	var sheet := _sheet(source)
	var fingers := _sheet(RING+name)
	var wrists := _sheet(RING+wrist_name)
	var skin := _sheet(RING+("skin-channel" if name=="channel" else "skin"))
	var relief := _sheet(source+"Relief")
	var detail := _sheet(RING+name+"-relief")
	for art in [sheet,fingers,wrists,skin,relief,detail]:
		var expected := Vector2i(ceil(size.x*.5),ceil(size.y*.5)) if art in [relief,detail] else size
		if art.get_size()!=expected or art.get_format()!=Image.FORMAT_RGBA8:
			push_error("Wrong format or registration for "+name)
			return false
	var mask := _masks(size)
	for y in size.y:
		for x in size.x:
			var w := mask.get_pixel(x,y)
			if w.r > 0.:
				sheet.set_pixel(x,y,sheet.get_pixel(x,y).lerp(fingers.get_pixel(x,y),w.r))
			elif w.g > 0.:
				var cloth := wrists.get_pixel(x,y)
				cloth.a = smoothstep(.64,.95,cloth.a)
				sheet.set_pixel(x,y,sheet.get_pixel(x,y).lerp(cloth,w.g))
	_relief(sheet,relief,detail,mask)
	# A second pass keeps the broad height filter from changing wrist or
	# finger normals outside the ink mask.
	var ink := _clear_ink(sheet,skin,name=="channel")
	_relief(sheet,relief,detail,ink)
	if sheet.save_png(target+".png") != OK or relief.save_png(target+"Relief.png") != OK:
		push_error("Could not save bare "+name)
		return false
	print("Bare ",name," color ",size," relief ",relief.get_size())
	return true
