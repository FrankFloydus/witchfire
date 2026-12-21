extends Node3D
## The wrist supplies normalized lift time. Only the implosion runs on its own.

@export_range(0.08, 0.35, 0.005, "suffix:s") var collapse_seconds := 0.185
@onready var _cords: ShaderMaterial = $Lower.material_override
@onready var _knot: MeshInstance3D = $Knot
@onready var _flash: ShaderMaterial = _knot.material_override
@onready var _light: OmniLight3D = $Glow
var _tail := 0.0

func _ready() -> void:
	clear()

func clear() -> void:
	hide()
	_knot.hide()
	_light.light_energy = 0.0
	set_process(false)

func drive(center: Vector3, progress: float) -> void:
	set_process(false)
	var p := clampf(progress, 0.0, 1.0)
	global_position = center
	if not visible:
		reset_physics_interpolation()
		show()
	var camera := get_viewport().get_camera_3d()
	if camera:
		var toward_eye := center.direction_to(camera.global_position)
		_light.position = toward_eye * 0.32
		if not toward_eye.is_zero_approx():
			_knot.basis = Basis.looking_at(toward_eye, Vector3.RIGHT if absf(toward_eye.y) > 0.98 else Vector3.UP, true)
	_knot.hide()
	_cords.set_shader_parameter(&"lift", p)
	_cords.set_shader_parameter(&"collapse", 0.0)
	_light.light_energy = smoothstep(0.0, 0.09, p) * (0.32 + 0.21 * p + 0.07 * sin(p * 22.0))

func burst(center: Vector3) -> void:
	drive(center, 1.0)
	_tail = 0.0
	_knot.show()
	_process(0.0)
	set_process(true)

func _process(delta: float) -> void:
	_tail += delta / collapse_seconds
	if _tail >= 1.0:
		clear()
		return
	var pull := smoothstep(0.0, 0.47, _tail)
	_cords.set_shader_parameter(&"collapse", pull)
	_knot.scale = Vector3.ONE * lerpf(0.92, 0.23, smoothstep(0.05, 0.95, _tail))
	_flash.set_shader_parameter(&"cell", 10.0 * _tail)
	_flash.set_shader_parameter(&"fade", 0.78 * (1.0 - _tail))
	_light.light_energy = 1.18 * (1.0 - _tail) * (1.0 - _tail)
