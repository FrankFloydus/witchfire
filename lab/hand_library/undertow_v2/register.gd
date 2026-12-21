extends SceneTree
## Register only the finger layer. Pixels are in the native 627px cell.
## The source of truth below the distal palm is the approved bare PNG.
const Library := preload("res://lab/hand_library/build.gd")
const ROOT := "res://lab/hand_library/"
const SOURCE := ROOT+"undertow_v2/"
const PROOF := "res://proof/hand_axes/"
# Distance along the forearm normal, measured towards the fingers in cell
# space. Each blend ends before the first nail or finger pad of that pose.
const LIMITS := {
	"turn_back": Vector2(178,218),
	"turn_edge": Vector2(123,162),
	"turn_palm": Vector2(64,165),
	"palm_open": Vector2(64,165),
	"palm_curl": Vector2(64,165),
	"palm_closed": Vector2(135,174)
}
var locked := 0
var mismatches := 0
var revised := []
var sources := {}

func _load_png(file: String) -> Image:
	var art := Image.new()
	if art.load_png_from_buffer(FileAccess.get_file_as_bytes(file)) != OK:
		push_error(file)
		quit(1)
		return null
	art.convert(Image.FORMAT_RGBA8)
	return art

func _depth(x: int,y: int,cell: Array,side: int) -> float:
	var wrist: Vector2 = cell[4+side]
	var inward := x if side==0 else 626-x
	return wrist.y - y + (inward - wrist.x)*float(cell[6])

# The two transition frames pivot at the wrist. The source is a clean
# palm registered from docs/images/undertow-pose.png, never the older sheet.
func _open(sheet: Image, pose: String, side: int) -> Image:
	var upright := pose == "turn_palm"
	var curve := pose == "palm_curl"
	var angle := .21 if upright else (.12 if curve else 0.)
	var scale := .282 if upright else (.292 if curve else .299)
	var anchor := Vector2(316,241) if upright else (Vector2(325,231) if curve else Vector2(322,227))
	var tip := Image.create_empty(627,627,false,Image.FORMAT_RGBA8)
	var sample := sheet.duplicate() as Image
	sample.resize(roundi(scale*sheet.get_width()),roundi(scale*sheet.get_height()),Image.INTERPOLATE_LANCZOS)
	for y in 354:
		for x in 480:
			var p := (Vector2(x,y)-anchor).rotated(-angle) + Vector2(1092,792)*scale
			var x0:=floori(p.x)
			var y0:=floori(p.y)
			if x0<0 or y0<0 or x0+1>=sample.get_width() or y0+1>=sample.get_height():
				continue
			var a := sample.get_pixel(x0,y0).lerp(sample.get_pixel(x0+1,y0),p.x-x0)
			var b := sample.get_pixel(x0,y0+1).lerp(sample.get_pixel(x0+1,y0+1),p.x-x0)
			var c := a.lerp(b,p.y-y0)
			if c.a<.1: continue
			var pixel := Color(c.r*1.10,c.g*1.16,c.b*1.14,c.a)
			# Restore the sided outline on the exposed contour of the thumb.
			if x>260:
				var outside := sample.get_pixel(mini(x0+3,sample.get_width()-1),y0).a
				if outside<.5:
					var light := Color("#6fe2b5") if side==0 else Color("#dc84ff")
					pixel=pixel.lerp(light,.65*smoothstep(256.,299.,float(x))*smoothstep(32.,60.,float(y)))
					pixel.a=c.a
			tip.set_pixel(x if side==1 else 626-x,y,pixel)
	return tip

# Cross-sections in the small overlap at the palm heel. Interpolate the
# two silhouettes as well as color, so there is no translucent second wrist.
func _bounds(img: Image, cell: Array, side: int, d: int) -> Vector2:
	var wrist: Vector2 = cell[4+side]
	var bounds:=Vector2(627.,0.)
	for x in 627:
		var y:=roundi(wrist.y-d+((x if side==0 else 626-x)-wrist.x)*float(cell[6]))
		if y>=0 and y<img.get_height() and img.get_pixel(x,y).a>=.5:
			bounds.x=minf(bounds.x,x)
			bounds.y=maxf(bounds.y,x)
	return bounds

func _join_color(img: Image, delta: float, x: int, y: int, slope: float) -> Color:
	var p:=Vector2(x+delta,y+slope*delta)
	var ix:=clampi(floori(p.x),0,625)
	var iy:=clampi(floori(p.y),0,img.get_height()-2)
	var l:=img.get_pixel(ix,iy).lerp(img.get_pixel(ix+1,iy),p.x-ix)
	var r:=img.get_pixel(ix,iy+1).lerp(img.get_pixel(ix+1,iy+1),p.x-ix)
	return l.lerp(r,p.y-iy)

func _compose(base: Image, tips: Image, cell: Array, side: int) -> Image:
	var pair: Vector2 = LIMITS[cell[0]]
	return _blend_wrist(base, tips, cell, side, pair, pair.x == 64.)

