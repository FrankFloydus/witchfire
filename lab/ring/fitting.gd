extends Node
## Trial only. No competing CanvasLayer or independently transformed Sprite2D.
## A pose track switches both the hand and its ornament in one draw.
var equipped := false
const Setting = preload("res://lab/ring/middle_setting.gd")
@export var setting: Setting
@export var practice := true
@export var wear_shader: Shader
@export var hands_sheet: Texture2D
@export var casting_sheet: Texture2D
@export var hands_volume: Texture2D
@export var casting_volume: Texture2D
@onready var game = get_parent()
@onready var rig = get_node("../Stage/Witch/Foreground/Hands")
@onready var button: Button = $Label/Equip

func _ready() -> void:
	button.pressed.connect(toggle)
	setup.call_deferred()

func setup() -> void:
	if practice and game.player.awakened.is_connected(game._start):
		game.player.awakened.disconnect(game._start)
	for paint: ShaderMaterial in rig.ink:
		assert(paint.resource_local_to_scene)
		# Keep the original material instance and all animation track bindings.
		var existing := {}
		for u in paint.shader.get_shader_uniform_list():
			existing[u.name] = paint.get_shader_parameter(u.name)
		paint.shader = wear_shader
		for key in existing:
			if existing[key] != null:
				paint.set_shader_parameter(key, existing[key])
		bind_sheets(paint)
	if setting: setting.bind_to(rig.ink[0])
	refresh()

# Historical studies sample the artist's original emerald at its painted UVs.
# Wardrobe keeps the live base and samples these sheets only under the cuffs.
static func bind_original(paint: ShaderMaterial, as_layer := false) -> void:
	assert(paint.resource_local_to_scene)
	paint.set_shader_parameter(&"bare_sheet" if as_layer else &"illustration",
			preload("res://game/characters/witch/hands/art/TEX_LegacyHand_Art_Hands.png"))
	paint.set_shader_parameter(&"bare_cupped" if as_layer else &"cupped",
			preload("res://game/characters/witch/hands/art/TEX_LegacyHand_Art_Channel.png"))
	paint.set_shader_parameter(&"bare_detail" if as_layer else &"relief",
			preload("res://game/characters/witch/hands/art/TEX_LegacyHand_Art_HandsRelief.png"))
	paint.set_shader_parameter(&"bare_cupped_detail" if as_layer else &"cupped_relief",
			preload("res://game/characters/witch/hands/art/TEX_LegacyHand_Art_ChannelRelief.png"))

func bind_sheets(paint: ShaderMaterial) -> void:
	bind_original(paint)
	paint.set_shader_parameter("bare_sheet", hands_sheet)
	paint.set_shader_parameter("bare_cupped", casting_sheet)
	paint.set_shader_parameter("bare_detail", hands_volume)
	paint.set_shader_parameter("bare_cupped_detail", casting_volume)

func _input(event: InputEvent) -> void:
	if game.panel or game.atlas or game.ended: return
	if event is InputEventKey and event.keycode == KEY_I and event.pressed and not event.echo:
		toggle()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	equipped = not equipped
	refresh()

func refresh() -> void:
	rig.ink[0].set_shader_parameter("equipped",equipped)
	button.text = ("Unequip " if equipped else "Equip ") + (setting.item_name if setting else "emerald")
	button.set_pressed_no_signal(equipped)

func _process(_delta: float) -> void:
	$Label.visible = not (game.panel or game.atlas or game.ended)
