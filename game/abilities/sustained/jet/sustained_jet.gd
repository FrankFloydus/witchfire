extends Node3D
## World-space endpoints. Local +Z of Contact faces away from the surface.
## Only the artwork has a tail. Stopping damage is the caster's responsibility.

@export_range(0.03, 0.3) var ignition_seconds := 0.085
@export_range(0.03, 0.3) var release_seconds := 0.145
@export_range(0.4, 2.4) var contact_size := 1.48

@onready var _stream: MeshInstance3D = $Stream
@onready var _embers: GPUParticles3D = $Embers
@onready var _contact: Node3D = $Contact
@onready var _bloom: MeshInstance3D = $Contact/Bloom
@onready var _spray: GPUParticles3D = $Contact/Spray
@onready var _plume: ShaderMaterial = _bloom.material_override

var _elapsed := 0.0
var _strength := 0.0
var _front := 0.0
var _cut := 1.0
var _heat := 0.0
var _roll := 0.0

func _ready() -> void:
	clear()

func clear() -> void:
	hide()
	_contact.hide()
	set_physics_process(false)
	_front = 0.0
	_cut = 1.0
	_heat = 0.0
	for sparks: GPUParticles3D in [_embers, _spray]:
		sparks.restart()
		sparks.emitting = false

func drive(origin: Vector3, tip: Vector3, normal: Vector3, power: float, delta: float) -> void:
	var burning := power > 0.0 and not origin.is_equal_approx(tip)
	if not burning and not visible:
		return
	_elapsed += delta
	if burning:
		show()
		_strength = clampf(power, 0.0, 1.0)
		_front = minf(1.0, _front + delta / ignition_seconds)
		_cut = 0.0
		var line := tip - origin
		var axis := line.normalized()
		var basis_to_tip := _facing(-axis).scaled_local(Vector3(1.0, 1.0, line.length()))
		_stream.global_transform = Transform3D(basis_to_tip, origin)
		_embers.global_transform = Transform3D(_facing(axis), origin)
	else:
		_cut = minf(1.0, _cut + delta / release_seconds)
		if _cut >= 1.0:
			clear()
			return
	_embers.emitting = burning
	_stream.set_instance_shader_parameter(&"age", _elapsed)
	_stream.set_instance_shader_parameter(&"pressure", _strength)
	_stream.set_instance_shader_parameter(&"front", _front)
	_stream.set_instance_shader_parameter(&"cut", _cut)
	_touch(tip, normal, burning and _front >= 0.9 and not normal.is_zero_approx(), delta)

func _facing(axis: Vector3) -> Basis:
	return Basis.looking_at(axis, Vector3.RIGHT if absf(axis.y) > 0.98 else Vector3.UP, true)

func _touch(tip: Vector3, normal: Vector3, touching: bool, delta: float) -> void:
	set_physics_process(touching)
	_spray.emitting = touching
	if touching:
		var n := normal.normalized()
		_contact.global_transform = Transform3D(_facing(n), tip + n * 0.016)
		if not _contact.visible:
			_roll = 0.0
			_contact.show()
			_plume.set_shader_parameter(&"rim_plane", Vector4.ZERO)
		_heat = _strength
		_roll += delta
		var eye := get_viewport().get_camera_3d()
		var diameter := minf(contact_size, eye.global_position.distance_to(tip) * 0.29) if eye else contact_size
		_bloom.scale = Vector3.ONE * diameter * (1.0 + 0.065 * sin(_elapsed * 27.0))
	elif _heat > 0.0:
		_heat = maxf(0.0, _heat - delta / release_seconds)
	if _heat <= 0.0:
		_contact.hide()
		return
	# Stagger two rolls of the existing painted surge at each contact. The
	# material handles frame blending and anchors both roots on the surface.
	var cell := 3.65 + 1.05 * sin(_elapsed * 21.3) + 0.58 * sin(_elapsed * 35.1)
	cell = lerpf(0.0, cell, smoothstep(0.0, 0.085, _roll))
	if not touching:
		cell = lerpf(10.0, cell, _heat)
	_plume.set_shader_parameter(&"cell", cell)
	_plume.set_shader_parameter(&"brush", Vector2(0.32 * sin(_elapsed * 9.4), 1.0))
	_plume.set_shader_parameter(&"fade", 0.63 * _heat)

func _physics_process(_delta: float) -> void:
	# Fold the billboard at an adjacent wall or floor, as in Spellbook.
	# These short probes only affect the contact shader.
	var start := _contact.global_position
	var frame := _contact.global_basis
	var radius := 0.45 * _bloom.scale.x
	var plane := Vector4.ZERO
	var space := get_world_3d().direct_space_state
	for axis: Vector3 in [frame.x, -frame.x, frame.y, -frame.y]:
		var query := PhysicsRayQueryParameters3D.create(start, start + axis * radius, 1)
		var edge := space.intersect_ray(query)
		if not edge.is_empty() and absf(edge.normal.dot(frame.z)) < 0.88:
			var n: Vector3 = edge.normal
			plane = Vector4(n.x, n.y, n.z, -n.dot(edge.position))
			radius = start.distance_to(edge.position)
	_plume.set_shader_parameter(&"rim_plane", plane)
