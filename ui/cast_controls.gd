extends Control
## The lens profiles share a preview and a close button. The Retro page is
## the HUD's original panel, with its own preset signals and current values.

signal changed
signal profile_changed
signal close_requested
signal preview_requested(on: bool)
signal copy_requested

@onready var fields := {
	&"fov_pull": $Channel/FovPull,
	&"shake": $Channel/Shake,
	&"shake_rate": $Channel/ShakeRate,
	&"finger_speed": $Channel/FingerSpeed,
	&"finger_noise": $Channel/FingerNoise,
}
@onready var _copy_caption: String = $Footer/Copy.text
var _retro: Control
const MODES := ["original", "subtle", "expressive"]
const BASE := {"fov_pull": 5., "shake": .26, "shake_rate": 11., "finger_speed": 1.65, "finger_noise": .60}
const LIFT := {"fov_pull": 3., "shake": .14, "shake_rate": 11.}
var channel := BASE.duplicate()
var grasp := LIFT.duplicate()
var lifting := false
var _show_retro := false


func _ready() -> void:
	hide()
	for key in fields:
		fields[key].value_changed.connect(_adjust.bind(key))
	$Tabs/Camera.pressed.connect(_switch.bind(false, false))
	$Tabs/Grasp.pressed.connect(_switch.bind(false, true))
	$Tabs/Motion.pressed.connect(_cycle_motion)
	$Tabs/Retro.pressed.connect(_switch.bind(true))
	$Tabs/Close.pressed.connect(close_requested.emit)
	$Tabs/Preview.toggled.connect(preview_requested.emit)
	$Channel/Reset.pressed.connect(_reset)
	$Footer/Copy.pressed.connect(copy_requested.emit)
	$Footer/Feedback.timeout.connect(func(): $Footer/Copy.text = _copy_caption)
	set_save_status($Footer/Status.text)
	$Tabs/Retro.disabled = true


func attach(retro: Control) -> void:
	_retro = retro
	_retro.offset_top = offset_top + $Channel.offset_top
	_retro.offset_bottom = offset_top + $Channel.offset_bottom
	_retro.mouse_filter = MOUSE_FILTER_STOP
	_retro.get_node("Close").hide()
	var power: Button = _retro.get_node("Power")
	power.text = "Filter"
	power.icon = null
	power.offset_left = $Channel/Reset.offset_left
	power.offset_right = $Channel/Reset.offset_right
	$Tabs/Retro.disabled = false
	present(visible)


func present(on: bool) -> void:
	visible = on
	$Channel.visible = not _show_retro
	if _retro:
		_retro.visible = on and _show_retro


func restore(game) -> void:
	for section in ["channel", "grasp_camera"]:
		var saved: Dictionary = game.tuning.section(section)
		var values := channel if section == "channel" else grasp
		for key in values:
			values[key] = game._slider_value(fields[key], saved.get(key), values[key])
		if section == "channel":
			channel.motion = saved.motion if saved.get("motion") in MODES else "expressive"
	_switch(false)

func _cycle_motion() -> void:
	channel.motion = MODES[(MODES.find(channel.motion) + 1) % MODES.size()]
	$Tabs/Motion.text = "Fingers  ·  " + channel.motion.capitalize()
	changed.emit()

func _reset() -> void:
	if lifting:
		grasp = LIFT.duplicate()
	else:
		channel.merge(BASE, true)
		channel.motion = "expressive"
		$Tabs/Motion.text = "Fingers  ·  Expressive"
	set_values(grasp if lifting else channel)
	changed.emit()

func _switch(to_retro: bool, lift := false) -> void:
	var update := not to_retro and lift != lifting
	if not to_retro:
		lifting = lift
	$Tabs/Grasp.set_pressed_no_signal(lifting and not to_retro)
	$Tabs/Preview.text = "Preview lift" if lifting else "Preview charge"
	$Tabs/Motion.text = "Fingers  ·  " + channel.motion.capitalize()
	$Tabs/Motion.visible = not to_retro and not lifting
	$Channel/FingerSpeed.visible = not lifting
	$Channel/FingerNoise.visible = not lifting
	$Channel/Rule.visible = not lifting
	$Channel.offset_bottom = 270 if lifting else 368
	$Footer.position.y = 276 if lifting and not to_retro else 374
	set_values(grasp if lifting else channel)
	if update:
		profile_changed.emit()
	_show_retro = to_retro
	$Tabs/Camera.set_pressed_no_signal(not to_retro and not lifting)
	$Tabs/Retro.set_pressed_no_signal(to_retro)
	present(visible)


func set_preview(on: bool) -> void:
	$Tabs/Preview.set_active(on)


func set_save_status(text: String) -> void:
	var status: Label = $Footer/Status
	status.text = text
	match text:
		"Saved":
			status.add_theme_color_override("font_color", $Footer/Copy.get_theme_color("font_pressed_color"))
		"Save failed":
			status.add_theme_color_override("font_color", Color("#ff9576"))
		_:
			status.remove_theme_color_override("font_color")


func show_copy_result(success: bool) -> void:
	$Footer/Copy.text = "Copied" if success else "Copy failed"
	$Footer/Feedback.start()


func set_values(values: Dictionary) -> void:
	for key in fields:
		if values.has(key):
			var slider = fields[key]
			slider.set_value_no_signal(values[key])
			slider._update_label()


func _adjust(value: float, key: StringName) -> void:
	var values := grasp if lifting else channel
	if values.has(key):
		values[key] = value
		changed.emit()
