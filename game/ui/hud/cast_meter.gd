extends Panel
## The two traces show launches in the last two seconds, newest on the right.
const MINT := Color("#96f6c6")
const VIOLET := Color("#e1acff")
const BRASS := Color("#edca89")
const IVORY := Color("#f4dfbb")
const RULE := Color("#765936")
const COLUMNS := [119, 190, 242, 286]

var _stats: Dictionary

func update_stats(data: Dictionary) -> void:
	_stats = data
	queue_redraw()

func _draw() -> void:
	if _stats.is_empty():
		return
	_text(17, 26, _stats.mode.capitalize(), BRASS, 15)
	_right(286, 26, "%.1f s" % _stats.elapsed, IVORY)
	draw_line(Vector2(17, 34), Vector2(286, 34), RULE)
	_columns(51, ["DPS", "Casts/s", "Casts", "Hits"], BRASS, 12)
	_row(70, "Left", _stats.left, MINT)
	_row(89, "Right", _stats.right, VIOLET)
	_row(108, "Both", _stats.both, IVORY)
	draw_line(Vector2(17, 115), Vector2(286, 115), RULE)
	_row(134, "Total", _stats.total, BRASS)
	_trace(148, "L", "left", MINT)
	_trace(161, "R", "right", VIOLET)
	draw_line(Vector2(17, 172), Vector2(286, 172), RULE)
	_right(286, 189, "Backspace  ·  Reset DPS meter", BRASS, 12)

func _row(y: int, label: String, stats: Dictionary, color: Color) -> void:
	_text(17, y, label, color)
	_columns(y, ["%.1f" % stats.dps, "%.2f" % stats.rate, str(stats.casts), str(stats.hits)], color)

func _columns(y: int, cells: Array, color: Color, font_size := 13) -> void:
	for i in cells.size():
		_right(COLUMNS[i], y, cells[i], color, font_size)

func _text(x: int, y: int, text: String, color: Color, font_size := 13) -> void:
	draw_string(get_theme_default_font(), Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _right(x: int, y: int, text: String, color: Color, font_size := 13) -> void:
	draw_string(get_theme_default_font(), Vector2(0, y), text, HORIZONTAL_ALIGNMENT_RIGHT, x, font_size, color)

func _trace(y: int, label: String, side: String, color: Color) -> void:
	_text(17, y + 4, label, color, 11)
	draw_line(Vector2(34, y), Vector2(286, y), color * Color(1, 1, 1, 0.3))
	for event in _stats.get("events", []):
		if event.side == side or event.side == "both":
			var x := 284 - roundi(event.age * 124.0)
			draw_rect(Rect2(x - 2, y - 4, 4, 8), color)
