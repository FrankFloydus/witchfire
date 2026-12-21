extends Node3D
## Aim from the eye, then trace from the painted hand to stop at cover.
## Damage lives in physics. Light, sound and the painted plume follow the grip.
signal scorched(target: Node, point: Vector3)
signal damage_dealt(amount: int)

const CastContext := preload("res://framework/abilities/casting/cast_context.gd")
const HitContext := preload("res://framework/combat/hits/hit_context.gd")

@export_range(1., 16., .1, "suffix:m") var reach := 7.5
@export_range(.12, 1., .01, "suffix:s") var tick_interval := .34
@export_range(1, 5) var damage := 1
@export_range(.0, 1., .01, "suffix:m") var spread := .42
@export_range(.35, 1.1, .01, "suffix:m") var palm_depth := .74
@export_range(0., 4., .05) var path_light := .80
@export_range(0., 4., .05) var impact_light := 1.25

@onready var jet := $Jet
@onready var _glow: OmniLight3D = $Glow
@onready var _impact: OmniLight3D = $Impact
@onready var _roar: AudioStreamPlayer = $Roar
@onready var _volume: float = _roar.volume_db
var combat := preload("res://framework/combat/hits/hit_resolver.gd").new()
var _cast: CastContext
var _legacy_side := ""
var _hero
var _grip
var _release: Marker2D
var _scorches
var _stroke: Array[Dictionary] = []
var _check_button := true
var _lit := false
var _next_tick := 0.
var _age := 0.
var _depth := 0.
var _clock := 0.
var tip := Vector3.ZERO
var normal := Vector3.ZERO
var origin := Vector3.ZERO

func bind(hero, grip, right_hand := false) -> void:
	var hand: Node2D = hero.hands.right if right_hand else hero.hands.left
	bind_emitter(hero, grip, hand.get_node("Wrist/ReleasePoint"))
	_legacy_side = "right" if right_hand else "left"
	_check_button = true

## Independent wrists already gate emission on their respective buttons.
func bind_emitter(hero, grip, point: Marker2D, cast: CastContext = null) -> void:
	_cast = cast
	_legacy_side = ""
	_hero = hero
	_grip = grip
	_release = point
	_scorches = hero.get_node_or_null("../Spells/Scorches")
	_check_button = false

func stop() -> void:
	_stamp_path()
	_depth = 0.
	_age = 0.
	if _lit:
		_lit = false
		$Ignite.stop()
		$Snuff.play()

func clear() -> void:
	_stroke.clear()
	_lit = false
	_depth = 0.
	_age = 0.
	_glow.light_energy = 0.
	_impact.light_energy = 0.
	jet.clear()
	$Ignite.stop()
	$Snuff.stop()
	_roar.stop()

func _ray(a: Vector3, b: Vector3, mask := 3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask))

func _stamp_path() -> void:
	# Flush the final contact samples when leaving a wall between damage ticks.
	for contact in _stroke:
		_scorches.stamp(contact.position, contact.normal, .49, $Jet/Contact/Bloom.material_override)
	_stroke.clear()

func _physics_process(delta: float) -> void:
	_next_tick = maxf(0., _next_tick - delta)
	if not _grip or not _grip.emitting:
		_stamp_path()
		return
	var eye: Camera3D = _hero.eye
	var start := eye.global_position
	var forward := -eye.global_basis.z
	var hit := _ray(start, start + forward * reach)
	tip = hit.get("position", start + forward * reach)
	var distance := start.distance_to(tip)
	var mark := _release.global_position
	_depth = minf(palm_depth, distance * .50)
	var palm := eye.project_position(mark, _depth)
	var cover := _ray(start, palm, 1)
	if not cover.is_empty():
		_depth *= .85 * start.distance_to(cover.position) / maxf(.001, start.distance_to(palm))
		palm = eye.project_position(mark, _depth)
	# A wall beside the wrist can be closer than the target under the reticle.
	var obstruction := _ray(palm, tip + forward * .015)
	if not obstruction.is_empty():
		hit = obstruction
		tip = hit.position
	normal = hit.get("normal", Vector3.ZERO)
	_age += delta
	if (_check_button and not (_hero._buttons & 2)) or _age < jet.ignition_seconds:
		return
	# Save the actual path between damage ticks. A straight line between the
	# endpoints could cross a doorway, pass through cover or cut a corner.
	if _scorches and hit.get("collider") is StaticBody3D and not normal.is_zero_approx() \
			and not hit.collider.is_in_group(&"training_dummy"):
		if _next_tick <= 0. or _stroke.is_empty() or tip.distance_to(_stroke.back().position) >= .115:
			_stroke.append(hit)
	else:
		_stamp_path()
	if _next_tick > 0.:
		return
	_next_tick = tick_interval
	_stamp_path()
	var seen := {}
	_scorch(hit, seen, palm)
	if spread <= 0.:
		return
	# The far edge of the flame can brush a second enemy. Every ray stops at
	# its first obstacle and overlapping rays may never stack on one enemy.
	var radius := spread * minf(1., start.distance_to(tip) / reach)
	for axis in [eye.global_basis.x, -eye.global_basis.x, eye.global_basis.y, -eye.global_basis.y]:
		_scorch(_ray(palm, tip + axis * radius), seen, palm)

func _scorch(hit: Dictionary, seen: Dictionary, palm: Vector3) -> void:
	if hit.is_empty():
		return
	var target: Node = hit.collider
	if seen.has(target) or target.is_queued_for_deletion():
		return
	var dummy := target.is_in_group(&"training_dummy")
	if not dummy and not target.is_in_group(&"enemies"):
		return
	seen[target] = true
	var direction := palm.direction_to(hit.position)
	var context := HitContext.new(_cast, hit, damage, "stream", direction)
	if not _cast:
		context.source_id = _hero.get_instance_id()
		context.side = _legacy_side
	var result := combat.resolve(context)
	if result.dealt > 0:
		damage_dealt.emit(result.dealt)
	if not dummy:
		scorched.emit(target, hit.position)

func _process(delta: float) -> void:
	if not _grip:
		return
	var live: bool = _grip.emitting and _depth > 0.
	if not live and not _lit and not jet.visible and not _roar.playing:
		_glow.light_energy = 0.
		_impact.light_energy = 0.
		return
	_clock += delta
	if live and not _lit:
		_lit = true
		$Snuff.stop()
		$Ignite.play()
		if not _roar.playing:
			_roar.volume_db = -54.
			_roar.play()
	elif not live and _lit:
		stop()
	var power: float = _grip.strength if live else 0.
	if live:
		# Use the lens for the visible origin only. Stick to the marker even
		# while the other hand kicks the camera or the FoV changes.
		var camera := get_viewport().get_camera_3d()
		origin = camera.project_position(_release.global_position, _depth)
		_glow.global_position = origin.lerp(tip, .36)
		_impact.global_position = tip + normal * .32
	jet.drive(origin, tip, normal, power, delta)
	var pulse := power * (1. + .095 * sin(23. * _clock) + .065 * sin(39.2 * _clock))
	_glow.light_energy = move_toward(_glow.light_energy, path_light * pulse, delta * 11.)
	var contact := 0. if normal.is_zero_approx() else impact_light * pulse * smoothstep(.03, .14, _age)
	_impact.light_energy = move_toward(_impact.light_energy, contact, delta * 15.)
	if _roar.playing:
		_roar.volume_db = move_toward(_roar.volume_db, _volume if live else -55., 375. * delta)
		if not live and _roar.volume_db <= -54.:
			_roar.stop()
