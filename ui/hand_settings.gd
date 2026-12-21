extends Panel

signal adjusted(height_px: float, angle_deg: float, spacing_px: float)


func set_values(height_px: float, angle_deg: float, spacing_px: float) -> void:
	$Height.set_value_no_signal(height_px)
	$Angle.set_value_no_signal(angle_deg)
	$Spacing.set_value_no_signal(spacing_px)
	$Height._update_label()
	$Angle._update_label()
	$Spacing._update_label()


func _changed(_value: float = 0.0) -> void:
	adjusted.emit($Height.value, $Angle.value, $Spacing.value)


func _reset() -> void:
	set_values(0.0, 0.0, 0.0)
	_changed()
