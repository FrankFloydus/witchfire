extends Node3D


# The cast owns this node's transform and lifetime. Keep the paint and lights
# on the same clock as its collision sweep, including pause and early contact.
func set_front(width: float, height: float, travelled: float, power: float, reach: float) -> void:
	var crest: MeshInstance3D = $Crest
	crest.scale = Vector3(width, height, 1.0)
	var ink: ShaderMaterial = crest.material_override
	ink.set_shader_parameter(&"travelled", travelled)
	ink.set_shader_parameter(&"reach", reach)
	ink.set_shader_parameter(&"power", power)

	var left: OmniLight3D = $Mint
	var right: OmniLight3D = $Violet
	left.position.x = -width * 0.56
	right.position.x = width * 0.56
	var fade := 1.0 - smoothstep(reach * (5.0 / 6.0), reach, travelled)
	var energy := (0.55 + 0.48 * power + 0.36 * exp(-travelled)) * fade
	left.light_energy = energy
	right.light_energy = energy
