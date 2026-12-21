extends Node
## One loadout. Two ways to see the same painted Rest pose.
const Layers := preload("res://lab/robes/layers.gd")
const Sleeve := preload("res://lab/robes/sleeve.gd")
const KEYS := [KEY_0,KEY_1,KEY_2,KEY_B,KEY_3,KEY_4,KEY_5,KEY_K,KEY_C]
@export var violet: Sleeve
@export var crimson: Sleeve
@export_enum("Bare", "Violet", "Crimson") var robe := 2
@export var bracelet := false
@export_flags("Middle", "Index", "Thumb") var rings := 0
@export var start_in_comparison := false

@onready var fitting = get_parent()
@onready var desk: CanvasLayer = $Desk
@onready var trim: Control = $Controls/Trim
@onready var rail: HBoxContainer = $Controls/Rail
@onready var original := $Desk/Window/Original
@onready var layered := $Desk/Window/Layered
var layers := Layers.new()
var comparing := false
var frozen := false
var elapsed := 0.
var _hidden := false
var _game
var _inks: Array[ShaderMaterial] = []

func _ready() -> void:
	await fitting.ready
	_game = fitting.game
	if not _game.is_node_ready():
		await _game.ready
	for i in rail.get_child_count():
		rail.get_child(i).pressed.connect(_press.bind(KEYS[i]))
	_equip()
	layers.bind(fitting.ink)
	# Two instances of the actual Expressive rig, same light, independent materials.
	for hand in [original,layered]:
		var ink: ShaderMaterial = fitting.ink.duplicate()
		hand.bind_ink(ink)
		layers.bind(ink,hand==original)
		_inks.append(ink)
		_light(ink)
	get_viewport().size_changed.connect(_layout)
	_layout()
	if start_in_comparison:
		set_comparison(true)

func _light(ink: ShaderMaterial) -> void:
	var lamps := PackedVector4Array()
	var colors := PackedVector3Array()
	lamps.resize(23)
	colors.resize(23)
	lamps[3] = Vector4(-.71,.14,.07,2.9)
	colors[3] = Vector3(3.42,2.81,2.17)
	lamps[4] = Vector4(.24,.56,-.11,2.3)
	colors[4] = Vector3(.58,.65,1.36)
	ink.set_shader_parameter(&"points",lamps)
	ink.set_shader_parameter(&"radiance",colors)
	ink.set_shader_parameter(&"heat",0.)
	ink.set_shader_parameter(&"pose",0)

func _layout() -> void:
	var span := get_viewport().get_visible_rect().size
	var area := Vector2(span.x*.5,span.y-201.)
	var size_px := minf((area.x-36.)/480.,(area.y-16.)/444.)
	for hand in [original,layered]:
		hand.scale = Vector2.ONE*size_px
		hand.position = Vector2(area.x*(.5 if hand==original else 1.5)-243.*size_px,
			area.y-458.*size_px).round()
		hand.paint.material.set_shader_parameter(&"pixel_scale",hand.get_screen_transform().x.length())
	for button in [rail.get_node("Index"),rail.get_node("Middle"),rail.get_node("Thumb")]:
		button.visible = comparing
	rail.get_node("Compare").text = "Play" if comparing else "Compare"
	rail.anchor_top = 1. if comparing else 0.
	rail.anchor_bottom = rail.anchor_top
	rail.offset_top = -89. if comparing else 64.
	rail.offset_bottom = rail.offset_top+36.
	rail.offset_left = 0.
	rail.offset_right = 0.
	rail.reset_size()
	rail.position.x = roundf((span.x-rail.size.x)*.5)
	rail.visible = comparing or not _hidden

func _equip() -> void:
	var sleeve: Sleeve = [null,violet,crimson][robe]
	layers.equip(sleeve,bracelet,rings)
	$Controls/Trim/CurrentTitle.text = sleeve.title if sleeve else "Bare forearm"
	var states := [robe==0,robe==1,robe==2,bracelet,rings & Layers.INDEX,rings & Layers.MIDDLE,rings & Layers.THUMB,rings==Layers.ALL]
	for i in states.size():
		rail.get_child(i).set_pressed_no_signal(bool(states[i]))

func set_comparison(on: bool) -> void:
	if comparing==on:
		return
	if on:
		elapsed = fitting.elapsed
		_game.request(&"free_cursor")
	comparing = on
	frozen = false
	desk.visible = on
	trim.visible = on
	_game.hud.visible = not on
	get_tree().paused = on
	_layout()
	if on:
		_show_pose()

func _show_pose() -> void:
	for hand in [original,layered]:
		hand.paint.material.set_shader_parameter(&"classic",_game.display.retro)
		hand.show_at(2,elapsed)
	$Controls/Trim/Hint.text = "Q    Swap robes      ·      Space    %s      ·      V    Retro %s" % [
		"Resume" if frozen else "Freeze pose","on" if _game.display.retro else "off"]

func _process(delta: float) -> void:
	if _game==null or _inks.is_empty():
		return
	if comparing:
		if not frozen:
			elapsed += delta
		_show_pose()
	else:
		rail.visible = not _hidden and not (_game.panel or _game.atlas or _game.ended) and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if _game==null or _game.panel or _game.atlas or _game.ended or not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: Key = event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
	if code in KEYS or code in [KEY_Q,KEY_H] or comparing:
		_press(code)
		get_viewport().set_input_as_handled()

func _press(key: Key) -> void:
	match key:
		KEY_0: robe = 0
		KEY_1: robe = 1
		KEY_2: robe = 2
		KEY_Q: robe = 1 if robe==2 else 2
		KEY_B: bracelet = not bracelet
		KEY_3: rings ^= Layers.INDEX
		KEY_4: rings ^= Layers.MIDDLE
		KEY_5: rings ^= Layers.THUMB
		KEY_K: rings = 0 if rings==Layers.ALL else Layers.ALL
		KEY_C,KEY_ESCAPE:
			set_comparison(not comparing)
			return
		KEY_H:
			if not comparing:
				_hidden = not _hidden
			return
		KEY_SPACE:
			frozen = not frozen
			return
		KEY_V:
			_game.request(&"retro")
			get_tree().paused = comparing
			return
		_: return
	_equip()
