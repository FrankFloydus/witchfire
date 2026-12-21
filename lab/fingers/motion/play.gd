extends Node
## Opt-in comparison. The production hands still own pose, recoil and launch.
signal mode_changed

enum Motion { ORIGINAL, SUBTLE, EXPRESSIVE }
@export var mode := Motion.EXPRESSIVE
## How much the luminous core yields to the opposing fingers.
@export_range(0., 1.5, .05) var orb_response := 1.0

@onready var casts = $"../CastTrial"
@onready var hero = $"../Stage/Witch"
@onready var left := $Left
@onready var right := $Right
@onready var plasma: ColorRect = casts.hands.plasma
@onready var home_x := plasma.position.x

func _ready() -> void:
	casts.set_enabled(false)
	left.bind(casts.hands.left)
	right.bind(casts.hands.right)
	plasma.pivot_offset = plasma.size * .5
	_set_mode(mode)
	casts._show_hint("Fingers    1  Original    ·    2  Subtle    ·    3  Expressive    ·    R  Tuning")

func _process(delta: float) -> void:
	left.sample(hero, delta)
	right.sample(hero, delta)
	_shape_orb()

func _shape_orb() -> void:
	# Squeeze and roll the artwork within the keyed Orb node. Its world
	# trajectory and both gameplay ReleasePoints remain untouched.
	var squeeze: float = (left.pressure + right.pressure) * .5 * orb_response
	var roll: float = (left.pressure - right.pressure) * orb_response
	plasma.position.x = home_x + 4.5 * roll
	plasma.rotation = .085 * roll
	var diameter := 1. - .057 * squeeze
	plasma.scale = Vector2(diameter, 1. / diameter)

func _set_mode(value: Motion) -> void:
	mode = value
	left.set_intensity(mode)
	right.set_intensity(mode)
	_process(0.)
	mode_changed.emit()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1: _set_mode(Motion.ORIGINAL)
		KEY_2: _set_mode(Motion.SUBTLE)
		KEY_3: _set_mode(Motion.EXPRESSIVE)
		_: return
	casts._show_hint("Fingers    %d    %s" % [mode+1, Motion.keys()[mode].capitalize()])
	get_viewport().set_input_as_handled()
