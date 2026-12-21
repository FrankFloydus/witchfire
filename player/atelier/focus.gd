extends Node3D
## Persistent effects and a single victim belong to one wrist, even with two beams.

@onready var beam = $Beam
@onready var jet = $Beam/Jet
@onready var captive = $Captive
@onready var veil = $Veil
var emitting := false
var strength := 1.0
var guarding := false
var flare := 0.0
var _lift := 0.0

func tint(palette) -> void:
	# The original jet shares its materials between instances.
	for light in [$Beam/Glow, $Beam/Impact]:
		light.light_color = palette.light
		light.add_to_group(&"choir_dynamic")
	var stream: MeshInstance3D = $Beam/Jet/Stream
	stream.material_override = stream.material_override.duplicate()
	palette.paint(stream.material_override)
	stream.material_override.set_shader_parameter(&"glint", palette.jet_glint)
	var flakes: QuadMesh = $Beam/Jet/Embers.draw_pass_1.duplicate()
	flakes.material = flakes.material.duplicate()
	$Beam/Jet/Embers.draw_pass_1 = flakes
	$Beam/Jet/Contact/Spray.draw_pass_1 = flakes
	for mat in [flakes.material, $Beam/Jet/Contact/Bloom.material_override, $Veil/Knot.material_override]:
		palette.paint(mat, &"primary", &"secondary")
	var cord: ShaderMaterial = $Veil/Lower.material_override
	palette.paint(cord)
	cord.set_shader_parameter(&"glint", palette.cord_glint)
	$Veil/Glow.light_color = palette.light

func clear() -> void:
	guarding = false
	emitting = false
	flare = 0.0
	captive.release_target(true)
	veil.clear()
	beam.clear()
	$Seize.stop()
	$Crack.stop()

func catch_target(hero, other) -> void:
	_lift = 0.0
	$Seize.play()
	# Two casts must never own the same enemy, including while it falls.
	var eye: Camera3D = hero.eye
	var hit := _aim(eye, captive.reach)
	if other.captive._body and hit.get("collider") == other.captive._body:
		return
	captive.capture(hero)

func crush(lethal: bool) -> void:
	$Seize.stop()
	$Crack.play()
	if is_instance_valid(captive.target):
		var spot: Vector3 = captive.target.get_node("Chest").global_position
		var damage: int = captive.damage
		if lethal:
			captive.damage = captive.target.hp
		if captive.crush():
			veil.burst(spot)
		else:
			veil.clear()
		captive.damage = damage
	else:
		veil.clear()

func _aim(eye: Camera3D, distance: float) -> Dictionary:
	var origin := eye.global_position
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(origin, origin - eye.global_basis.z * distance, 3))

func advance(delta: float) -> void:
	flare = move_toward(flare, 0., delta * 4.2)
	if is_instance_valid(captive.target):
		_lift = minf(1., _lift + delta / .31)
		if captive.lift(_lift):
			veil.drive(captive.target.get_node("Chest").global_position, _lift * .8)
		else:
			veil.clear()
	elif veil.visible and not veil.is_processing():
		veil.clear()
