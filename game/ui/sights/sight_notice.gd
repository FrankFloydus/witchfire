extends Panel
## A single kill can complete several goals. Announce them in order.
const Marks = preload("res://game/ui/sights/sight_marks.gd")
const PixelArt = preload("res://game/ui/sights/pixel_art.gd")
var _pending: Array[String] = []
var _id := ""
var _samples := 0

func set_style(samples: int) -> void:
	_samples = samples
	if visible and not _id.is_empty():
		$Glyph.texture = PixelArt.texture(_id, _samples) if _samples else Marks.texture(_id)
		$Glyph.texture_filter = TEXTURE_FILTER_NEAREST if _samples else TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func announce(id: String) -> void:
	_pending.append(id)
	if not visible:
		_next()

func _next() -> void:
	if _pending.is_empty():
		hide()
		return
	_id = _pending.pop_front()
	$Name.text = Marks.NAMES[_id]
	modulate.a = 0.
	position.y = 84.
	show()
	set_style(_samples)
	var motion := create_tween()
	motion.tween_property(self, "position:y", 96., .24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.parallel().tween_property(self, "modulate:a", 1., .17)
	motion.tween_interval(1.7)
	motion.tween_property(self, "modulate:a", 0., .3)
	motion.tween_callback(_next)
