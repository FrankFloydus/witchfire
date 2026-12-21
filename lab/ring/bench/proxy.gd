extends SubViewportContainer

signal rotated(roll_delta: float, tilt_delta: float)

@export_range(0.1, 2.0, 0.01) var degrees_per_pixel := 0.66
@export_range(3.6, 6.0, 0.05) var field_height := 4.5
@onready var bone: Node3D = $Studio/Bone
@onready var shank: Node3D = $Studio/Bone/Shank
@onready var mount: Node3D = $Studio/Bone/Mount
@onready var seat: Node3D = $Studio/Bone/Mount/Seat
@onready var lens: Camera3D = $Studio/Lens
var _sign := 1.0
var _drag := false

func _ready() -> void:
	resized.connect(_frame)
	_frame()
	# Keep all input on the container, including a drag released outside its rect.
	$Studio.gui_disable_input = true
	if "mouse_target" in self:
		set("mouse_target", true)
	visibility_changed.connect(_cancel_drag)

func _cancel_drag() -> void:
	_drag = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_drag()

func _frame() -> void:
	lens.size = field_height * maxf(1.0, size.y / maxf(size.x, 1.0))

func update_fit(fit: Resource, pose: int, right_hand: bool, design: Resource) -> void:
	if not is_node_ready():
		await ready
	_sign = -1.0 if right_hand else 1.0
	bone.visible = fit != null
	if not bone.visible:
		return
	var i := clampi(pose, 0, 3)
	var local: Transform2D = fit.frame(i)
	var profile: Vector3 = fit.wrap(i)
	# Mirroring the art and roll separately keeps the basis right-handed.
	var pitch := deg_to_rad(clampf(profile.z, -80.0, 80.0))
	var roll := _sign * deg_to_rad(clampf(profile.y, -89.0, 89.0))
	var along := Vector3(_sign * local.x.x, -local.x.y, 0.0)
	var across := Vector3(along.y, -along.x, 0.0)
	bone.basis = Basis(across, along, Vector3.BACK) * Basis(Vector3.RIGHT, -pitch)
	mount.rotation.y = roll
	shank.visible = design != null
	mount.visible = design != null and design.face != null
	var width: float = design.band_width / 18.5 if design else 0.0
	shank.scale.y = maxf(width, 0.001)
	$Studio/Bone/Phalanx.material_override.set_shader_parameter("half_band", width * 0.5 if design else -2.0)
	if not mount.visible:
		return
	for plate in seat.get_children():
		var ink: ShaderMaterial = plate.material_override
		ink.set_shader_parameter("ink", design.face)
		ink.set_shader_parameter("span", design.head_size / 18.5)
		ink.set_shader_parameter("extent", design.ink_extent)
		ink.set_shader_parameter("rigid", design.rigid_fraction)
		ink.set_shader_parameter("sign_x", _sign)
		ink.set_shader_parameter("roll", roll)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
		accept_event()
	elif _drag and event is InputEventMouseMotion:
		var step: Vector2 = event.relative * degrees_per_pixel
		rotated.emit(step.x * _sign, -step.y)
		accept_event()
