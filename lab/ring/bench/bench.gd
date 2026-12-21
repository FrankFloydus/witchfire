extends Control
## Isolated socket calibration. Preview items never replace equipped resources.
const Session = preload("res://lab/ring/bench/session.gd")
const SLOTS := ["index", "middle", "thumb"]
const POSES := ["Rest", "Clasp", "Push", "Channel"]
const HINT := "Drag to position    ·    Right-drag to rotate    ·    Scroll to zoom    ·    Hold Space for original art"
@export var fitting: PackedScene
@export var designs: Array[Resource]
@onready var panel := $Board
@onready var picture := $Board/Hand
@onready var overlay := $Board/Hand/Guides
@onready var studio := $Board/Proxy
@onready var sliders := [$Board/Axis, $Board/Roll, $Board/Pitch, $Board/Radius]
@onready var selectors := [
	[$Board/Left, $Board/Right], [$Board/Index, $Board/Middle, $Board/Thumb],
	[$Board/Domani, $Board/Vesper, $Board/Band], [$Board/Pose0, $Board/Pose1, $Board/Pose2, $Board/Pose3]
]

var session := Session.new()
var hand := 0
var finger := 1
var design := 0
var pose := 0
var zoom := 1.0
var outfits: Array[Resource] = []
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var _before := {}
var _gesture := ""
var _start: Vector2
var _end: Vector2
var _original := false
var _message := ""
var _can_quit := true

func _ready() -> void:
	var kit := fitting.instantiate()
	outfits = [kit.left, kit.right]
	picture.prepare(kit)
	for i in 4:
		panel.get_node("Study" + str(i)).prepare(kit)
	kit.free()
	for i in selectors.size():
		for j in selectors[i].size():
			selectors[i][j].pressed.connect(_select.bind(i, j))
	for i in sliders.size():
		sliders[i].drag_started.connect(_begin)
		sliders[i].value_changed.connect(_slide.bind(i))
		sliders[i].drag_ended.connect(func(_changed): _finish())
	panel.get_node("Group").pressed.connect(_refresh)
	$Board/Trace.pressed.connect(_refresh)
	$Board/Guides.pressed.connect(_refresh)
	$Board/Undo.pressed.connect(_history.bind(false))
	$Board/Redo.pressed.connect(_history.bind(true))
	$Board/Reset.pressed.connect(_reset)
	$Board/Save.pressed.connect(_save)
	$Discard.confirmed.connect(get_tree().quit)
	picture.gui_input.connect(_gesture_input)
	overlay.draw.connect(_draw_guide)
	studio.rotated.connect(_turn)
	_can_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	_refresh()

func _exit_tree() -> void:
	get_tree().auto_accept_quit = _can_quit

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_finish()
		if session.dirty_count():
			$Discard.popup_centered()
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_original = false
		_finish()
		_refresh()

func _select(group: int, n: int) -> void:
	_original = false
	_finish()
	match group:
		0: hand = n
		1: finger = n
		2: design = n
		3: pose = n
	_refresh()

func _snapshot() -> Dictionary:
	return session.snapshot(hand, finger, pose)

func _begin() -> void:
	_original = false
	if _before.is_empty():
		_before = _snapshot()
		_message = ""

func _finish() -> void:
	_gesture = ""
	if _before.is_empty():
		return
	var current := _snapshot()
	if current != _before:
		undo_stack.append({"hand": hand, "finger": finger, "pose": pose, "before": _before, "after": current})
		if undo_stack.size() > 200:
			undo_stack.pop_front()
		redo_stack.clear()
	_before = {}
	_refresh()

func _history(forward: bool) -> void:
	_original = false
	_finish()
	var source := redo_stack if forward else undo_stack
	if source.is_empty():
		return
	var edit: Dictionary = source.pop_back()
	hand = edit.hand
	finger = edit.finger
	pose = edit.pose
	session.put(hand, finger, pose, edit.after if forward else edit.before)
	var dest := undo_stack if forward else redo_stack
	dest.append(edit)
	_message = ""
	_refresh()

func _reset() -> void:
	_begin()
	session.reset_pose(hand, finger, pose)
	_finish()

func _save() -> void:
	_finish()
	if not session.dirty_count():
		return
	if session.save_changes() == OK:
		_message = "Saved to the fitting lab"
	else:
		$Problem.dialog_text = session.message
		$Problem.popup_centered()
	_refresh()

