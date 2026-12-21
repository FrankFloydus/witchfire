extends Node3D
## Projectile art and impacts are ordinary independent PackedScenes.
## This script owns flight and contact, never their visual node structure.
signal enemy_hit(enemy: Node, kind: StringName)
signal damage_dealt(amount: int, side: String, session: int)
signal camera_contact(point: Vector3, feedback: Dictionary)
signal struck
signal slain

const FROZEN_DEATH := preload("res://game/abilities/shared/frozen/shatter/VFX_Frozen_Shatter.tscn")
const DamageCalculator := preload("res://framework/combat/damage/damage_calculator.gd")
const HitContext := preload("res://framework/combat/hits/hit_context.gd")
const CastContext := preload("res://framework/abilities/casting/cast_context.gd")
const PressureWave := preload("res://framework/delivery/areas/pressure_wave.gd")

@export var spells: Array[Resource]
@export var shatter: PackedScene
@export var death_duration := 5.35
@export var half_power := 0.54
@export var full_power := 0.995
@export var half_damage := 2

class Flight:
	var sweep: PressureWave.Sweep
	var node: Node3D
	var velocity: Vector3
	var remaining: float
	var spell: Resource
	var damage: int
	var mask: int
	var side: String
	var session: int
	var feedback: Dictionary
	var emission: CastContext

var combat := preload("res://framework/combat/hits/hit_resolver.gd").new()
var _book := {}
var _flights: Array[Flight] = []
var _pending: Array[Array] = []

func _ready() -> void:
	for spell in spells:
		_book[spell.id] = spell

func cast(kind: StringName, source: Vector3, direction: Vector3, charge: float, eye: Vector3,
		side := "", session := -1, feedback: Dictionary = {}, emission: CastContext = null) -> void:
	# Hand release is an animation event. Physics queries run on a physics tick.
	_pending.append([kind, source, direction, charge, eye, side, session, feedback.duplicate(true), emission])

func shoot(source: Vector3, direction: Vector3) -> void:
	cast(&"enemy", source, direction, 0.0, source)

func _ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask))

func _orient(effect: Node3D, axis: Vector3, positive_z: bool) -> void:
	if not axis.is_zero_approx():
		effect.look_at(effect.global_position + axis, Vector3.RIGHT if absf(axis.y) > 0.98 else Vector3.UP, positive_z)

func _spawn(kind: StringName, source: Vector3, direction: Vector3, power: float, eye: Vector3,
		side: String, session: int, feedback: Dictionary, emission: CastContext = null) -> void:
	var spell: Resource = _book[kind]
	var hostile := kind == &"enemy"
	var mask := 5 if hostile else 3
	var far_point: Vector3 = eye + direction * spell.reach
	if not hostile:
		# The hand is displaced from the reticle. Never launch through nearby cover.
		var target := _ray(eye, far_point, mask)
		if not target.is_empty():
			far_point = target.position
		if eye.distance_to(far_point) < 1.1 or not _ray(eye, source, mask).is_empty():
			source = eye
	var path := source.direction_to(far_point)
	var flight := Flight.new()
	flight.side = side
	flight.session = session
	flight.feedback = feedback
	flight.emission = emission
	flight.mask = mask
	flight.node = spell.projectile.instantiate()
	add_child(flight.node)
	flight.node.global_position = source
	_orient(flight.node, path, false)
	flight.node.reset_physics_interpolation()
	flight.spell = spell
	flight.velocity = path * spell.speed
	flight.remaining = spell.reach
	flight.damage = DamageCalculator.projectile(spell, power, half_power, full_power, half_damage)
	if spell is PressureWave:
		flight.sweep = PressureWave.Sweep.new(spell, eye, power)
		flight.mask = 1 # Only solid scenery stops the travelling front.
	_flights.append(flight)

