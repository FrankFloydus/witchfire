extends Node

## Compare against the unmodified illustration with K.
@export var enabled := true
@export_range(0.0, 1.25, 0.05) var strength := 1.0

# Pivot and claw tip in local hand space, measured from the outer edge.
# Order within a pose follows the image from the uppermost visible curled
# finger to the foreground finger, thumb, then the remaining free tips.
# A concealed tip has no reliable silhouette to rotate independently.
const BONES := [
	[Vector4(341,65,440,20),Vector4(379,94,471,116),Vector4(387,191,439,171)],
	[Vector4(320,61,420,39),Vector4(358,98,443,136),Vector4(373,199,433,168)],
	[Vector4(335,41,414,65),Vector4(386,99,433,149),Vector4(404,218,422,178)],
	[Vector4(331,54,404,92),Vector4(383,129,429,191),Vector4(386,257,409,207)],
	[Vector4(282,94,326,15),Vector4(357,125,414,58),Vector4(404,267,470,251),Vector4(219,109,245,37),Vector4(161,157,154,109)],
	[Vector4(280,97,343,19),Vector4(354,124,415,59),Vector4(397,265,465,251),Vector4(220,108,246,40),Vector4(163,165,157,112)],
	[Vector4(249,139,334,90),Vector4(266,180,353,194),Vector4(311,288,377,261),Vector4(270,214,315,222),Vector4(242,248,283,249)],
	[Vector4(253,149,337,110),Vector4(277,196,360,211),Vector4(323,309,384,287),Vector4(281,239,335,258),Vector4(250,272,281,284)]
]
const WIDTH := [[21,21,21],[21,22,18],[18,18,18,16,15],[21,16,22,13,13]]
const ARC := [[5.6,4.0,-2.7],[4.4,4.6,-2.7],[-4.5,4.4,-3.3,-4.2,-4.8],[5.6,3.8,-4.5,2.4,1.9]]
@export var study: Shader = preload("res://lab/fingers/hand.gdshader")
@export var hands_path := NodePath("../Stage/Witch/Foreground/Hands")
@onready var rig = get_node(hands_path)
var _last := [-1,-1]
var _hinges := [PackedVector4Array(), PackedVector4Array()]
var _flex := [PackedVector4Array(), PackedVector4Array()]

func _ready() -> void:
	# Paint is local to each hand scene. Keep the same material reference for
	# AnimationPlayer and replace only its shader, retaining all original inputs.
	for paint in rig.ink:
		assert(paint.resource_local_to_scene)
		var values := {}
		for u in paint.shader.get_shader_uniform_list():
			values[u.name] = paint.get_shader_parameter(u.name)
		paint.shader = study
		for key in values:
			if values[key] != null:
				paint.set_shader_parameter(key,values[key])
	for side in 2:
		_hinges[side].resize(5)
		_flex[side].resize(5)
	set_motion(enabled)
	_process(0.0)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_K:
		set_motion(not enabled)
		get_viewport().set_input_as_handled()

func set_motion(active: bool) -> void:
	enabled = active
	for paint in rig.ink:
		paint.set_shader_parameter("articulated",active)
	$Comparison/Hint.text = "K   Finger motion on" if active else "K   Original hands"

# A lazy curl, a brief squeeze before a cast, and a delayed fan after launch.
# Channel contracts once while gathering, then gently settles around the orb.
func curl(pose: int, side: int, digit: int, clock: float, clip: float, release: bool) -> float:
	var t := clock * (1.0 + side * 0.047) + side * 0.71 - digit * 0.167
	var breathe := 0.67 * sin(2.12*t) + 0.33 * sin(3.43*t - digit*0.26)
	match pose:
		1:
			var start := 0.231 if clip > 0.2 else 0.015
			return 0.8 * sin(PI * clampf((clip-start)/0.061,0.0,1.0))
		2:
			var age := clip - 0.076 - digit*0.004
			return smoothstep(0.0,0.048,age) * (1.0-smoothstep(0.056,0.15,age))
		3:
			var gather := smoothstep(0.0,0.58,clip) if not release else 1.0-smoothstep(0.0,0.076,clip)
			return gather * (0.53 + 0.46*breathe)
	return breathe

func _process(_delta: float) -> void:
	for side in 2:
		var paint: ShaderMaterial = rig.ink[side]
		var pose: int = paint.get_shader_parameter("pose")
		var clock: float = paint.get_shader_parameter("clock")
		var anim: AnimationPlayer = (rig.left if side == 0 else rig.right).player
		var bones: Array = BONES[pose*2+side]
		_flex[side].fill(Vector4.ZERO)
		for j in bones.size():
			var b: Vector4 = bones[j]
			var delta := Vector2(b.z-b.x,b.w-b.y)
			var n := delta.normalized()
			_hinges[side][j] = Vector4(b.x,b.y,n.x,n.y)
			var phase := curl(pose,side,j,clock,anim.current_animation_position,anim.assigned_animation == &"release")
			var angle: float = -strength * ARC[pose][j] * phase / delta.length()
			_flex[side][j] = Vector4(delta.length(),WIDTH[pose][j],cos(angle)-1.0,sin(angle))
		if _last[side] != pose:
			paint.set_shader_parameter("hinges",_hinges[side])
			_last[side] = pose
		paint.set_shader_parameter("flexion",_flex[side])
