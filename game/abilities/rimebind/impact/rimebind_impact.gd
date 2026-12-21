extends "res://game/abilities/shared/spell_impact.gd"
## Small painted chips ride the inherited cloud. The large broken facets
## tumble independently, bounce on architecture and melt in one draw call.
const Shard := preload("res://game/abilities/shared/frozen/ice_shard.gd")
const PIECES := 16
@export var right := false

class Fragment:
	var position := Vector3.ZERO
	var velocity: Vector3
	var rotation: Basis
	var axis: Vector3
	var spin: float
	var scale: Vector3
	var lifetime: float

var _fragments: Array[Fragment] = []
var _age := 0.
var _ray := PhysicsRayQueryParameters3D.new()
@onready var shards := $Shards as MultiMeshInstance3D

func _ready() -> void:
	super()
	var accent := Shard.VIOLET if right else Shard.MINT
	var tint := Color(accent.x, accent.y, accent.z)
	$Radiance.light_color = tint.lerp(Color.SKY_BLUE, .58)
	$Bloom.material_override.set_shader_parameter(&"curl", .21 if right else -.21)
	# The original particle quad is shared with fire spells. Both ice
	# emitters receive the same private copy so they cannot retint a later hit.
	var chip := $Sparks.draw_pass_1.duplicate() as QuadMesh
	chip.material = chip.material.duplicate()
	$Sparks.draw_pass_1 = chip
	$Spray.draw_pass_1 = chip
	for ink: ShaderMaterial in [$Bloom.material_override, $Afterfire.material_override, chip.material]:
		ink.set_shader_parameter(&"primary", accent)
		ink.set_shader_parameter(&"secondary", Shard.FROST)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = Shard.mesh(right)
	batch.instance_count = PIECES
	batch.visible_instance_count = 0
	shards.multimesh = batch
	_ray.collision_mask = 1

func _break_ice() -> void:
	# The Spellbook orients +Z out of the hit surface after adding this scene.
	# Two unequal fans leave a gap over the victim's face.
	var rng := RandomNumberGenerator.new()
	var brush: Vector2 = $Bloom.material_override.get_shader_parameter(&"brush")
	rng.seed = hash(brush)
	for i in PIECES:
		var part := Fragment.new()
		var side := brush.y if i % 3 else -brush.y
		var across := rng.randf_range(1.1, 4.65) * side
		var lift := rng.randf_range(-1.85, 2.85) + across * brush.y * .38
		var speed := rng.randf_range(.85, 3.35)
		part.velocity = Vector3(across, lift, speed)
		part.position = part.velocity * .01
		part.rotation = Basis(Quaternion(Vector3.UP, part.velocity.normalized()))
		part.axis = Vector3(rng.randf_range(-1., 1.), 1., rng.randf_range(-1., 1.)).normalized()
		part.spin = rng.randf_range(6.6, 22.8) * side
		var length := rng.randf_range(.21, .37) if i < 7 else rng.randf_range(.084, .185)
		part.scale = Vector3(rng.randf_range(.66, 1.33), 1., rng.randf_range(.72, 1.45)) * length
		part.lifetime = rng.randf_range(.54, .93)
		_fragments.append(part)
	shards.multimesh.visible_instance_count = PIECES

func _physics_process(delta: float) -> void:
	if _fragments.is_empty():
		_break_ice()
	_age += delta
	var gravity := global_basis.inverse() * Vector3.DOWN * 13.8
	var space := get_world_3d().direct_space_state
	var live := false
	for i in PIECES:
		var part := _fragments[i]
		if _age >= part.lifetime:
			shards.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY * .0001, part.position))
			continue
		live = true
		part.velocity += gravity * delta
		var step := part.velocity * delta
		_ray.from = to_global(part.position)
		_ray.to = to_global(part.position + step)
		var hit := space.intersect_ray(_ray)
		if hit.is_empty():
			part.position += step
		else:
			var normal: Vector3 = global_basis.inverse() * hit.normal
			part.position = to_local(hit.position) + normal * .018
			part.velocity = part.velocity.bounce(normal) * .38
		part.rotation = part.rotation.rotated(part.axis, part.spin * delta)
		var melt := 1. - smoothstep(.26, part.lifetime, _age)
		var basis_scaled := part.rotation.scaled_local(part.scale * maxf(.001, melt))
		shards.multimesh.set_instance_transform(i, Transform3D(basis_scaled, part.position))
	if not live:
		shards.hide()
		set_physics_process(false)
