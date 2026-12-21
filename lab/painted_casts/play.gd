extends Node
## The original wrist, pose tracks and light field animate this material.

@onready var hands = $"../Stage/Witch/Foreground/Hands"
@onready var ink: ShaderMaterial = hands.ink[0]
@onready var hint: Label = $Notice/Hint
var enabled := true
var equipped := true:
	set(value):
		equipped = value
		if ink:
			ink.set_shader_parameter(&"equipped", equipped)
var _notice: Tween


static func bind_emerald(paint: ShaderMaterial) -> void:
	# Keep the material instance bound to the AnimationPlayer and room lights.
	assert(paint.resource_local_to_scene)
	var existing := {}
	for uniform in paint.shader.get_shader_uniform_list():
		existing[uniform.name] = paint.get_shader_parameter(uniform.name)
	paint.shader = preload("res://lab/ring/hand.gdshader")
	for key in existing:
		if existing[key] != null:
			paint.set_shader_parameter(key, existing[key])
	paint.set_shader_parameter(&"bare_sheet", preload("res://lab/ring/art/hands.png"))
	paint.set_shader_parameter(&"bare_cupped", preload("res://lab/ring/art/channel.png"))
	paint.set_shader_parameter(&"bare_detail", preload("res://lab/ring/art/hands-relief.png"))
	paint.set_shader_parameter(&"bare_cupped_detail", preload("res://lab/ring/art/channel-relief.png"))
	set_full_set(paint, false)


static func set_full_set(paint: ShaderMaterial, full: bool) -> void:
	# Both modes correct the misplaced emerald in Channel. Keep the
	# single-ring choice independent of the three-ring painting.
	paint.set_shader_parameter(&"show_original", false)
	paint.set_shader_parameter(&"painted_set", full)


func _ready() -> void:
	bind_emerald(ink)
	ink.set_shader_parameter(&"equipped", equipped)
	set_enabled(enabled)


func set_enabled(value: bool) -> void:
	enabled = value
	if ink:
		set_full_set(ink, not enabled)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_K:
			set_enabled(not enabled)
			if enabled:
				_show_hint("K    Middle finger    ·    E    Remove emerald" if equipped else "K    No rings    ·    E    Equip emerald")
			else:
				_show_hint("K    Full set    ·    Silver and emeralds")
		KEY_E when enabled:
			equipped = not equipped
			_show_hint("E    Emerald equipped" if equipped else "E    Emerald removed")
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
