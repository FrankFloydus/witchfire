extends StaticBody3D
## A stationary practice target, independent of monster health, loot and AI.
var total_damage := 0
var _recoil := 0.0
var _ice: MultiMeshInstance3D
var frozen: bool:
	get:
		return _ice != null and _ice.is_physics_processing()

func _ready() -> void:
	set_process(false)

func take_hit(damage: int, _point: Vector3) -> void:
	total_damage += damage
	_recoil = 1.0
	set_process(true)

func apply_freeze(point: Vector3, right: bool, duration: float) -> void:
	if not is_finite(duration) or duration <= 0.:
		return
	if not _ice:
		_ice = preload("res://game/environments/training_ground/VFX_Frozen_TrainingDummy.tscn").instantiate()
		$Effigy.add_child(_ice)
	_ice.bind_ice($Effigy/Effigy, point, right, duration)

func _process(delta: float) -> void:
	_recoil = move_toward(_recoil, 0., delta / .16)
	$Effigy.rotation.x = -.019 * sin(PI * _recoil)
	if _recoil == 0.:
		set_process(false)
