@tool
extends Resource
## Interchangeable parts are measured in a flat drawing at 37 px finger
## diameter. All pose placement belongs to the shared phalanx resource.
const Fit = preload("res://lab/ring/middle_fit.gd")
@export var fit: Fit = preload("res://lab/ring/middle_fit.tres"):
	set(value):
		fit = value
		emit_changed()
@export var item_name := "Domani"
@export_range(2, 26, 0.25) var band_width := 13.0:
	set(value):
		band_width = value
		emit_changed()
## Leave empty for a plain metal band.
@export var face: Texture2D:
	set(value):
		face = value
		emit_changed()
## The central motif is rigid. Only the wings outside this part may turn away.
@export_range(0, 1, 0.01) var rigid_fraction := 1.0:
	set(value):
		rigid_fraction = value
		emit_changed()
@export var head_size := Vector2(23.0, 34.0):
	set(value):
		head_size = value
		emit_changed()
## Fraction of source image occupied by the setting.
@export var ink_extent := Vector2(0.671, 1.0):
	set(value):
		ink_extent = value
		emit_changed()

func bind_to(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter("fitted_band", fit != null)
	if fit == null:
		return
	var bones := PackedVector4Array()
	var profiles := PackedVector3Array()
	for i in 4:
		var bone := fit.frame(i)
		bones.append(Vector4(bone.origin.x, bone.origin.y, bone.x.x, bone.x.y))
		profiles.append(fit.wrap(i))
	paint.set_shader_parameter("finger_frames", bones)
	paint.set_shader_parameter("profiles", profiles)
	paint.set_shader_parameter("band_width", band_width)
	paint.set_shader_parameter("custom_face", face != null)
	paint.set_shader_parameter("face_sheet", face)
	paint.set_shader_parameter("ink_extent", ink_extent)
	paint.set_shader_parameter("rigid_fraction", rigid_fraction)
	paint.set_shader_parameter("head_size", head_size)
