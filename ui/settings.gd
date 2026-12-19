extends Panel

signal adjusted(pixels: float, levels: float, dither: float)

func _preset(pixels: float, levels: float, dither: float) -> void:
	$Pixels.set_value_no_signal(pixels)
	$Levels.set_value_no_signal(levels)
	$Dither.set_value_no_signal(dither)
	for slider in [$Pixels, $Levels, $Dither]:
		slider._update_label()
	_changed()

func _changed(_v: float = 0.0) -> void:
	var p: float = $Pixels.value
	var l: float = $Levels.value
	var d: float = $Dither.value
	$Fine.set_pressed_no_signal(p == 2 and l == 16 and is_equal_approx(d, 0.30))
	$Classic.set_pressed_no_signal(p == 3 and l == 10 and is_equal_approx(d, 0.55))
	$Coarse.set_pressed_no_signal(p == 5 and l == 6 and is_equal_approx(d, 0.80))
	adjusted.emit(p, l, d)
