extends SceneTree
## Compare the albedo produced by the actual outfit compositor on left Rest.
## No camera, character, lighting, input or saved preferences are involved.
const Layers := preload("res://lab/robes/layers.gd")
const Fit := preload("res://lab/robes/fit.gd")
const VIOLET := preload("res://lab/robes/ragged.tres")
const CRIMSON := preload("res://lab/robes/vespers.tres")
const EXPOSED := Rect2i(105, 200, 216, 74) # Inclusive x 105..320 and y 200..273
const COVERAGE_START := .04 # hand.gdshader uses smoothstep(.04, .87, skin.a)

var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		if failures < 8:
			push_error(message)
		failures += 1

func _wrist(label: String, base: Image, result: Image) -> void:
	var color := 0
	var alpha := 0
	var first := Vector2i(-1, -1)
	for y in range(EXPOSED.position.y, EXPOSED.end.y):
		for x in range(EXPOSED.position.x, EXPOSED.end.x):
			var a := base.get_pixel(x, y)
			var b := result.get_pixel(x, y)
			if a == b:
				continue
			if first.x < 0:
				first = Vector2i(x, y)
			if a.a != b.a:
				alpha += 1
			if a.r != b.r or a.g != b.g or a.b != b.b:
				color += 1
	print(label, " / ", EXPOSED.get_area(), " px. Alpha differences ", alpha, ", RGB differences ", color)
	_check(color == 0 and alpha == 0, label + " differs at " + str(first))

func _edge(bare: Image) -> void:
	var previous := -1
	var previous_mint := -1
	var max_step := 0
	var rows := 0
	for y in range(190, 316):
		var x := 0
		while x < EXPOSED.end.x and bare.get_pixel(x, y).a <= .5:
			x += 1
		if x == EXPOSED.end.x:
			_check(false, "Missing forearm on row %d" % y)
			continue
		# Follow the first solid contour. An isolated speck or a double edge
		# must fail even if there is another mint highlight farther inside.
		var mint := -1
		for i in 5:
			var p := bare.get_pixel(x + i, y)
			_check(p.a > .5, "Split silhouette at (%d, %d)" % [x+i, y])
			if mint < 0 and p.g > .42 and p.g-p.r > .08 and p.b-p.r > .035 and p.g > p.b-.04:
				mint = x + i
		_check(mint >= 0, "Missing mint rim at (%d, %d)" % [x, y])
		if previous >= 0:
			max_step = maxi(max_step, absi(x-previous))
			_check(x <= previous and previous-x <= 2, "Forearm spike on row %d, x %d to %d" % [y, previous, x])
		if mint >= 0:
			rows += 1
			if previous_mint >= 0:
				_check(absi(mint-previous_mint) <= 3, "Discontinuous mint edge on row %d" % y)
		previous = x
		previous_mint = mint
	print("Bare mint rim on ", rows, "/126 rows. Largest silhouette step ", max_step, " px")

func _bare_clearance(bare: Image) -> void:
	# The lower corner of the original sleeve projects far beyond the arm.
	# Transparent padding can still carry RGB, so test actual coverage.
	for y in range(330,Fit.REST.end.y):
		for x in range(245,Fit.REST.end.x):
			if bare.get_pixel(x,y).a > COVERAGE_START:
				_check(false,"Stray fabric behind bare forearm at (%d, %d)" % [x,y])
				return

func _rest(stock: Image, rebuilt: Image) -> void:
	var changed := 0
	var alpha := 0
	var visible := 0
	var max_opacity := 0
	for y in Fit.REST.size.y:
		for x in Fit.REST.size.x:
			var a := stock.get_pixel(x, y)
			var b := rebuilt.get_pixel(x, y)
			if a == b:
				continue
			changed += 1
			if a.a != b.a:
				alpha += 1
			# The PNG importer can fill RGB beneath fully transparent edges.
			max_opacity = maxi(max_opacity, maxi(a.a8, b.a8))
			if maxf(a.a, b.a) > COVERAGE_START:
				visible += 1
	print("Violet + K + B vs Rest. Changed ", changed, "/", Fit.REST.get_area(),
		", alpha differences ", alpha, ", visible differences ", visible, ", highest changed alpha ", max_opacity, "/255")
	_check(alpha == 0 and visible == 0, "Violet and all jewelry do not reconstruct painted Rest")

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var layers := Layers.new()
	for bracelet in [false, true]:
		layers.equip(null, bracelet, 0)
		var base := layers.paint.atlas.get_region(Fit.REST)
		if not bracelet:
			_edge(base)
			_bare_clearance(base)
		layers.equip(CRIMSON, bracelet, 0)
		_wrist("Crimson + B" if bracelet else "Crimson", base, layers.paint.atlas)
		layers.equip(VIOLET, bracelet, 0)
		if bracelet:
			# Violet restores the stock contact shadow inside the cuff patch.
			base.blit_rect(layers.paint.stock, Fit.WRIST, Fit.WRIST.position)
		_wrist("Violet + B" if bracelet else "Violet", base, layers.paint.atlas)
	layers.equip(VIOLET, true, Layers.ALL)
	_rest(layers.paint.stock, layers.paint.atlas)
	print("Robe fit. Errors ", failures)
	quit(1 if failures else 0)
