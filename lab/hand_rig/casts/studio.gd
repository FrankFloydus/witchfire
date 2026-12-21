extends SubViewport
## Orthographic source for the two 50 fps cast sheets. No gameplay or UI.

const Layout := preload("res://lab/hand_rig/casts/sprites.gd")

@export var paint: Material
@export var emerald: Material
@onready var player: AnimationPlayer = $LeftHand/AnimationPlayer
@onready var arm: Skeleton3D = $LeftHand/Sorceress/Skeleton3D
@onready var ring: MeshInstance3D = $LeftHand/Sorceress/Skeleton3D/Emerald
@onready var camera: Camera3D = $Camera
var _meshes: Array[MeshInstance3D] = []
var _black := _flat(Color.BLACK)
var _white := _flat(Color.WHITE)
var _bones := PackedInt32Array()
var _tips := PackedVector3Array()


func _ready() -> void:
	for node in arm.get_children():
		if node is MeshInstance3D:
			_meshes.append(node)
	set_matte(false)


func set_matte(enabled: bool) -> void:
	for mesh in _meshes:
		if mesh == ring:
			mesh.material_override = _white if enabled else emerald
		else:
			mesh.material_override = _black if enabled else paint


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func bind_tips() -> bool:
	_bones.clear()
	_tips.clear()
	for digit in Layout.DIGITS:
		var claw := arm.get_node_or_null("Claw_" + digit) as MeshInstance3D
		var bone := arm.find_bone("%s.03.L" % digit)
		if not claw or not claw.skin or bone < 0:
			push_error("Missing distal claw or attachment for %s." % digit)
			return false
		# Each claw has a single rigid weight. Use its inverse bind matrix
		# to locate the narrow end cap in distal bone coordinates.
		var surface := claw.mesh.surface_get_arrays(0)
		var bind: int = surface[Mesh.ARRAY_BONES][0]
		var inverse := claw.skin.get_bind_pose(bind)
		var points: PackedVector3Array = inverse * surface[Mesh.ARRAY_VERTEX]
		var farthest := 0.0
		for p in points:
			farthest = maxf(farthest, p.length())
		var center := Vector3.ZERO
		var count := 0
		for p in points:
			if p.length() >= farthest - 0.0007:
				center += p
				count += 1
		if count == 0:
			return false
		_bones.append(bone)
		_tips.append(center / count)
	return true


func fingertips() -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in _bones.size():
		var pose := arm.get_bone_global_pose(_bones[i])
		var world := arm.to_global(pose * _tips[i])
		result.append(camera.unproject_position(world) - Vector2(Layout.WRIST))
	return result