func _physics_process(delta: float) -> void:
	for request in _pending:
		_spawn.callv(request)
	_pending.clear()
	for i in range(_flights.size() - 1, -1, -1):
		var flight := _flights[i]
		var start := flight.node.global_position
		var step := flight.velocity * delta
		var distance := step.length()
		if flight.sweep:
			distance = minf(distance, flight.remaining)
			step = step.limit_length(distance)
		var end := start + step
		# An advancing actor can step over the last endpoint between ticks.
		# Accept that overlap only during flight, keeping the aiming rays outside.
		var ray := PhysicsRayQueryParameters3D.create(start, end, flight.mask)
		ray.hit_from_inside = true
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if flight.sweep:
			var space := get_world_3d().direct_space_state
			for contact in flight.sweep.contacts(space, flight.node, hit.get("position", end)):
				_contact(flight, contact)
		# Subtract the planned distance. A tiny last step can round back to start in world space.
		flight.remaining -= distance
		if hit.is_empty() and flight.remaining > 0.0:
			flight.node.global_position = end
			continue
		if not hit.is_empty():
			_contact(flight, hit)
		flight.node.queue_free()
		_flights.remove_at(i)

func _contact(flight: Flight, hit: Dictionary) -> void:
	# A wave may cross several targets before it reaches a wall.
	if not flight.feedback.is_empty():
		camera_contact.emit(hit.position, flight.feedback)
		flight.feedback = {}
	var collider: Node = hit.collider
	var kind: StringName = flight.spell.id
	var rime := kind in [&"rime_left", &"rime_right"]
	var path := flight.velocity.normalized()
	var normal: Vector3 = hit.normal
	if normal.length_squared() < 0.9:
		normal = -path
	if kind == &"enemy":
		if collider.has_method(&"take_hit"):
			collider.take_hit(flight.damage, hit.position)
	else:
		var mode := "wave" if flight.sweep else "projectile"
		var contact := HitContext.new(flight.emission, hit, flight.damage, mode, path)
		contact.normal = normal
		contact.payload = kind
		contact.session = flight.session
		if not flight.emission:
			# Direct payload calls from legacy scenes have no ability definition.
			if rime:
				contact.effects.append(preload("res://data/combat/effects/EFF_ApplyFrozen.tres").resolve())
			contact.side = flight.side if not flight.side.is_empty() else ("right" if kind == &"rime_right" else "")
			contact.spell_id = String(kind)
		var result := combat.resolve(contact)
		if result.dealt > 0:
			damage_dealt.emit(result.dealt, contact.side, contact.session)
			if result.target_kind == "enemy":
				enemy_hit.emit(collider, kind)
	var point: Vector3 = hit.position + normal * flight.spell.impact_offset
	var flash := _effect(flight.spell.impact, point, flight.spell.impact_duration)
	_orient(flash, normal, true)
	flash.reset_physics_interpolation()
	if not collider.has_method(&"take_hit"):
		_fold_at_edge(flash, point)
		if not rime and not flight.sweep and collider is StaticBody3D:
			$Scorches.stamp(hit.position, normal, 1.12 if kind == &"combined" else .85,
				flash.get_node("Bloom").material_override)
	# The ice impact carries its own sound.
	if not rime and (not flight.sweep or not flight.sweep.sounded):
		struck.emit()
		if flight.sweep:
			flight.sweep.sounded = true

func _fold_at_edge(flash: Node3D, point: Vector3) -> void:
	var bloom := flash.get_node_or_null("Bloom") as GeometryInstance3D
	if not bloom or not (bloom.material_override is ShaderMaterial):
		return
	var radius := 0.65
	var nearest := {}
	for axis: Vector3 in [flash.global_basis.x, -flash.global_basis.x, flash.global_basis.y, -flash.global_basis.y]:
		var side := _ray(point, point + axis * radius, 1)
		if not side.is_empty() and absf(side.normal.dot(flash.global_basis.z)) < 0.88:
			nearest = side
			radius = point.distance_to(side.position)
	if not nearest.is_empty():
		var n: Vector3 = nearest.normal
		bloom.material_override.set_shader_parameter(&"rim_plane", Vector4(n.x, n.y, n.z, -n.dot(nearest.position)))

func explode(at: Vector3) -> void:
	_effect(shatter, Vector3(at.x, 1.0, at.z), death_duration)
	slain.emit()

func shatter_frozen(at: Vector3, victim: Node3D) -> void:
	var burst := _effect(FROZEN_DEATH, at, 3.2)
	burst.break_apart(victim)
	slain.emit()

func _effect(scene: PackedScene, point: Vector3, duration: float) -> Node3D:
	var effect := scene.instantiate() as Node3D
	add_child(effect)
	effect.global_position = point
	get_tree().create_timer(duration, false).timeout.connect(effect.queue_free)
	return effect
