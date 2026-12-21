extends Control
## The lens profiles share a preview and a close button. The Retro page is
## the HUD's original panel, with its own preset signals and current values.

signal changed
signal profile_changed
signal close_requested
signal preview_requested(on: bool)
signal copy_requested
signal meter_reset_requested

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
var camera_motion: Dictionary = {}
var casting := {"mode": "independent", "left_speed": 1.0, "right_speed": 1.0, "overlay": false}
const STARTS := {
	"independent": "Each hand starts on its own.",
	"alternating": "Stagger the first two casts.",
	"synchronized": "Start both casts together.",
}
var lifting := false
var _show_retro := false


func _ready() -> void:
	hide()
	for key in fields:
		fields[key].value_changed.connect(_adjust.bind(key))
	for mode in STARTS:
		$Casting.get_node(mode.capitalize()).pressed.connect(_select_start.bind(mode))
	$Casting/Left.value_changed.connect(_speed.bind("left_speed"))
	$Casting/Right.value_changed.connect(_speed.bind("right_speed"))
	$Casting/Overlay.toggled.connect(_toggle_overlay)
	$Casting/Reset.pressed.connect(_reset_casting)
	$Casting/ResetMeter.pressed.connect(meter_reset_requested.emit)
	$Tabs/Camera.pressed.connect(_switch.bind(false, false))
	$Tabs/Grasp.pressed.connect(_switch.bind(false, true))
	$Tabs/CameraMotion.pressed.connect(_open_camera_motion)
	$CameraMotion.changed.connect(changed.emit)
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
	$Channel.visible = not _show_retro and not $CameraMotion.visible
	if _retro:
		_retro.visible = on and _show_retro


func restore(game) -> void:
	camera_motion = preload("res://game/characters/witch/camera/camera_profile.gd").restore(game.tuning.section("camera_motion"))
	$CameraMotion.restore(camera_motion)
	var timing: Dictionary = game.tuning.section("casting")
	casting.mode = timing.mode if timing.get("mode") in STARTS else "independent"
	casting.overlay = timing.overlay if timing.get("overlay") is bool else false
	casting.left_speed = game._slider_value($Casting/Left, timing.get("left_speed"), 1.0)
	casting.right_speed = game._slider_value($Casting/Right, timing.get("right_speed"), 1.0)
	_show_casting()
	for section in ["channel", "grasp_camera"]:
		var saved: Dictionary = game.tuning.section(section)
		var values := channel if section == "channel" else grasp
		for key in fields:
			if values.has(key):
				values[key] = game._slider_value(fields[key], saved.get(key), values[key])
		if section == "channel":
			channel.motion = saved.motion if saved.get("motion") in MODES else "expressive"
	_switch(false)

func _show_casting() -> void:
	for mode in STARTS:
		$Casting.get_node(mode.capitalize()).set_active(mode == casting.mode)
	$Casting/Explanation.text = STARTS[casting.mode]
	$Casting/Overlay.set_active(casting.overlay)
	$Casting/ResetMeter.disabled = not casting.overlay
	$Casting/Left.set_value_no_signal(casting.left_speed)
	$Casting/Right.set_value_no_signal(casting.right_speed)
	$Casting/Left._update_label()
	$Casting/Right._update_label()

func _select_start(mode: String) -> void:
	casting.mode = mode
	_show_casting()
	changed.emit()

func _speed(value: float, key: String) -> void:
	casting[key] = value
	changed.emit()

func _toggle_overlay(on: bool) -> void:
	casting.overlay = on
	$Casting/ResetMeter.disabled = not on
	changed.emit()

func _reset_casting() -> void:
	casting.left_speed = 1.0
	casting.right_speed = 1.0
	_select_start("independent")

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

func _open_camera_motion() -> void:
	$Tabs/Preview.button_pressed = false
	$Tabs/Preview.hide()
	$Tabs/Motion.hide()
	$Tabs/Camera.set_active(false)
	$Tabs/Grasp.set_active(false)
	$Tabs/Retro.set_active(false)
	$Tabs/CameraMotion.set_active(true)
	_show_retro = false
	$CameraMotion.show()
	$Footer.position.y = $CameraMotion.offset_bottom + 6
	present(visible)

func _switch(to_retro: bool, lift := false) -> void:
	$CameraMotion.hide()
	$Tabs/CameraMotion.set_active(false)
	$Tabs/Preview.show()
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
	$Channel.size.y = 206 if lifting else 304
	$Footer.position.y = $Channel.offset_top + (206 if lifting and not to_retro else 304) + 6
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
