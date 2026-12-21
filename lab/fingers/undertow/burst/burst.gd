extends Node3D
## Spellbook assigns the world-space chest position after add_child().
## Read it once on the next physics tick, when a ray query is safe.

const PROBE := 12.0
const POOL_CLEARANCE := 0.009
const Palette := preload("res://game/abilities/undertow/undertow_palette.gd")

@onready var _pool: MeshInstance3D = $BloodPool
@onready var _pieces: GPUParticles3D = $FlyingRemains
@onready var _paint: AnimationPlayer = $Core/Timeline

func _ready() -> void:
	_pool.hide()
	# Fragments and their contact pass share the height in CUSTOM.w. Keep
	# the contact below the room until the first sample, even for one frame.
	_pieces.process_material = _pieces.process_material.duplicate()
	_pieces.process_material.set_shader_parameter(&"floor_drop", PROBE)

func set_magic(palette: Palette) -> void:
	# Snapshot only the magical sparks and light. The four blood passes
	# keep their painted reds, even after the player changes spells.
	$Radiance.light_color = palette.light
	var shards: QuadMesh = $HotShards.draw_pass_1.duplicate()
	shards.material = shards.material.duplicate()
	palette.paint(shards.material, &"ember", &"edge")
	$HotShards.draw_pass_1 = shards

func _process(delta: float) -> void:
	# A physics kill can land at the end of a render frame longer than the
	# entire clip. Show its first stroke before advancing at full speed.
	if is_zero_approx(_paint.current_animation_position):
		delta = minf(delta, 1.0 / 60.0)
	_paint.advance(delta)
	if not _paint.is_playing():
		set_process(false)

func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	var chest := global_position
	var down := PhysicsRayQueryParameters3D.create(chest, chest + Vector3.DOWN * PROBE, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(down)
	if floor_hit.is_empty():
		return
	var drop: float = chest.y - floor_hit.position.y
	_pieces.process_material.set_shader_parameter(&"floor_drop", drop)
	_pool.position.y = POOL_CLEARANCE - drop
	_pool.show()
