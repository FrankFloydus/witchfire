extends Node2D
## One source clock for both panes. The two imported arms and the orb are
## deliberately driven by their own AnimationPlayers, even during scrubbing.
const GREEN := preload("res://game/abilities/witchfire/MAT_Witchfire_BoltDraw.tres")
const DUAL := preload("res://game/abilities/combined/MAT_Combined_BoltDraw.tres")
const FITTING := preload("res://lab/ring/fitting.gd")

@onready var hands := $Hands
@onready var wrist: Node2D = $Hands/Frame/Rig/LeftHand/Wrist
@onready var other: ColorRect = $Hands/Frame/Rig/RightHand/Wrist/Paint
@onready var orb: Node2D = $Hands/Frame/Rig/Orb
@onready var spark: ColorRect = $Handoff
var handoff := Vector2.ZERO
var time := 0.0
var length := 0.0
var gather := 0.0
var release := 0.0
var combined := false
var _segment := &""
var _last_time := -1.0

func _ready() -> void:
	hands.set_process(false)
	# Both panes in this archived comparison sample the painted emerald.
	# The live materials now start without jewelry.
	for ink: ShaderMaterial in hands.ink:
		FITTING.bind_original(ink)
	for player: AnimationPlayer in [hands.left.player, hands.right.player, hands.convergence]:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	set_key(Vector3.ZERO, 0., Vector3.ZERO)

func set_key(key: Vector3, reach: float, radiance: Vector3) -> void:
	var points := PackedVector4Array()
	var colors := PackedVector3Array()
	points.resize(23)
	colors.resize(23)
	points[3] = Vector4(key.x, key.y, key.z, reach)
	colors[3] = radiance
	for ink: ShaderMaterial in hands.ink:
		ink.set_shader_parameter(&"points", points)
		ink.set_shader_parameter(&"radiance", colors)

func select(dual: bool) -> void:
	combined = dual
	gather = hands.convergence.get_animation(&"charge").length if dual else 0.0
	var clip: Animation = hands.convergence.get_animation(&"release") if dual else hands.left.player.get_animation(&"cast")
	length = gather + clip.length
	release = gather + clip.get_marker_time(&"Release")
	var palette := DUAL if dual else GREEN
	spark.material.set_shader_parameter(&"witchfire", palette.get_shader_parameter(&"cold"))
	spark.material.set_shader_parameter(&"void_tint", palette.get_shader_parameter(&"hot"))
	# Read both real release points before we start. This is a 2D inspection
	# of the instant of handoff, independent of in-world projectile physics.
	_segment = &""
	_sample(release)
	handoff = to_local(hands.get_launch_position(&"combined" if dual else &"witchfire"))
	_segment = &""

func _start(segment: StringName) -> void:
	hands.cancel_charge()
	if segment == &"cast":
		hands.play_cast(&"witchfire")
	elif segment == &"charge":
		hands.begin_charge()
	elif segment == &"release":
		hands.begin_charge()
		hands.convergence.seek(gather, true, true)
		hands.release_charge()
	_segment = segment

func _sample(t: float) -> void:
	var segment := &"cast"
	if combined:
		segment = &"charge" if t < gather else &"release"
	if t < 0.0 or t >= length:
		segment = &"idle"
	var local_time := maxf(t - (gather if segment == &"release" else 0.0), 0.0)
	# Reset on a reverse seek so discrete poses and release flags cannot
	# leak back from the following key. Method tracks do not fire on seek.
	if segment != _segment or t < _last_time - 0.000001:
		_start(segment)
	if segment == &"release" or segment == &"charge":
		hands.convergence.seek(local_time, true, true)
		hands.right.player.seek(local_time, true, true)
	hands.left.player.seek(local_time, true, true)
	hands.set_clock(maxf(0.0, t))
	_last_time = t

func show_at(t: float, effects: bool, retro: bool) -> void:
	time = t
	hands.set_retro(retro)
	_sample(t)
	if not effects:
		for ink: ShaderMaterial in hands.ink:
			ink.set_shader_parameter(&"heat", 0.0)
	orb.visible = effects and combined and t >= 0.0 and t < release
	var dt := t - release
	spark.visible = effects and dt >= -0.000001 and dt < 0.17
	if spark.visible:
		var u := clampf(dt / .17, 0.0, 1.0)
		var center := handoff.lerp(Vector2(0, -485), 1.0 - pow(1.0-u, 2.0))
		spark.position = center - spark.pivot_offset
		spark.scale = Vector2.ONE * (0.66 if combined else 0.44) * (1.0 - 0.91 * u)
		spark.modulate.a = 1.0 - smoothstep(.60, 1.0, u)
		spark.material.set_shader_parameter(&"clock", t)
		spark.material.set_shader_parameter(&"classic", retro)
		spark.material.set_shader_parameter(&"power", 1.0 - smoothstep(.62, 1., u))
