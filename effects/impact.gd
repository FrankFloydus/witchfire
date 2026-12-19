extends Node3D
## Offsets the brushwork of consecutive hits without changing collision,
## the launch direction of the fragments, or the game's random sequence.
@export_range(0.0, 0.6) var variation_radians := 0.34
static var _phase := 0.0

func _ready() -> void:
	_phase = fposmod(_phase + 0.61803398875, 1.0)
	var twist := (_phase * 2.0 - 1.0) * variation_radians
	var brush := Vector2(twist, -1.0 if _phase < 0.5 else 1.0)
	for layer: MeshInstance3D in [$Bloom, $Afterfire]:
		layer.material_override.set_shader_parameter(&"brush", brush)
	# Spellbook tests the adjacent face after placing the scene. Both meshes
	# receive that plane before their first draw.
	_transfer_plane.call_deferred()

func _transfer_plane() -> void:
	var plane = $Bloom.material_override.get_shader_parameter(&"rim_plane")
	if plane is Vector4:
		$Afterfire.material_override.set_shader_parameter(&"rim_plane", plane)
