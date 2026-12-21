@tool
extends RefCounted
## Pixel-sized swatches are sampled from the same transparent vector masters
## as the book. Aim point and keyline are always drawn on the final grid.
const Marks = preload("res://game/ui/sights/sight_marks.gd")
const SAMPLES := 4
# A mild central bias keeps narrow highlights from spilling across two cells.
const WEIGHTS: Array[float] = [.8, 1.2, 1.2, .8]
const INK := Color("#18121dba")
const EDGE := Color("#140e1b4a")
const CORE := Color("#f3e8c7")
const IVORY := Color("#ddc096")
const GOLD := Color("#bf9b66")
const BRASS := Color("#896543")
const JADE := Color("#6ebda5")
const ICE := Color("#acd9b9")
const EMERALD := Color("#528e78")
const AMETHYST := Color("#b193c1")
const LILAC := Color("#d0bdd9")
const PLUM := Color("#9576ad")

static var _cache := {}


static func texture(id: String, size: int) -> Texture2D:
	if not Marks.ART.has(id):
		id = "C2"
	if not _cache.has(size):
		_cache[size] = {}
	var swatches: Dictionary = _cache[size]
	if not swatches.has(id):
		var source: Image = Marks.texture(id).get_image().duplicate()
		swatches[id] = ImageTexture.create_from_image(_fit(source, size, id))
	return swatches[id]


static func _fit(source: Image, size: int, id: String) -> Image:
	# Use the imported mip chain in native code before examining the cells.
	# Each output cell receives only 16 taps, even from a 512 px master.
	source.resize(size * SAMPLES, size * SAMPLES, Image.INTERPOLATE_TRILINEAR)
	var sample := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var half := size >> 1
	for y in range(1, size - 1):
		for x in range(1, size - 1):
			if x >= half - 3 and x < half + 3 and y >= half - 3 and y < half + 3:
				continue
			var color := _pigment(source, x * SAMPLES, y * SAMPLES)
			if color.a > 0.:
				sample.set_pixel(x, y, color)
	# Paired strokes have the same silhouette but can have different colors.
	# Share only their coverage decision across the master's symmetry axes.
	var mirror := id in ["A1", "A2", "A4", "B2", "C2", "C4", "D2", "E2", "E4", "F2"]
	var both := id in ["A1", "A2", "A4", "E4", "F2"]
	var rotate := id in ["A3", "F4"]
	var opposite := id in ["E1", "E3", "F1"]
	var last := size - 1
	var painted := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var result := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in range(1, size - 1):
		for x in range(1, size - 1):
			var color := sample.get_pixel(x, y)
			if color.a <= .12:
				continue
			var coverage := color.a
			if mirror:
				coverage = .5 * (coverage + sample.get_pixel(last - x, y).a)
				if both:
					coverage = .5 * coverage + .25 * (sample.get_pixel(x, last - y).a + sample.get_pixel(last - x, last - y).a)
			elif rotate or opposite:
				coverage = .5 * (coverage + sample.get_pixel(last - x, last - y).a)
				if rotate:
					coverage = .5 * coverage + .25 * (sample.get_pixel(last - y, x).a + sample.get_pixel(y, last - x).a)
			if coverage < .34:
				continue
			color.a = .44 + .42 * smoothstep(.34, .81, coverage)
			painted.set_pixel(x, y, color)
			result.fill_rect(Rect2i(x - 1, y, 3, 1), EDGE)
			result.fill_rect(Rect2i(x, y - 1, 1, 3), EDGE)
	result.blit_rect_mask(painted, painted, Rect2i(0, 0, size, size), Vector2i.ZERO)
	result.fill_rect(Rect2i(half - 2, half - 2, 4, 4), INK)
	result.fill_rect(Rect2i(half - 1, half - 1, 2, 2), CORE)
	return result


static func _pigment(image: Image, left: int, top: int) -> Color:
	var coverage := 0.
	var jade := 0.
	var plum := 0.
	var light := 0.
	for y in range(top, top + SAMPLES):
		for x in range(left, left + SAMPLES):
			var p := image.get_pixel(x, y)
			# Count the bright pigment separately from its original dark
			# outline, otherwise small jewels turn gray at the edge.
			var peak := maxf(p.r, maxf(p.g, p.b))
			if peak < .16:
				continue
			var weight := WEIGHTS[x - left] * WEIGHTS[y - top] * p.a
			weight *= clampf((peak - .06) / .86, 0., 1.)
			coverage += weight
			light += weight * p.b / peak
			jade += weight * maxf(0., p.g - p.r) / peak
			plum += weight * maxf(0., p.b - p.g) / peak
	if coverage <= 0.:
		return Color.TRANSPARENT
	var tint := _palette(jade, plum, light, coverage)
	tint.a = coverage / (SAMPLES * SAMPLES)
	return tint


static func _palette(jade: float, plum: float, light: float, coverage: float) -> Color:
	if jade > coverage * .046:
		if jade > coverage * .515:
			return EMERALD
		return ICE if jade < coverage * .215 and light > coverage * .7 else JADE
	if plum > coverage * .044:
		if plum > coverage * .31:
			return PLUM
		return LILAC if plum < coverage * .16 and light > coverage * .8 else AMETHYST
	if light < coverage * .40:
		return BRASS
	return GOLD if light < coverage * .69 else IVORY
