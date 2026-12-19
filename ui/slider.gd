@tool
extends HSlider

@export var caption: String = "Pixel size":
	set(next):
		caption = next
		_update_label()
@export var suffix: String = " px":
	set(next):
		suffix = next
		_update_label()

func _ready() -> void:
	_update_label()

func _update_label(_value: float = 0.0) -> void:
	if not is_node_ready():
		return
	$Caption.text = caption
	$Readout.text = str(roundi(value * (100.0 if suffix == "%" else 1.0))) + suffix
