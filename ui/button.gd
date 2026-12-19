@tool
extends Button

## Optional illuminated variant of the button's normal icon.
@export var active_icon: Texture2D
var _rest_icon: Texture2D

## A shortcut cap. Clear the text for plain buttons and icon-only buttons.
@export var key_text: String = "M":
	set(value):
		key_text = value
		_sync_key()
@export var key_on_right: bool = false:
	set(value):
		key_on_right = value
		_sync_key()

func _ready() -> void:
	_sync_key()
	if active_icon and not Engine.is_editor_hint():
		_rest_icon = icon
		toggled.connect(_light)
		_light(button_pressed)

func set_active(on: bool) -> void:
	set_pressed_no_signal(on)
	_light(on)

func _light(on: bool) -> void:
	if active_icon:
		icon = active_icon if on else _rest_icon

func _sync_key() -> void:
	if not is_node_ready():
		return
	var cap: Label = $Key
	cap.visible = not key_text.is_empty()
	cap.text = key_text
	cap.anchor_left = 1.0 if key_on_right else 0.0
	cap.anchor_right = cap.anchor_left
	var cap_width := maxf(20.0, cap.get_combined_minimum_size().x + 8.0)
	cap.offset_left = -cap_width - 13.0 if key_on_right else 9.0
	cap.offset_right = -13.0 if key_on_right else 9.0 + cap_width
	cap.offset_top = -10.0 if key_on_right else -8.0
	cap.offset_bottom = 10.0 if key_on_right else 8.0
