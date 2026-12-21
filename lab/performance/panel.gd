extends Control
## Presentation only. The lab owns shortcuts, measurements and the wave schedule.
signal requested(action: String)
signal changed
signal selected(variant: int)

const MINT := Color("#a7fcd9")
const GOLD := Color("#edcb85")
const IVORY := Color("#f4dfbb")
const RULE := Color("#765936")

@onready var _sliders := {"count": %Count, "repeats": %Repeats}
@onready var _choices := {"mix": [%Mixed, %Wardens, %Cantors], "distance": [%Standard, %Close, %Far]}
@onready var _switches := {"pooling": %Pooling, "budget": %Budget, "retro": %Retro, "sound": %Sound, "lights": %Lights}
@onready var _actions := {"run": %Run, "compare": %Compare, "stop": %Stop, "reset": %Reset, "export": %Export}
@onready var _numbers: Control = $Live/Numbers
@onready var _table: Control = $Report/Table
var _stats: Dictionary = {}
var _rows: Array = []
var _selected := -1
var _tips := {}
var _busy := false

func _ready() -> void:
	for control: Control in find_children("*", "Control", true, false):
		if not control.tooltip_text.is_empty():
			_tips[control] = control.tooltip_text
	for slider in _sliders.values():
		slider.value_changed.connect(changed.emit.unbind(1))
	for choices: Array in _choices.values():
		# Each button is a separate PackedScene. Share one group per row in this panel.
		var group := ButtonGroup.new()
		for button in choices:
			button.button_group = group
		group.pressed.connect(changed.emit.unbind(1))
	for button in _switches.values():
		button.toggled.connect(changed.emit.unbind(1))
	for action in _actions:
		_actions[action].pressed.connect(requested.emit.bind(action))
	_numbers.draw.connect(_draw_numbers)
	_table.draw.connect(_draw_table)
	_table.gui_input.connect(_pick_row)

func settings() -> Dictionary:
	var config := {}
	for key in _sliders:
		config[key] = int(_sliders[key].value)
	for key in _choices:
		var group: Array = _choices[key]
		config[key] = group.find(group.front().button_group.get_pressed_button())
	for key in _switches:
		config[key] = _switches[key].button_pressed
	return config

func set_option(key: String, value: Variant) -> void:
	if _busy:
		return
	if key in _sliders:
		_sliders[key].value = value
	elif key in _choices:
		_choices[key][value].button_pressed = true
	elif key in _switches:
		_switches[key].button_pressed = value

func _lock(button: Button, busy: bool) -> void:
	# Keep the selected setup legible while the controls are locked.
	button.disabled = busy
	if busy and button.button_pressed:
		button.add_theme_color_override("font_disabled_color", IVORY)
		button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("pressed"))
	elif not busy:
		button.remove_theme_color_override("font_disabled_color")
		button.remove_theme_stylebox_override("disabled")

func state(busy: bool, has_data: bool, message: String) -> void:
	$Report/Status.text = message
	%Export.disabled = busy or not has_data
	if busy == _busy:
		return
	_busy = busy
	_table.queue_redraw()
	var focused := get_viewport().gui_get_focus_owner()
	# A stationary cursor on Run must not open a new tooltip during measurement.
	for control in _tips:
		control.tooltip_text = "" if busy else _tips[control]
	for slider in _sliders.values():
		slider.editable = not busy
	for group: Array in _choices.values():
		for button in group:
			_lock(button, busy)
	for button in _switches.values():
		_lock(button, busy)
	%Run.disabled = busy
	%Compare.disabled = busy
	%Reset.disabled = busy
	%Stop.disabled = not busy
	if focused and is_ancestor_of(focused):
		(%Stop if busy else %Run).grab_focus()

func live(stats: Dictionary) -> void:
	_stats = stats
	_numbers.queue_redraw()

func counts(active: int, idle: int) -> void:
	if not _stats.is_empty():
		_stats.active = active
		_stats.idle = idle
		_numbers.queue_redraw()

func results(rows: Array, current := -1) -> void:
	_rows = rows
	_selected = current
	_table.queue_redraw()

func _pick_row(event: InputEvent) -> void:
	if _busy or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var index := floori((event.position.y - 24.) / 24.)
	if index < 0 or index >= _rows.size():
		return
	_selected = _rows[index].variant
	selected.emit(_selected)
	_table.queue_redraw()

func _draw_numbers() -> void:
	var captions := ["FPS", "Frame ms", "GPU ms", "Draws", "MiB", "Active", "Idle"]
	var values := PackedStringArray()
	if not _stats.is_empty():
		values = ["%.0f" % _stats.fps, "%.2f" % _stats.frame,
			"%.2f" % _stats.gpu if _stats.gpu >= 0 else "—", str(_stats.draws),
			"%.0f" % _stats.memory, str(_stats.active), str(_stats.idle)]
	var width := _numbers.size.x / captions.size()
	for i in captions.size():
		var x := roundf(i * width)
		if i:
			_numbers.draw_line(Vector2(x, 15), Vector2(x, 51), RULE)
		_numbers.draw_string(get_theme_default_font(), Vector2(x, 26), captions[i],
			HORIZONTAL_ALIGNMENT_CENTER, width, 12, GOLD)
		_numbers.draw_string(get_theme_font("font", "HealthNumber"), Vector2(x, 49),
			"—" if values.is_empty() else values[i], HORIZONTAL_ALIGNMENT_CENTER,
			width, 18, MINT if i < 2 else IVORY)

func _draw_table() -> void:
	_columns(15, ["Mode", "Runs", "Kill ms", "P95 ms", "Peak ms", "Particles", "Reused"], true)
	_table.draw_line(Vector2(0, 22), Vector2(_table.size.x, 22), RULE)
	if _rows.is_empty():
		var hint := "Collecting samples…" if _busy else "Run Shatter or compare all four modes."
		_table.draw_string(get_theme_default_font(), Vector2(0, 77), hint,
			HORIZONTAL_ALIGNMENT_CENTER, _table.size.x, 13, IVORY)
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var y := 42 + i * 24
		if row.variant == _selected:
			_table.draw_rect(Rect2(-4, y - 16, _table.size.x + 8, 23), Color(MINT, .1))
			_table.draw_rect(Rect2(-8, y - 16, 2, 23), MINT)
		if i:
			_table.draw_line(Vector2(0, y - 17), Vector2(_table.size.x, y - 17), RULE * Color(1, 1, 1, .42))
		_columns(y, [row.label, str(row.n), "%.2f" % row.kill, "%.2f" % row.p95,
			"%.2f" % row.peak, str(row.particles), str(row.reused)], false)

func _columns(y: int, cells: Array, header: bool) -> void:
	var ends := [0., .227, .374, .518, .669, .852, 1.]
	for i in cells.size():
		var font := get_theme_default_font() if header or i == 0 else get_theme_font("font", "HealthNumber")
		var color := GOLD if header else (MINT if i == 2 else IVORY)
		var font_size := (11 if _table.size.x < 500 else 12) if header else (13 if i == 0 else 15)
		var edge := roundf(_table.size.x * ends[i])
		var x := 0. if i == 0 else edge - font.get_string_size(cells[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		_table.draw_string(font, Vector2(x, y), cells[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
