extends Resource
## The original spell's painted hues drive every pass on this wrist.
@export var source: ShaderMaterial
@export var light: Color
@export var cord_glint: Vector3
@export var jet_glint: Vector3

func paint(material: ShaderMaterial, low := &"cold", high := &"hot") -> void:
	material.set_shader_parameter(low, source.get_shader_parameter(&"cold"))
	material.set_shader_parameter(high, source.get_shader_parameter(&"hot"))
