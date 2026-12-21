extends SceneTree
## Offline registration of the two ImageGen variations on the original Rest UVs.
## Run with --headless --path . --script res://lab/robes/register.gd
const HERE := "res://lab/robes/"
const SOURCE := "res://game/characters/witch/hands/art/"
const Fit := preload("res://lab/robes/fit.gd")
const REST := Fit.REST
const ARM := Fit.ARM
const WRIST := Fit.WRIST
const SLOTS := Fit.SLOTS
const METAL := [
	Vector2(143,320),Vector2(146,302),Vector2(145,289),Vector2(150,274),
	Vector2(146,267),Vector2(158,255),Vector2(165,243),Vector2(164,229),
	Vector2(178,224),Vector2(190,230),Vector2(208,230),Vector2(221,235),
	Vector2(230,241),Vector2(241,251),Vector2(249,263),Vector2(257,282),
	Vector2(259,295),Vector2(248,313),Vector2(246,322),Vector2(249,341),
	Vector2(239,331),Vector2(228,314),Vector2(216,302),Vector2(204,297),
	Vector2(196,296),Vector2(177,303),Vector2(157,311)
]

func _read(path: String) -> Image:
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path+".png")) != OK:
		push_error(path)
	return img

func _variation(name: String) -> Image:
	var img := _read(HERE+"source/"+name)
	img.resize(REST.size.x,REST.size.y,Image.INTERPOLATE_LANCZOS)
	img.fix_alpha_edges()
	return img

func _height(src: Image, x: int, y: int) -> float:
	var p := src.get_pixel(x,y)
	return p.a*(.46+.54*p.get_luminance())

func _slope(src: Image, x: int, y: int) -> Vector2:
	return Vector2(_height(src,x-1,y)-_height(src,x+1,y),_height(src,x,y+1)-_height(src,x,y-1))

func _relief(sheet: Image, old: Image, weights: Image) -> Image:
	var out: Image = old.duplicate()
	var size := old.get_size()
	var fine: Image = sheet.duplicate()
	fine.resize(size.x,size.y,Image.INTERPOLATE_BILINEAR)
	weights.resize(size.x,size.y,Image.INTERPOLATE_BILINEAR)
	var broad: Image = fine.duplicate()
	broad.resize(size.x/8,size.y/8,Image.INTERPOLATE_LANCZOS)
	broad.resize(size.x,size.y,Image.INTERPOLATE_CUBIC)
	for y in range(1,size.y-1):
		for x in range(1,size.x-1):
			var amount := weights.get_pixel(x,y).r
			if amount <= 0.:
				continue
			var slope := _slope(fine,x,y)*1.6 + _slope(broad,x,y)*6.
			var n := Vector3(slope.x,slope.y,1.).normalized()
			var p := fine.get_pixel(x,y)
			var value := Color(.5+.5*n.x,.5+.5*n.y,.75+.23*p.b) if p.a>.05 else Color(.502,.502,1.)
			out.set_pixel(x,y,old.get_pixel(x,y).lerp(value,amount))
	return out

func _write(asset: Image, name: String) -> void:
	if asset.save_png(HERE+"art/"+name+".png") != OK:
		push_error("Could not register "+name)
		quit(1)

# Native Rest pixels. The three paintings share the same wrist. The two
# contours follow the top stitch of each sleeve, leaving a soft contact edge.
const VIOLET_HEM := [
	Vector2(0,292),Vector2(103,283),Vector2(132,283),Vector2(151,285),
	Vector2(174,282),Vector2(184,294),Vector2(196,291),Vector2(207,284),
	Vector2(214,284),Vector2(215,301),Vector2(229,310),Vector2(236,316),
	Vector2(255,313),Vector2(320,313)
]
const CRIMSON_HEM := [
	Vector2(0,277),Vector2(152,277),Vector2(157,279),Vector2(163,289),
	Vector2(165,301),Vector2(180,295),Vector2(199,287),Vector2(208,282),
	Vector2(210,297),Vector2(213,316),Vector2(224,311),Vector2(232,310),
	Vector2(239,312),Vector2(243,313),Vector2(256,308),Vector2(320,308)
]

func _seam(line: Array, x: int) -> float:
	for i in range(1,line.size()):
		var end: Vector2 = line[i]
		if x <= end.x:
			var start: Vector2 = line[i-1]
			return remap(x,start.x,end.x,start.y,end.y)
	return INF

func _register_wrist(ink: Image, weights: Image, clean: Image, naked: Image) -> void:
	# Common landmarks on the green edge and thumb pad are offset by 6 px
	# in the bare source. Align its arm below the heel of the stock palm.
	for y in range(ARM.position.y,ARM.end.y):
		var dy := roundi(6.*(1.-smoothstep(324.,465.,y)))
		var mix_arm := smoothstep(239.,273.,y)
		for x in range(ARM.position.x,ARM.end.x):
			# Below the thumb pad replace the whole old silhouette, including
			# loose purple threads beyond the outer edge of the bare arm.
			var coverage := smoothstep(200.,212.,y)*(1.-smoothstep(266.,275.,x)*(1.-smoothstep(284.,301.,y)))
			if coverage<=0.:
				continue
			var skin := naked.get_pixel(x+6,y+dy)
			skin.a = smoothstep(.44,.94,skin.a)
			# Preserve the thumb pad silhouette above the wrist and cut over
			# to the forearm only below it, where both paintings are solid.
			var arm_weight := mix_arm*(1.-smoothstep(234.,272.,x)*(1.-smoothstep(276.,293.,y)))
			var p := clean.get_pixel(x,y).lerp(skin,arm_weight)
			ink.set_pixel(x,y,ink.get_pixel(x,y).lerp(p,coverage))
			weights.set_pixel(x,y,Color(coverage,0,0))

