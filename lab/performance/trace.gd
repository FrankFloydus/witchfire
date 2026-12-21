extends Control
## Preserve short spikes by retaining the worst frame in each horizontal pixel.
const INK := Color("a7fcd9")
const GOLD := Color("edcb85")
const MUTED := Color("c0b49f")
var _frames := PackedFloat64Array()
var _caption := ""
var _peak := 0.
var _font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_font("font", "HealthNumber")

func plot(frames: PackedFloat64Array, caption: String) -> void:
	_frames = frames
	_caption = caption
	_peak = 0.
	for value in frames:
		_peak = maxf(_peak, value)
	queue_redraw()

func _draw() -> void:
	var w := maxi(1, int(size.x) - 39)
	var h := maxf(1., size.y - 41.)
	var base := h + 18.
	var span := maxf(20., _peak * 1.10)
	draw_rect(Rect2(0, 17, w + 1, h + 2), Color("0b0a10"))
	for y: float in [1000. / 60., 1000. / 120.]:
		var level := base - y * h / span
		draw_line(Vector2(0, level), Vector2(w, level), Color(GOLD, .38))
		if base - level > 9.:
			draw_string(_font, Vector2(w + 5, level + 4), "%.1f" % y, 0, -1, 12, MUTED)
	draw_string(_font, Vector2(0, 12), _caption, 0, w + 37, 13, GOLD)
	if _frames.is_empty():
		return
	var duration := 0.
	for ms in _frames:
		duration += ms
	if duration <= .0:
		return
	var columns := PackedFloat32Array()
	columns.resize(w + 1)
	var t := 0.
	for ms in _frames:
		var col := mini(w, int(t * w / duration))
		columns[col] = maxf(columns[col], ms)
		t += ms
	var points := PackedVector2Array()
	for col in columns.size():
		if columns[col] > .0:
			points.append(Vector2(col, base - columns[col] * h / span))
	if points.size() > 1:
		draw_polyline(points, INK, 1.25, true)
	if not points.is_empty():
		draw_circle(points[0], 2.5, GOLD)
	draw_string(_font, Vector2(0, size.y - 4), "0 s", 0, -1, 12, MUTED)
	draw_string(_font, Vector2(0, size.y - 4), "%.2f s" % (duration / 1000.), HORIZONTAL_ALIGNMENT_RIGHT, w, 12, MUTED)
