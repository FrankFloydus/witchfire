extends "res://lab/ring/fitting.gd"
## Eight independently removable pieces. The gameplay and base art stay untouched.
const Loadout = preload("res://lab/ring/loadout.gd")
@export var left: Loadout
@export var right: Loadout
@export var painted_skin: Texture2D
@export var clean_dorsum: Texture2D
@export var clean_channel: Texture2D
@export_group("A6 skin coordinates in native pose space")
@export var ink_rest := Vector4(271.,177.,131.,181.)
@export var ink_clasp := Vector4(278.,176.,139.,174.)
@export var ink_push := Vector4(257.,225.,196.,196.)
@export var ink_channel := Vector4(299.,450.,197.,305.)
@export var ink_degrees := Vector4(39.,35.,14.,30.)
var active := 255
var previous := 255

func _ready() -> void:
	super()
	for i in 8:
		$Label/Pieces.get_child(i).pressed.connect(switch.bind(i))

func bind_sheets(paint: ShaderMaterial) -> void:
	# Live hands already have the unmarked skin and violet sleeves.
	bind_original(paint,true)

# The bench and A6 board start from the historical, fully dressed sheets.
func bind_skin(paint: ShaderMaterial, study_ink := false) -> void:
	paint.set_shader_parameter("original_layers",true)
	paint.set_shader_parameter("untattooed_sheet",clean_dorsum)
	paint.set_shader_parameter("untattooed_channel",clean_channel)
	paint.set_shader_parameter("study_ink",study_ink)
	if not study_ink: return
	paint.set_shader_parameter("dorsum_art",painted_skin)
	paint.set_shader_parameter("ink_basis",PackedVector4Array([ink_rest, ink_clasp, ink_push, ink_channel]))
	paint.set_shader_parameter("ink_angle",ink_degrees*(PI/180.))

func _input(event: InputEvent) -> void:
	if game.panel or game.atlas or game.ended: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode>=KEY_1 and event.keycode<=KEY_8:
		switch(event.keycode-KEY_1)
		get_viewport().set_input_as_handled()
	else:
		super(event)

func switch(i: int) -> void:
	active ^= 1<<i
	refresh()

func toggle() -> void:
	if active:
		previous = active
		active = 0
	else:
		active = previous
	refresh()

func refresh() -> void:
	left.bind_to(rig.ink[0],active & 15)
	right.bind_to(rig.ink[1],(active>>4) & 15)
	button.text = "Clear" if active else "Restore"
	button.set_pressed_no_signal(false)
	for i in 8:
		var key: Button = $Label/Pieces.get_child(i)
		var worn := (active & (1<<i)) != 0
		key.set_pressed_no_signal(worn)
		key.modulate = Color.WHITE if worn else Color(.65,.62,.65)
