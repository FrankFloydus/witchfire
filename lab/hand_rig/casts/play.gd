extends Node
## Mirror the game's left wrist without playing an animation or firing a spell.

const CHANNEL := 0.24
const EARLY_WINDUP := 0.044

@onready var hands = $"../Stage/Witch/Foreground/Hands"
@onready var wrist: Node2D = hands.left.get_node("Wrist")
@onready var paint: ColorRect = wrist.get_node("Paint")
@onready var player: AnimationPlayer = hands.left.player
@onready var ink: ShaderMaterial = hands.ink[0]
@onready var arm := $Arm
@onready var hint: Label = $Notice/Hint
var enabled := true
var _notice: Tween
var _gathered := 0.0


func _ready() -> void:
	arm.reparent(wrist, false)
	arm.light_source = ink
	player.mixer_applied.connect(_sync)
	set_enabled(true)


func set_enabled(value: bool) -> void:
	enabled = value
	paint.visible = not enabled
	arm.visible = enabled
	_sync()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_K:
			set_enabled(not enabled)
			_show_hint("K    Cast sprites" if enabled else "K    Original painting")
		KEY_E:
			arm.sprites.equipped = not arm.sprites.equipped
			var state := "Emerald equipped" if arm.sprites.equipped else "Emerald removed"
			_show_hint("E    " + state + ("" if enabled else "    ·    K    Show sprites"))
		_:
			return
	get_viewport().set_input_as_handled()


func _show_hint(text: String) -> void:
	if _notice:
		_notice.kill()
	hint.text = text
	hint.modulate.a = 1.0
	hint.show()
	_notice = create_tween()
	_notice.tween_interval(1.2)
	_notice.tween_property(hint, "modulate:a", 0.0, 0.25)
	_notice.tween_callback(hint.hide)


func _process(_delta: float) -> void:
	# LightField writes clock and Retro after the mixers. The clock keeps
	# running while a fully charged wrist holds its final pose.
	_sync()


func _sync() -> void:
	var clip := &"Witchfire"
	var seconds := 0.0
	match player.assigned_animation:
		&"cast":
			seconds = player.current_animation_position
		&"charge":
			clip = &"Charged"
			_gathered = minf(arm.GATHER, player.current_animation_position)
			seconds = _gathered
		&"release":
			clip = &"Charged"
			var elapsed := player.current_animation_position
			seconds = arm.GATHER + elapsed
			# Early taps can release before the fingers reach Channel. Finish
			# that approach with baked poses during the windup, then rejoin
			# the opening on the unchanged gameplay clock.
			if _gathered < CHANNEL and elapsed < EARLY_WINDUP:
				seconds = lerpf(_gathered, CHANNEL, elapsed / EARLY_WINDUP)
	if enabled:
		arm.pose(clip, seconds, ink.get_shader_parameter(&"heat"),
				ink.get_shader_parameter(&"clock"), ink.get_shader_parameter(&"classic"))
