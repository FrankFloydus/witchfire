extends Node
## Compare the three idle settings on the playable painted hands.

enum Motion { ORIGINAL, SUBTLE, EXPRESSIVE }
@export var mode := Motion.EXPRESSIVE

@onready var casts = $"../CastTrial"
@onready var left := IdleHand.new(casts.hands.left, $LeftSkin)
@onready var right := IdleHand.new(casts.hands.right, $RightSkin)


class IdleHand:
	var player: AnimationPlayer
	var paint: ColorRect
	var skin: Node2D
	var rest_start := -1.0

	func _init(hand: Node2D, idle_skin: Node2D) -> void:
		player = hand.player
		paint = hand.get_node("Wrist/Paint")
		skin = idle_skin
		skin.reparent(paint.get_parent(), false)
		skin.bind_ink(paint.material)


func _ready() -> void:
	casts.set_enabled(false)
	for hand in [left, right]:
		hand.player.mixer_applied.connect(_sample.bind(hand))
		_sample(hand)
	casts._show_hint("Idle    1  Original    ·    2  Subtle    ·    3  Expressive    ·    K  Rings")


func _sample(hand: IdleHand) -> void:
	var ink: ShaderMaterial = hand.paint.material
	var rest: bool = ink.get_shader_parameter(&"pose") == 0
	# Hold the last bend through the opening Rest key. Clasp hides the
	# skin, so the Rest key during recovery stays on the painted clip.
	if rest and hand.player.assigned_animation == &"cast" and hand.skin.visible and mode != Motion.ORIGINAL:
		return
	var idle := rest and hand.player.assigned_animation == &"idle"
	hand.skin.visible = idle and mode != Motion.ORIGINAL
	hand.paint.visible = not hand.skin.visible
	if not idle:
		hand.rest_start = -1.0
		return
	# Each hand loops its own gesture and restarts only after its own cast.
	var clock: float = ink.get_shader_parameter(&"clock")
	if hand.rest_start < 0.0:
		hand.rest_start = clock
	if hand.skin.visible:
		hand.skin.show_at(mode, clock - hand.rest_start)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1: mode = Motion.ORIGINAL
		KEY_2: mode = Motion.SUBTLE
		KEY_3: mode = Motion.EXPRESSIVE
		_: return
	_sample(left)
	_sample(right)
	casts._show_hint("Idle    %d    %s" % [mode + 1, Motion.keys()[mode].capitalize()])
	get_viewport().set_input_as_handled()
