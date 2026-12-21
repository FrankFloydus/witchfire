extends "res://game/game.gd"
## The hand controls follow the player. A trial can save its lens separately.
const GRIP_FIELDS := [&"finger_speed", &"finger_noise"]
@export_enum("channel", "grasp_camera") var camera_profile := "channel"

@onready var camera = $ChannelCamera
@onready var trial = $MotionTrial
@onready var controls = $LiveTuning/Controls
@onready var _button: Button = $HUD/Play/Header/Retro
var previewing := false
var _defaults := {}
var _values := {}

func _ready() -> void:
	camera.bind(player)
	_button.text = "Tuning"
	controls.attach(hud.get_node("Play/Settings"))
	controls.changed.connect(change_value)
	controls.reset_requested.connect(_reset_channel)
	controls.copy_requested.connect(_copy_tuning)
	save_status_changed.connect(controls.set_save_status)
	trial.mode_changed.connect(_tuning_changed)
	controls.close_requested.connect(request.bind(&"settings"))
	controls.preview_requested.connect(_preview)
	_defaults = {
		&"fov_pull": camera.fov_pull, &"shake": camera.shake, &"shake_rate": camera.shake_rate,
		&"finger_speed": trial.left.finger_speed, &"finger_noise": trial.left.finger_noise,
	}
	super._ready()

func _restore_tuning() -> void:
	super._restore_tuning()
	var saved := tuning.section("channel")
	var lens := saved if camera_profile == "channel" else tuning.section(camera_profile)
	if lens.is_empty():
		controls.set_save_status("Ready")
	for key in _defaults:
		var source := saved if key in GRIP_FIELDS else lens
		_apply_value(key, _slider_value(controls.fields[key], source.get(key), _defaults[key]))
	controls.set_values(_values)
	var motion: Variant = saved.get("motion")
	if motion is String and trial.Motion.has(motion.to_upper()):
		trial._set_mode(trial.Motion[motion.to_upper()])

func _collect_tuning() -> void:
	super._collect_tuning()
	var channel := tuning.section("channel")
	var lens := channel if camera_profile == "channel" else {}
	for key in _values:
		var target := channel if key in GRIP_FIELDS else lens
		target[key] = _values[key]
	channel["motion"] = trial.Motion.keys()[trial.mode].to_lower()
	tuning.set_section("channel", channel, _tuning_ready)
	if camera_profile != "channel":
		tuning.set_section(camera_profile, lens, _tuning_ready)

func _reset_channel() -> void:
	for key in _defaults:
		_apply_value(key, _defaults[key])
	controls.set_values(_values)
	_tuning_changed()

func change_value(key: StringName, value: float) -> void:
	if _defaults.has(key):
		_apply_value(key, value)
		_tuning_changed()

func _apply_value(key: StringName, value: float) -> void:
	if key in GRIP_FIELDS:
		for hand in [trial.left, trial.right]:
			hand.set(key, value)
	else:
		camera.set(key, value)
	_values[key] = value

func _copy_tuning() -> void:
	_flush_tuning()
	controls.show_copy_result(_copy_text(tuning.as_json()))

func _copy_text(text: String) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) or "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		return false
	DisplayServer.clipboard_set(text)
	return DisplayServer.clipboard_get().replace("\r\n", "\n") == text

func _preview(on: bool) -> void:
	# Continue a live cast through mouse-up, or begin a hands-free rehearsal.
	# Movement, charge time, spell lighting and the entire dungeon keep running.
	on = on and panel and not player._releasing and not ended
	controls.set_preview(on)
	if on == previewing:
		return
	previewing = on
	player.set_process_input(not on)
	player.set_process_unhandled_input(not on)
	if on and player._charging:
		return
	player.cancel()
	if on:
		player._charge()

func _begin_tuning() -> void:
	if player._charging:
		_preview(true)
	elif not player._releasing:
		player.cancel()

func request(action: StringName) -> void:
	if action != &"settings" or ended:
		super.request(action)
		return
	panel = not panel
	atlas = false
	if panel:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.set_aiming(false)
		_begin_tuning()
	else:
		_preview(false)
		_flush_tuning()
	_sync()

func _sync() -> void:
	get_tree().paused = atlas or ended
	hud.set_options(display.low, display.nearest, display.retro, panel, atlas)
	_button.set_pressed_no_signal(panel)
	controls.present(panel and not ended)

func _release() -> void:
	_preview(false)
	super._release()
	camera.cancel()
	if ended:
		controls.present(false)

func _input(event: InputEvent) -> void:
	if panel and event.is_action(&"jump"):
		# Space still jumps. It must not also activate a focused button.
		get_viewport().set_input_as_handled()
		return
	super._input(event)

func _process(delta: float) -> void:
	super._process(delta)
	if panel:
		hud.get_node("Play/Hints").hide()
