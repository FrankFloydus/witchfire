extends Control
## Check the left-hand equipment against the untouched painted animation.
## The two panes run off one player time, including manual seeks.
const CAST_TRIAL := preload("res://lab/painted_casts/play.gd")
const PREROLL := .22
const REST := .54
@onready var original := $Stage/Paint/Player
@onready var trial := $Stage/Study/Player
@onready var timeline := $Desk/Timeline
var playing := true
var elapsed := -PREROLL
var combined := false
var wide := false
var speed := 1.0
var _work_light := false

func _ready() -> void:
	_prepare_hand()
	$Display.material.set_shader_parameter(&"vignette", 0.0)
	for button in [$Desk/Witchfire, $Desk/Charged]:
		button.pressed.connect(select.bind(button == $Desk/Charged))
	$Desk/Play.pressed.connect(func(): set_playing(not playing))
	$Desk/Slow.toggled.connect(func(on): speed = .25 if on else 1.0)
	$Desk/Ring.toggled.connect(_equip)
	$Desk/Retro.toggled.connect(func(on):
		$Display.material.set_shader_parameter(&"retro", on)
		_draw_pose()
	)
	$Desk/Effects.toggled.connect(func(_on): _draw_pose())
	$Desk/Wide.toggled.connect(func(on):
		wide = on
		_frame_view()
		_draw_pose()
	)
	$Desk/Launch.pressed.connect(func(): seek(original.release))
	timeline.value_changed.connect(seek)
	timeline.drag_started.connect(func(): set_playing(false))
	select(false)

func _frame_view() -> void:
	# Fixed framing during each shot. No camera tracking to conceal a drift.
	var zoom := .545 if wide else (.86 if combined else .904)
	var x := 300.0 if wide else (488. if combined else 582.)
	for player in [original,trial]:
		player.position = Vector2(x, 478)
		player.scale = Vector2.ONE * zoom

func select(dual: bool) -> void:
	combined = dual
	$Desk/Witchfire.set_pressed_no_signal(not dual)
	$Desk/Charged.set_pressed_no_signal(dual)
	_frame_view()
	for player in [original,trial]:
		player.select(dual)
	timeline.max_value = original.length
	$Desk/Marker.position.x = timeline.position.x + 9.0 + (timeline.size.x-18.0)*original.release/original.length
	elapsed = -PREROLL
	_draw_pose()
	set_playing(true)

func set_playing(on: bool) -> void:
	playing = on
	if on and elapsed >= original.length:
		elapsed = -PREROLL
	$Desk/Play.text = "Pause" if on else "Play"

func seek(t: float) -> void:
	set_playing(false)
	elapsed = clampf(t, 0.0, original.length)
	_draw_pose()

func _process(delta: float) -> void:
	if not playing:
		return
	elapsed += delta * speed
	if elapsed > original.length + REST:
		elapsed -= original.length + REST + PREROLL
	_draw_pose()

func _draw_pose() -> void:
	var retro: bool = $Desk/Retro.button_pressed
	var fx: bool = $Desk/Effects.button_pressed
	for player in [original,trial]:
		player.show_at(elapsed, fx, retro)
	var t := clampf(elapsed, 0., original.length)
	_overlay(t, retro)
	timeline.set_value_no_signal(t)
	$Desk/Time.text = "%04d ms" % roundi(t * 1000)
	var phase := "Windup"
	if t <= .0001 or t >= original.length - .0001:
		phase = "Rest"
	elif absf(t-original.release) < .010:
		phase = "Release"
	elif t > original.release:
		phase = "Recover" if t > original.release + .05 else "Push"
	elif combined and absf(t - original.gather) < .008:
		phase = "Charged"
	elif combined and t < original.gather:
		phase = "Channel"
	elif t > original.release - .055:
		phase = "Push"
	elif not combined:
		phase = "Clasp"
	$Desk/Phase.text = phase

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1: select(false)
		KEY_2: select(true)
		KEY_K when $Desk/FullSet.visible: $Desk/FullSet.button_pressed = not $Desk/FullSet.button_pressed
		KEY_E when not $Desk/Ring.disabled: $Desk/Ring.button_pressed = not $Desk/Ring.button_pressed
		KEY_F: $Desk/Effects.button_pressed = not $Desk/Effects.button_pressed
		KEY_V: $Desk/Wide.button_pressed = not $Desk/Wide.button_pressed
		KEY_R: $Desk/Retro.button_pressed = not $Desk/Retro.button_pressed
		KEY_S: $Desk/Slow.button_pressed = not $Desk/Slow.button_pressed
		KEY_SPACE: set_playing(not playing)
		KEY_HOME: seek(0.0)
		KEY_END: seek(original.length)
		KEY_M: seek(original.release)
		KEY_LEFT, KEY_RIGHT:
			var step := 1 if event.keycode == KEY_RIGHT else -1
			_step_frame(step)
		KEY_L: _lighting()
		_: return
	get_viewport().set_input_as_handled()

func _prepare_hand() -> void:
	CAST_TRIAL.bind_emerald(trial.hands.ink[0])
	$Desk/FullSet.toggled.connect(_set_full_set)
	_set_full_set($Desk/FullSet.button_pressed)

func _set_full_set(full: bool) -> void:
	CAST_TRIAL.set_full_set(trial.hands.ink[0], full)
	$Desk/Ring.disabled = full
	_equip($Desk/Ring.button_pressed)

func _equip(on: bool) -> void:
	trial.hands.ink[0].set_shader_parameter(&"equipped", on)
	if $Desk/FullSet.button_pressed:
		$Desk/Model.text = "Full set    ·    Left hand"
	else:
		$Desk/Model.text = "Painted    ·    Left middle finger" if on else "Painted    ·    No rings"

func _lighting() -> void:
	_work_light = not _work_light
	for player in [original,trial]:
		player.set_key(Vector3(-.4,.15,1.), 6., Vector3(6.,5.75,5.60) if _work_light else Vector3.ZERO)

func _overlay(_seconds: float, _retro: bool) -> void:
	# The archive overrides this for its separate wrist sprites.
	pass

func _step_frame(direction: int) -> void:
	seek(clampf(elapsed, 0., original.length) + direction / 60.0)