func _refresh() -> void:
	var preview: Resource = outfits[hand].duplicate()
	for i in 3:
		preview.set(SLOTS[i] + "_fit", session.get_fit(hand, i))
	preview.set(SLOTS[finger], designs[design])
	var mask := 15 if $Board/Group.button_pressed else 8 | (1 << finger)
	var fit: Resource = session.get_fit(hand, finger)
	var initial: Resource = session.original(hand, finger)
	for i in 4:
		var selection: int = [hand, finger, design, pose][i]
		for j in selectors[i].size():
			selectors[i][j].set_pressed_no_signal(selection == j)
		var origin: Vector2 = initial.frame(i).origin
		var radius: float = initial.wrap(i).x
		var tile = panel.get_node("Study" + str(i))
		tile.display(hand, i, preview, mask, origin, 27.0/radius)
		var caption: Label = panel.get_node("Caption" + str(i))
		caption.text = POSES[i] + (" *" if session.pose_dirty(hand, finger, i) else "")
		caption.modulate = Color("99ffdf") if i == pose else Color.WHITE
	var scale_factor: float = 49.0 * zoom / initial.wrap(pose).x
	var focus: Vector2 = initial.frame(pose).origin
	picture.display(hand, pose, preview, mask, focus, scale_factor)
	picture.paint.set_shader_parameter("show_original", _original)
	$Board/Zoom.text = "%.1fx" % scale_factor
	$Board/PoseTitle.text = SLOTS[finger].capitalize() + "   /   " + POSES[pose]
	$Board/Hint.text = HINT
	if _original:
		$Board/Hint.text = "Original painted sheet    ·    Release Space to return"
	elif $Board/Trace.button_pressed or _gesture == "trace":
		$Board/Hint.text = "Draw a line from one end of the stone to the other    ·    The midpoint places it    ·    Esc cancels"
		if not designs[design].face:
			$Board/Hint.text = "Trace along the finger through the middle of the band    ·    Esc cancels"
	studio.update_fit(fit, pose, hand == 1, designs[design])
	var axis: Vector2 = fit.frame(pose).x
	var shape: Vector3 = fit.wrap(pose)
	var values := [rad_to_deg(Vector2.UP.angle_to(axis)) * _mirror(), shape.y, shape.z, shape.x]
	for i in sliders.size():
		sliders[i].set_value_no_signal(values[i])
		sliders[i].get_node("Readout").text = "%.1f" % values[i] + sliders[i].suffix
	$Board/Undo.disabled = undo_stack.is_empty()
	$Board/Redo.disabled = redo_stack.is_empty()
	var count: int = session.dirty_count()
	$Board/Save.disabled = count == 0
	$Board/Status.text = _message if _message else "No pending edits"
	if count:
		$Board/Status.text = "1 unsaved pose" if count == 1 else "%d unsaved poses" % count

func _mirror() -> float:
	return -1.0 if hand else 1.0

func _set_axis(data: Dictionary, axis: Vector2, centre: Vector2) -> void:
	var length: float = data.base.distance_to(data.tip)
	data.base = centre - axis * length * data.at
	data.tip = centre + axis * length * (1.0 - data.at)

func _slide(value: float, i: int) -> void:
	var single := _before.is_empty()
	_begin()
	var data := _snapshot()
	if i == 0:
		_set_axis(data, Vector2.UP.rotated(deg_to_rad(value * _mirror())), data.base.lerp(data.tip, data.at))
	else:
		var wrap: Vector3 = data.wrap
		wrap[i % 3] = value
		data.wrap = wrap
	session.put(hand, finger, pose, data)
	if single:
		_finish()
	else:
		_refresh()

func _turn(roll: float, tilt: float) -> void:
	_begin()
	var data := _snapshot()
	data.wrap.y = clampf(data.wrap.y + roll, -89., 89.)
	data.wrap.z = clampf(data.wrap.z + tilt, -80., 80.)
	session.put(hand, finger, pose, data)
	_refresh()

