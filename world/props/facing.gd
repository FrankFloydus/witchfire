extends Node3D
## Rotate the visual around its floor contact. Never rotate its physics body.
@export_range(0.0, 1.0, 0.01) var follow_pitch := 0.24
@export_range(0.0, 65.0) var maximum_tilt := 17.0
@export_range(1.0, 50.0) var update_distance := 30.0

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or global_position.distance_squared_to(camera.global_position) > update_distance * update_distance:
		return
	var offset := camera.global_position - global_position
	var flat := Vector2(offset.x, offset.z).length()
	if flat < 0.001:
		return
	var limit := deg_to_rad(maximum_tilt)
	global_rotation = Vector3(-clampf(atan2(offset.y, flat) * follow_pitch, -limit, limit), atan2(offset.x, offset.z), 0.0)
