extends Control
## Keep one continuous clock. Each side loops on its own clip length.
const PAIR_WINDOW := 15.0
@onready var pair := $Pair
@onready var hint: String = $Desk/Hint.text
@onready var panels := $Stage.get_children()
@onready var tabs := [$Desk/Original, $Desk/Subtle, $Desk/Expressive]
@onready var timeline: HSlider = $Desk/Timeline
@onready var duration: float = panels[2].skin.player.get_animation(&"expressive").length
var page_start := 0.
var elapsed := 0.
var playing := true
var solo := -1

func _ready() -> void:
	$Display.material.set_shader_parameter(&"vignette",0.)
	for i in panels.size():
		tabs[i].pressed.connect(focus_pane.bind(i))
		panels[i].gui_input.connect(_pick.bind(i))
	pair.gui_input.connect(_pick.bind(-1))
	for button in [$Desk/Rings,$Desk/Light,$Desk/Retro]:
		button.toggled.connect(func(_value): _refresh_ink())
	$Desk/Both.toggled.connect(_set_pair)
	$Desk/Zoom.toggled.connect(func(_value): _layout())
	$Desk/Play.pressed.connect(func(): set_playing(not playing))
	timeline.value_changed.connect(func(t: float): seek(page_start + t))
	get_viewport().size_changed.connect(_layout)
	_set_pair($Desk/Both.button_pressed)
	_refresh_ink()

func _set_pair(on: bool) -> void:
	pair.visible = on
	$Stage.visible = not on
	solo = -1
	timeline.set_value_no_signal(0.)
	timeline.max_value = PAIR_WINDOW if on else duration
	page_start = floorf(elapsed / timeline.max_value) * timeline.max_value
	$Desk/Hint.text = "Click to zoom    ·    C   Left hand comparison    ·    Left / Right   Step through frames    ·    Home   Restart" if on else hint
	_layout()
	_draw_frame()

func _pick(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if i == -1:
			$Desk/Zoom.button_pressed = not $Desk/Zoom.button_pressed
		else:
			focus_pane(i)

func focus_pane(i: int) -> void:
	if i == -1 and pair.visible:
		$Desk/Both.button_pressed = false
		return
	if pair.visible:
		pair.motion = i
	else:
		solo = -1 if i == solo else i
	_layout()
	_draw_frame()

func _layout() -> void:
	if pair.visible:
		pair.frame($Desk/Zoom.button_pressed,true)
	for i in panels.size():
		var panel: Control = panels[i]
		var close: bool = i == (pair.motion if pair.visible else solo)
		tabs[i].set_pressed_no_signal(close)
		tabs[i].flat = not close
		if pair.visible:
			continue
		panel.visible = solo == -1 or close
		panel.position.x = 24. if close else 24. + 416.*i
		panel.size.x = 1232. if close else 400.
		panel.frame($Desk/Zoom.button_pressed,close)

func _refresh_ink() -> void:
	var retro: bool = $Desk/Retro.button_pressed
	$Display.material.set_shader_parameter(&"retro",retro)
	for pane in panels + [pair]:
		pane.outfit($Desk/Rings.button_pressed,$Desk/Light.button_pressed,retro)

func set_playing(on: bool) -> void:
	playing = on
	$Desk/Play.text = "Pause" if on else "Play"

func seek(t: float) -> void:
	set_playing(false)
	elapsed = maxf(t,0.)
	_draw_frame()

func _process(delta: float) -> void:
	if playing:
		elapsed += delta * (.25 if $Desk/Slow.button_pressed else 1.)
		_draw_frame()

# Only the scrubber wraps at the page boundary. Neither gesture restarts.
func _draw_frame() -> void:
	if elapsed < page_start or elapsed > page_start + timeline.max_value:
		page_start = floorf(elapsed / timeline.max_value) * timeline.max_value
	if pair.visible:
		pair.skin.show_at(pair.motion,elapsed)
		pair.right_skin.show_at(pair.motion,elapsed)
	else:
		for pane in panels:
			pane.skin.show_at(pane.motion,elapsed)
	timeline.set_value_no_signal(elapsed-page_start)
	$Desk/Counter.text = "%.2f s" % elapsed if pair.visible else "%.2f  /  %.2f s" % [timeline.value,duration]

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if event.echo and event.keycode not in [KEY_LEFT,KEY_RIGHT]:
		return
	match event.keycode:
		KEY_1,KEY_2,KEY_3: focus_pane(event.keycode-KEY_1)
		KEY_ESCAPE,KEY_C: focus_pane(-1)
		KEY_B: $Desk/Both.button_pressed = not $Desk/Both.button_pressed
		KEY_E: $Desk/Rings.button_pressed = not $Desk/Rings.button_pressed
		KEY_L: $Desk/Light.button_pressed = not $Desk/Light.button_pressed
		KEY_R: $Desk/Retro.button_pressed = not $Desk/Retro.button_pressed
		KEY_Z: $Desk/Zoom.button_pressed = not $Desk/Zoom.button_pressed
		KEY_S: $Desk/Slow.button_pressed = not $Desk/Slow.button_pressed
		KEY_SPACE: set_playing(not playing)
		KEY_LEFT: seek(elapsed - 1. / 60.)
		KEY_RIGHT: seek(elapsed + 1. / 60.)
		KEY_HOME: seek(0.)
		_: return
	get_viewport().set_input_as_handled()