func _trace(start: Vector2, end: Vector2, data: Dictionary) -> void:
	# Leave the width and out-of-plane angles alone. Solve for the band
	# centre so the projected mount (not the bone centre) falls on the mark.
	var axis := start.direction_to(end)
	if axis.dot(data.tip - data.base) < 0:
		axis = -axis
	var roll := deg_to_rad(data.wrap.y) if designs[design].face else 0.0
	var tilt := deg_to_rad(data.wrap.z)
	var offset := axis.orthogonal() * -sin(roll) + axis * (cos(roll) * sin(tilt))
	_set_axis(data, axis, (start + end) * 0.5 - offset * data.wrap.x)

func _drag(point: Vector2) -> void:
	_end = point.clamp(Vector2.ZERO, picture.size)
	var data := _before.duplicate()
	match _gesture:
		"trace":
			if _start.distance_to(_end) >= 10.0:
				_trace(picture.unproject(_start), picture.unproject(_end), data)
		"move":
			var offset: Vector2 = (_end - _start) / picture.pixels
			data.base += offset
			data.tip += offset
		"turn":
			var delta := (_end - _start) * 0.5
			data.wrap.y = clampf(data.wrap.y + delta.x * _mirror(), -89., 89.)
			data.wrap.z = clampf(data.wrap.z - delta.y, -80., 80.)
		_:
			return
	session.put(hand, finger, pose, data)
	_refresh()

func _gesture_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _gesture:
		_drag(event.position)
	if not event is InputEventMouseButton:
		return
	if event.pressed and _gesture.is_empty():
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.18 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.18), 0.25, 3.2)
			_refresh()
		elif not _original and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_start = event.position
			_end = _start
			_begin()
			_gesture = "trace" if $Board/Trace.button_pressed or event.shift_pressed else "move"
			if event.button_index == MOUSE_BUTTON_RIGHT:
				_gesture = "turn"
			_refresh()
	elif not event.pressed and _gesture:
		if event.button_index != (MOUSE_BUTTON_RIGHT if _gesture == "turn" else MOUSE_BUTTON_LEFT):
			return
		_drag(event.position)
		if _gesture == "trace" and _start.distance_to(_end) >= 10:
			$Board/Trace.set_pressed_no_signal(false)
		_finish()

func _input(event: InputEvent) -> void:
	if $Discard.visible or $Problem.visible:
		return
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# The proxy consumes GUI events. End its drag as one undoable edit.
		if not _before.is_empty() and _gesture.is_empty():
			_finish.call_deferred()
	if not event is InputEventKey or event.echo:
		return
	if event.keycode == KEY_SPACE:
		_original = event.pressed and _before.is_empty()
		_refresh()
	elif event.pressed and event.keycode == KEY_ESCAPE:
		if _gesture:
			session.put(hand, finger, pose, _before)
			_finish()
		$Board/Trace.set_pressed_no_signal(false)
		_refresh()
	elif event.pressed and event.is_command_or_control_pressed() and _gesture.is_empty():
		match event.keycode:
			KEY_S: _save()
			KEY_Z: _history(event.shift_pressed)
			KEY_Y: _history(true)
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func _draw_guide() -> void:
	if _original:
		return
	if _gesture == "trace":
		overlay.draw_line(_start, _end, Color("171421"), 4.0, true)
		overlay.draw_line(_start, _end, Color("fee6b1"), 1.5, true)
		for point in [_start, _end]:
			overlay.draw_circle(point, 3.0, Color("fff5d5"))
		return
	if not $Board/Guides.button_pressed and not ($Board/Trace.button_pressed and not designs[design].face):
		return
	var current := _snapshot()
	var fit: Resource = session.get_fit(hand, finger)
	var frame: Transform2D = fit.frame(pose)
	var tint := Color("8bebd5")
	var a: Vector2 = picture.project(current.base)
	var b: Vector2 = picture.project(current.tip)
	overlay.draw_line(a, b, Color("15111c99"), 4., true)
	overlay.draw_dashed_line(a, b, tint, 1.35, 7.)
	for point in [a, b]:
		overlay.draw_circle(point, 4., tint, false, 1.5, true)
	var across: Vector2 = frame.y * current.wrap.x
	for side in [-1, 1]:
		var edge: Vector2 = frame.origin + across * side
		overlay.draw_line(picture.project(edge-frame.x*7.), picture.project(edge+frame.x*7.), tint, 2., true)
	if designs[design].face:
		overlay.draw_circle(picture.project(fit.seat(pose)), 5., Color("ffcb73"), false, 1.6, true)
