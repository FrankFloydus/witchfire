extends Node3D
## Performance Lab only. Run Play's real death scene with the same controls
## for each comparison. The caller owns the measurement and cleanup clocks.
const SCENE := preload("res://game/abilities/shared/frozen/shatter/VFX_Frozen_Shatter.tscn")
const Burst := preload("res://game/abilities/shared/frozen/shatter/frozen_shatter.gd")
const CRACK := preload("res://game/abilities/shared/frozen/audio/SFX_Frozen_Death.wav")
const MAX_ACTORS := 50
const FULL := 1000
const LIMIT := 5000

var created := 0
var reused := 0
var particles := 0
var active_count: int:
	get: return _active.size()
var idle_count: int:
	get: return _idle.size()

var _active: Array[Burst] = []
var _idle: Array[Burst] = []
var _count := 0
var _pooling := false
var _sound := false
var _lights := false
var _slivers := 0
var _powder := 0

static func per_enemy(count: int, budget: bool) -> int:
	if count <= 0:
		return 0
	return mini(FULL, floori(float(LIMIT) / count)) if budget else FULL

func begin_wave(count: int, pooling: bool, budget: bool, sound: bool, lights: bool) -> void:
	clear_wave()
	created = 0
	reused = 0
	particles = 0
	_count = clampi(count, 0, MAX_ACTORS)
	_pooling = pooling
	_sound = sound
	_lights = lights
	# All victims in this batch split the same budget. Thin powder more
	# aggressively than the large slivers. The painted plates always stay intact.
	var total := per_enemy(_count, budget)
	_slivers = roundi(104. * sqrt(float(total) / FULL))
	_powder = total - _slivers

func burst(at: Vector3, victim: Node3D) -> void:
	if active_count >= _count:
		push_error("Shatter exceeded the declared wave size")
		return
	var effect: Burst
	if _pooling and not _idle.is_empty():
		effect = _idle.pop_back()
		reused += 1
	else:
		effect = SCENE.instantiate()
		created += 1
		add_child(effect)
	var slot := active_count
	_active.append(effect)
	effect.transform = Transform3D(Basis.IDENTITY, to_local(at))
	effect.process_mode = Node.PROCESS_MODE_INHERIT
	effect.show()
	effect._age = 0.
	effect._landed = false
	effect._ink.set_shader_parameter(&"age", 0.)
	effect._ink.set_shader_parameter(&"ground", -8.)
	var flash := effect.get_node("Flash") as OmniLight3D
	flash.visible = _lights
	flash.light_energy = 3.35
	# break_apart starts its own spatial player, so remove the stream before
	# dispatch in silent runs. A recycled player may change mode on each wave.
	var crack := effect.get_node("Crack") as AudioStreamPlayer3D
	crack.stream = CRACK if _sound else null
	# All voices start on the same audio block. Keep their combined gain bounded.
	crack.volume_db = -4.5 - linear_to_db(float(_count))
	_configure(effect.get_node("Slivers"), _slivers, 9137 + slot)
	_configure(effect.get_node("Powder"), _powder, 30133 + slot)
	effect.break_apart(victim)
	# Match fracture patterns by victim order, independent of pool order.
	effect._ink.set_shader_parameter(&"seed", fposmod(9.71 + slot * 14.13, 37.))
	particles += _slivers + _powder

func _configure(emitter: GPUParticles3D, amount: int, pattern: int) -> void:
	if emitter.amount != amount:
		emitter.amount = amount
	emitter.use_fixed_seed = true
	emitter.seed = pattern

func clear_wave() -> void:
	for effect in _active:
		effect.hide()
		effect.get_node("Crack").stop()
		effect.get_node("Powder").emitting = false
		effect.get_node("Slivers").emitting = false
		effect.process_mode = Node.PROCESS_MODE_DISABLED
		if _pooling:
			_idle.append(effect)
		else:
			effect.queue_free()
	_active.clear()
	_count = 0

func purge() -> void:
	clear_wave()
	for effect in _idle:
		effect.queue_free()
	_idle.clear()
	created = 0
	reused = 0
	particles = 0
