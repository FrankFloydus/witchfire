extends Node3D
## Scene-local projected soot. Both wrists and every flight share one budget.
const MARK := preload("res://game/abilities/shared/scorch/VFX_Scorch_Mark.tscn")
const LIMIT := 96
const LIFE := 16.

class Stamp:
	var mesh: MeshInstance3D
	var age := 0.

var _active: Array[Stamp] = []
var _spare: Array[Stamp] = []
var _turn := 0.

func _take() -> Stamp:
	if not _spare.is_empty():
		return _spare.pop_back()
	if _active.size() == LIMIT:
		return _active.pop_front()
	var fresh := Stamp.new()
	fresh.mesh = MARK.instantiate()
	add_child(fresh.mesh)
	return fresh

func stamp(point: Vector3, normal: Vector3, size: float, paint: ShaderMaterial) -> void:
	var mark: Stamp
	for live in _active:
		if live.mesh.global_position.distance_squared_to(point) > .09 * .09:
			continue
		if live.mesh.global_basis.z.normalized().dot(normal) > .96:
			mark = live
			break
	if mark:
		_active.erase(mark)
		# Rekindle the mark without changing the brush, or shrinking a bolt to a dot.
		size = maxf(size, mark.mesh.scale.x)
	else:
		mark = _take()
		_turn = fposmod(_turn + 2.4, TAU)
		var up := Vector3.RIGHT if absf(normal.y) > .98 else Vector3.UP
		var basis := Basis.looking_at(normal, up, true).rotated(normal, _turn)
		mark.mesh.global_transform = Transform3D(basis, point)
	var cold: Vector3 = paint.get_shader_parameter(&"primary")
	var hot: Vector3 = paint.get_shader_parameter(&"secondary")
	mark.mesh.scale = Vector3(size, size, .16)
	mark.mesh.set_instance_shader_parameter(&"ink", cold.lerp(hot, .35))
	mark.mesh.set_instance_shader_parameter(&"age", 0.)
	mark.mesh.show()
	mark.age = 0.
	_active.append(mark)
	set_process(true)

func _process(delta: float) -> void:
	for i in range(_active.size() - 1, -1, -1):
		var mark := _active[i]
		var cooling := mark.age < 1.75
		mark.age += delta
		if mark.age >= LIFE:
			mark.mesh.hide()
			_spare.append(mark)
			_active.remove_at(i)
		elif cooling or mark.age > LIFE - 3.:
			mark.mesh.set_instance_shader_parameter(&"age", mark.age)
	if _active.is_empty():
		set_process(false)
