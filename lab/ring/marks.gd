@tool
extends Control
## Reference only. Picking a mark never changes the hand or saves a selection.
const FONT = preload("res://ui/fonts/Cinzel-SemiBold.ttf")
const INK = Color("181317")
const PAPER = Color("ead7b7")
const GOLD = Color("dfba78")
const NAMES = ["Blood Moon","Night Wings","Veiled Saints","Ossuary","The Watchers","Forbidden Keys","Sacrificial Iron","Briar Coven","Witchflame"]
@export var sheets: Array[Texture2D]
@export var print_layout := false
var focus := Vector2i(0,0)
var pinned := false
var start := Vector2.ZERO
var step := 0.
var boxes: Array[Rect2] = []

# The gutters are detected once when opening the reference plate. Keep the
# source atlases intact and move each crop to a low-ink seam near the third.
func _ready() -> void:
	resized.connect(queue_redraw)
	for sheet in sheets:
		if sheet == null: return
		var im := sheet.get_image()
		if im.is_compressed(): im.decompress()
		var xs := _seams(im, false)
		var ys := _seams(im, true)
		# Preserve the hanging tips on the original sheets whose rows overlap the thirds.
		match sheet.resource_path.get_file():
			"moons.png":
				xs.assign([0,430,810,1254])
				ys.assign([0,450,840,1254])
			"moths.png":
				xs.assign([0,432,810,1254])
				ys.assign([0,438,845,1254])
			"eyes.png":
				xs.assign([0,400,850,1254])
				ys.assign([0,420,844,1254])
			"bones.png":
				xs.assign([0,415,795,1254])
				ys.assign([0,450,846,1254])
			"flames.png":
				ys.assign([0,418,820,1254])
		for y in 3:
			for x in 3:
				var bounds := Rect2i()
				for row in range(ys[y],ys[y+1],2):
					for column in range(xs[x],xs[x+1],2):
						var c := im.get_pixel(column,row)
						if c.r>.46 or c.a<.5: continue
						var pt := Vector2i(column,row)
						if not bounds.has_area(): bounds = Rect2i(pt,Vector2i.ONE)
						else: bounds = bounds.expand(pt)
				boxes.append(Rect2(bounds.grow(3)))

func _seams(im: Image, horizontal: bool) -> Array[int]:
	var w := im.get_height() if horizontal else im.get_width()
	var h := im.get_width() if horizontal else im.get_height()
	var lines: Array[int] = [0]
	for k in [1,2]:
		var expected := roundi(w*k/3.)
		var best := expected
		var score := INF
		for i in range(expected-roundi(w*.038),expected+roundi(w*.038)):
			var cost := absf(i-expected)*.06
			for j in range(0,h,4):
				var c := im.get_pixel(j,i) if horizontal else im.get_pixel(i,j)
				if c.r<.55 and c.a>.65: cost += 1.
			if cost < score:
				score = cost
				best = i
		lines.append(best)
	lines.append(w)
	return lines

func code(cell: Vector2i) -> String:
	return "ABCDEFGHI"[cell.y]+str(cell.x+1)

func _label(text: String, x: float, y: float, width: float, px: float, color: Color) -> void:
	draw_string(FONT,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER,width,roundi(px),color)

func _piece(cell: Vector2i, box: Rect2, tone: Color) -> void:
	draw_rect(box,tone)
	var src := boxes[cell.y*9+cell.x]
	var fit := box.size*.83
	var scale_factor := minf(fit.x/src.size.x,fit.y/src.size.y)
	var dest := Rect2(box.get_center()-src.size*scale_factor*.5,src.size*scale_factor)
	draw_texture_rect_region(sheets[cell.y],dest,src,tone)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	if boxes.size()!=81 or size.y<10.: return
	var sheet_only := print_layout or size.x/size.y<1.38
	step = floorf(minf(size.y / 10.1,size.x/(10.1 if sheet_only else 16.3)))
	var side := 0. if sheet_only else step*6.3
	start = ((size-Vector2(9.*step+side,9.*step))*.5+Vector2(step*.22,step*.24)).round()
	for j in 9:
		_label(str(j+1),start.x+j*step,start.y-.14*step,step,.285*step,GOLD)
		_label("ABCDEFGHI"[j],start.x-.54*step,start.y+step*(j+.60),.48*step,.295*step,GOLD)
		for i in 9:
			var id := Vector2i(i,j)
			var box := Rect2(start+Vector2(id)*step,Vector2.ONE*step).grow(-maxf(1.,step*.008))
			var hot := not sheet_only and id==focus
			_piece(id,box,Color("ffecca") if hot else PAPER)
			if hot: draw_rect(box,Color("bf6138"),false,3.)
	if sheet_only: return
	var x := start.x+step*9.67
	var w := step*5.2
	_label("The Witch's Mark",x,start.y+.65*step,w,.43*step,GOLD)
	_piece(focus,Rect2(x,start.y+1.05*step,w,w),PAPER)
	_label(code(focus)+"   /   "+NAMES[focus.y],x,start.y+7.13*step,w,.34*step,PAPER)
	draw_line(Vector2(x,start.y+7.55*step),Vector2(x+w,start.y+7.55*step),Color("66513c"))
	_label("Click to unpin" if pinned else "Point to inspect   ·   Click to pin",x,start.y+8.23*step,w,.222*step,GOLD)
	_label("Arrow keys to browse",x,start.y+8.65*step,w,.2*step,Color("aa9780"))

func _gui_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or step<=0. or print_layout: return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if not clicked and (pinned or not event is InputEventMouseMotion): return
	var cell := Vector2i(((get_local_mouse_position()-start)/step).floor())
	if not Rect2i(0,0,9,9).has_point(cell): return
	if clicked: pinned = not pinned or focus!=cell
	focus = cell
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not event.pressed: return
	match event.keycode:
		KEY_LEFT: focus.x = maxi(0,focus.x-1)
		KEY_RIGHT: focus.x = mini(8,focus.x+1)
		KEY_UP: focus.y = maxi(0,focus.y-1)
		KEY_DOWN: focus.y = mini(8,focus.y+1)
		KEY_ENTER, KEY_SPACE: pinned = not pinned
		_: return
	queue_redraw()