func _blend_wrist(base: Image, tips: Image, cell: Array, side: int, pair: Vector2, align_edges: bool) -> Image:
	var out := base.duplicate() as Image
	var sections := []
	var slope := float(cell[6])*(1. if side==0 else -1.)
	if align_edges:
		for depth in range(int(pair.x),int(pair.y)+1):
			sections.append([_bounds(base,cell,side,depth),_bounds(tips,cell,side,depth)])
	for y in base.get_height():
		for x in 627:
			var depth := _depth(x,y,cell,side)
			if depth <= pair.x:
				continue
			var a := base.get_pixel(x,y)
			var b := tips.get_pixel(x,y)
			var t := smoothstep(pair.x,pair.y,depth)
			if not sections.is_empty() and t<1.:
				var i:=floori(depth-pair.x)
				var orig:Vector2=sections[i][0].lerp(sections[i+1][0],depth-floorf(depth))
				var donor:Vector2=sections[i][1].lerp(sections[i+1][1],depth-floorf(depth))
				var edges:=orig.lerp(donor,t)
				var u:=inverse_lerp(edges.x,edges.y,x)
				if u < -.02 or u>1.02:
					out.set_pixel(x,y,Color.TRANSPARENT)
					continue
				a=_join_color(base,lerpf(orig.x,orig.y,u)-x,x,y,slope)
				b=_join_color(tips,lerpf(donor.x,donor.y,u)-x,x,y,slope)
			var opacity := lerpf(a.a,b.a,t)
			var weight := b.a*t / maxf(.00001,opacity)
			var px := a.lerp(b,weight)
			px.a = opacity
			out.set_pixel(x,y,Color.TRANSPARENT if px.a<.10 else px)
	return out

func _verify(base: Image, registered: Image, cell: Array, side: int) -> int:
	var changes := 0
	for y in base.get_height():
		for x in base.get_width():
			var p := base.get_pixel(x,y)
			var q := registered.get_pixel(x,y)
			# Check the entire wrist and the lower palm up to the join.
			if _depth(x,y,cell,side) <= LIMITS[cell[0]].x:
				if p.a > .5:
					locked+=1
				if p != q:
					mismatches+=1
			if p != q:
				changes+=1
	return changes

func _stamp(board: Image, sprite: Image, at: Vector2i, size: int, top_only := false) -> void:
	var thumb := sprite.duplicate() as Image
	if top_only:
		thumb=thumb.get_region(Rect2i(198 if at.x==0 else 0,0,429,333))
	for y in thumb.get_height():
		for x in thumb.get_width():
			var p := thumb.get_pixel(x,y)
			p.a=smoothstep(.10,.90,p.a)
			thumb.set_pixel(x,y,p)
	thumb.resize(size,roundi(size*float(thumb.get_height())/thumb.get_width()),Image.INTERPOLATE_LANCZOS)
	board.blend_rect(thumb,Rect2i(Vector2i.ZERO,thumb.get_size()),at)

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	for path in [SOURCE+"poses",PROOF]:
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))!=OK:
			quit(1)
			return
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"poses.json"))
	var matte := Image.create_empty(4*310,6*314,false,Image.FORMAT_RGBA8)
	var contact := Image.create_empty(2*370,6*290,false,Image.FORMAT_RGBA8)
	matte.fill(Color("#211e28"))
	contact.fill(Color("#211e28"))
	var k := 0
	for cell: Array in Library.CELLS:
		var pose: String = cell[0]
		if not LIMITS.has(pose):
			continue
		var open := pose in ["turn_palm","palm_open","palm_curl"]
		var src: String = SOURCE+("open-right-detail" if open else cell[1])+".png"
		if not sources.has(src):
			sources[src]=_load_png(src)
		var sheet: Image=sources[src]
		if sheet.get_size()!=(Vector2i(1546,1017) if open else Vector2i(1254,1254)):
			push_error(src)
			quit(1)
			return
		for side in 2:
			var hand: String=Library.SIDES[side]
			var file := "poses/"+pose+"_"+hand+".png"
			var row: Dictionary=base.frames.filter(func(r): return r.file==file).front()
			if row.sha256!=FileAccess.get_sha256(ROOT+file):
				push_error("Base mismatch "+file)
				quit(1)
				return
			var approved := _load_png(ROOT+file)
			var tips := _open(sheet,pose,side) if open else sheet.get_region(Rect2i(627*side,cell[2],627,cell[3]))
			if _compose(approved,tips,cell,side).save_png(SOURCE+file)!=OK:
				quit(1)
				return
			var final := _load_png(SOURCE+file)
			var changed := _verify(approved,final,cell,side)
			if changed < 400:
				push_error("Check "+file)
				quit(1)
				return
			revised.append({"id":pose+"-"+hand,"file":"undertow_v2/"+file,"base":row.sha256,"sha256":FileAccess.get_sha256(SOURCE+file)})
			_stamp(matte,approved,Vector2i(310*side,k*314),310)
			_stamp(matte,final,Vector2i(620+310*side,k*314),310)
			_stamp(contact,final,Vector2i(side*370,k*290),370,true)
		k+=1
	print("%d registered poses. %d opaque protected pixels. %d changed RGBA pixels in the protected area."%[revised.size(),locked,mismatches])
	if mismatches>0 or revised.size()!=12:
		quit(1)
		return
	var f := FileAccess.open(SOURCE+"revision.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":"undertow-v2","status":"pending_review","frames":revised},"\t")+"\n")
	f.close()
	matte.save_png(PROOF+"undertow-registration.png")
	contact.save_png(PROOF+"undertow-fingers.png")
	quit(0)
