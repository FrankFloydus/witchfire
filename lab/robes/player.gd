extends Node
## Only the left idle uses the fitting material. Casts keep the game's painting.
const EXPRESSIVE := 2
const LIVE_FIELDS := [&"points", &"radiance", &"clock", &"pixel_scale", &"classic"]

@onready var game = get_parent()
@onready var skin := $Skin
@onready var _hands := $"../Stage/Witch/Foreground/Hands"
@onready var _source: ShaderMaterial = _hands.ink[0]
@onready var _player: AnimationPlayer = _hands.left.player
@onready var _paint: ColorRect = _hands.left.get_node("Wrist/Paint")
@onready var ink: ShaderMaterial = _source.duplicate()
var elapsed := 0.
var in_idle := false
var _idle_start := 0.

func _ready() -> void:
	skin.reparent(_paint.get_parent(), false)
	skin.bind_ink(ink)
	_player.mixer_applied.connect(_follow_clip)
	_follow_clip()

func _follow_clip() -> void:
	# Rest keys also occur inside casts. Wait for the actual idle clip.
	var idle: bool = _player.assigned_animation == &"idle" and _source.get_shader_parameter(&"pose") == 0
	if idle == in_idle:
		return
	in_idle = idle
	skin.visible = idle
	_paint.visible = not idle
	elapsed = 0.
	if idle:
		_idle_start = _source.get_shader_parameter(&"clock")
		skin.show_at(EXPRESSIVE, elapsed)

func _process(_delta: float) -> void:
	# LightField publishes the current frame at priority 12, before Wardrobe at 40.
	for key in LIVE_FIELDS:
		ink.set_shader_parameter(key, _source.get_shader_parameter(key))
	if in_idle:
		elapsed = maxf(0., _source.get_shader_parameter(&"clock") - _idle_start)
		skin.show_at(EXPRESSIVE, elapsed)