func _sleeve(ink: Image, weights: Image, cloth: Image, crimson: bool, stock: Image) -> void:
	var line := CRIMSON_HEM if crimson else VIOLET_HEM
	for x in range(ARM.position.x,ARM.end.x):
		var edge := _seam(line,x)
		for y in range(floori(edge)-2,ARM.end.y):
			var mix_cloth := smoothstep(edge-2.,edge+1.,y)
			var fabric: Color
			var fit := smoothstep(213.,242.,x)*(1.-smoothstep(324.,370.,y))
			if crimson:
				var dy := roundi(7.*(1.-smoothstep(342.,471.,y)))
				fabric = cloth.get_pixel(x+2+roundi(5.*fit),y+dy)
				fabric.a = smoothstep(.44,.94,fabric.a)
			else:
				if not WRIST.has_point(Vector2i(x,y)):
					continue
				# Align the ragged hem before fading into the painted outer fold.
				var native := smoothstep(97.,118.,x)*(1.-smoothstep(341.,365.,y))
				var dy := roundi(7.*(1.-smoothstep(120.,148.,x))*(1.-smoothstep(307.,331.,y)))
				fabric = stock.get_pixel(x,y).lerp(cloth.get_pixel(x+roundi(8.*fit),y+dy),native)
			ink.set_pixel(x,y,ink.get_pixel(x,y).lerp(fabric,mix_cloth))
			var amount := maxf(weights.get_pixel(x,y).r,mix_cloth)
			weights.set_pixel(x,y,Color(amount,0,0))

func _initialize() -> void:
	var naked := _variation("forearm")
	var cloth := _variation("vespers")
	var master := _read(SOURCE+"TEX_LegacyHand_Art_Hands").get_region(REST)
	var relief := _read(SOURCE+"TEX_LegacyHand_Art_HandsRelief").get_region(Rect2i(REST.position,REST.size/2))
	var clean := _read(SOURCE+"bare/TEX_LegacyHand_Bare_Hands")
	var clean_detail := _read(SOURCE+"bare/TEX_LegacyHand_Bare_HandsRelief")
	var trace := PackedVector2Array(METAL)
	var silver := master.get_region(WRIST)
	var metal_detail := relief.get_region(Fit.scaled(WRIST,2))
	var coverage_map := Image.create_empty(WRIST.size.x,WRIST.size.y,false,Image.FORMAT_RGBA8)
	for y in WRIST.size.y:
		for x in WRIST.size.x:
			var a := 0.
			for dx in [.25,.75]:
				for dy in [.25,.75]:
					if Geometry2D.is_point_in_polygon(Vector2(WRIST.position)+Vector2(x+dx,y+dy),trace):
						a += .25
			var metal := silver.get_pixel(x,y)
			metal.a *= a
			if a==0. and y>6 and x>12 and x<WRIST.size.x-12:
				# Soft edge under the silver lip, registered on the wrist.
				var shade := coverage_map.get_pixel(x,y-3).a
				metal = Color(.046,.016,.06,.36*shade)
			silver.set_pixel(x,y,metal)
			coverage_map.set_pixel(x,y,Color(1.,1.,1.,a))
	silver.fix_alpha_edges()
	coverage_map.resize(metal_detail.get_width(),metal_detail.get_height(),Image.INTERPOLATE_BILINEAR)
	for y in metal_detail.get_height():
		for x in metal_detail.get_width():
			var metal := metal_detail.get_pixel(x,y)
			metal.a = coverage_map.get_pixel(x,y).a
			metal_detail.set_pixel(x,y,metal)
	_write(silver,"silver")
	_write(metal_detail,"silver_relief")
	# Preserve the original palm, tattoo, fingertips and lighting at native size.
	# Each variant contributes only its wrist pixels, never its generated fingers.
	for region: Rect2i in SLOTS:
		master.blit_rect(clean,region,region.position)
		relief.blit_rect(clean_detail,Rect2i(region.position/2,region.size/2),region.position/2)
	var wrist := master.duplicate()
	var base_weights := Image.create_empty(REST.size.x,REST.size.y,false,Image.FORMAT_L8)
	_register_wrist(wrist,base_weights,clean,naked)
	for name in ["skin","ragged","vespers"]:
		var ink: Image = wrist.duplicate()
		var weights: Image = base_weights.duplicate()
		if name=="ragged":
			ink = master.duplicate()
			ink.blit_rect(wrist,WRIST,WRIST.position)
			weights.fill(Color.BLACK)
			weights.blit_rect(base_weights,WRIST,WRIST.position)
			_sleeve(ink,weights,clean,false,master)
		elif name=="vespers":
			_sleeve(ink,weights,cloth,true,master)
		var detail := _relief(ink,relief,weights)
		var tile := REST if name=="skin" else ARM
		_write(ink.get_region(tile),name)
		_write(detail.get_region(Rect2i(tile.position/2,tile.size/2)),name+"_relief")
	print("Registered skin, two sleeve patches and the wrist cut on the left Rest drawing")
	quit()
