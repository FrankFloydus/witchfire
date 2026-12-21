extends CharacterBody3D

signal shoot(origin: Vector3, direction: Vector3)
signal died(at: Vector3)

const RIME := preload("res://game/abilities/shared/frozen/VFX_Frozen_Enemy.tscn")

const EnemyProfile := preload("res://framework/characters/enemy_profile.gd")

## Snapshot before tree entry so an individual spawn can override the shared defaults.
@export var profile: EnemyProfile:
	set(value):
		if not value or not value.pursuit or not value.attack:
			push_error("Enemy requires a profile with pursuit and attack")
			return
		profile = value
		max_hp = value.max_hp
		interrupt_threshold = value.interrupt_threshold
		speed = value.pursuit.speed
		awareness = value.pursuit.awareness
		stand_off = value.pursuit.stand_off
		sight_margin = value.pursuit.sight_margin
		abandon_margin = value.pursuit.abandon_margin
		arrival_radius = value.pursuit.arrival_radius
		attack_range = value.attack.attack_range
		melee_reach = value.attack.melee_reach
		melee_damage = value.attack.melee_damage
		initial_delay = value.attack.initial_delay
		cooldown = value.attack.cooldown

@export var active := false
## The scene supplies the nodes and animation tracks for this attack type.
@export var ranged := false
## Use the attack clip's Contact (Warden) or Release (Cantor) marker.
## Disable this option to follow the method key instead.
@export var follow_attack_marker := true

var max_hp: int
var interrupt_threshold: int
var speed: float
var awareness: float
var stand_off: float
var sight_margin: float
var abandon_margin: float
var arrival_radius: float
var attack_range: float
var melee_reach: float
var melee_damage: int
var initial_delay: float
var cooldown: float

@onready var hp := max_hp
@onready var _anim: AnimationPlayer = $AnimationPlayer
@onready var _sprite: Sprite3D = $Sprite3D
@onready var _chest: Marker3D = $Chest
@onready var _source: Marker3D = $AttackOrigin

var _player: CharacterBody3D
var _alert := false
var _wait := 0.0
var _windup := false
var _marker_time := -1.0
var _method_reached := false
var _aim := Vector3.ZERO
var _last_seen := Vector3.ZERO
var _elapsed := 0.0
var _phase := 0.0
var _flash := 0.0
var _rime
var winding_up: bool:
	get: return _windup
var frozen: bool:
	get: return _rime != null and _rime.active


func _init() -> void:
	profile = EnemyProfile.new()


func _ready() -> void:
	_anim.mixer_applied.connect(_after_pose)
	if ranged:
		_phase = global_position.x * 5.0 + global_position.z
		_sync_flow()
		_float_cantor()
	else:
		set_process(false)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash *= exp(-delta * 15.0)
		if _flash < 0.001:
			_flash = 0.0
			set_process(ranged)
		_sprite.set_instance_shader_parameter(&"flash", _flash)
	if ranged and not frozen:
		_elapsed += delta
		_float_cantor()


func _sync_flow() -> void:
	# The cloth keeps its phase when switching between drift and pursuit.
	_anim.seek(fposmod(_elapsed + 200.0 + absf(_phase) * 0.2, 2.4), true)


func _cantor_drift() -> float:
	return 0.118 + 0.08 * sin(_elapsed * 2.4 + _phase)


func _float_cantor() -> void:
	var cel := _sprite.frame
	var height := 2.36 * (440.0 if cel < 4 else 443.0) / 443.0
	var lunge := 0.0
	if cel == 5:
		lunge = sin(PI * clampf((_anim.current_animation_position - 0.94) / 0.33, 0.0, 1.0))
	_sprite.scale = Vector3(1.0 + 0.047 * lunge, height / 2.36 * (1.0 + 0.02 * lunge), 1.0)
	var center := _sprite.scale.y * 1.18 + _cantor_drift()
	_sprite.position.y = center
	_source.position.y = center + 0.237
	$CastLight.position.y = center
	$Gaze.visible = cel != 6
	$Gaze.position.y = center + height * 0.316
	$Gaze.scale = Vector3.ONE * (0.42 + 0.026 * sin(_elapsed * 4.8))
	$Gaze.set_instance_shader_parameter(&"brightness", 0.79 if cel == 4 else 0.46 + 0.085 * sin(_elapsed * 3.6))
	$Aura.visible = cel == 4
	if cel == 4:
		$Aura.position.y = center + 0.25
		$Aura.scale = Vector3.ONE * (0.89 + 0.15 * sin(_elapsed * 25.0))


func _physics_process(delta: float) -> void:
	if not active or hp <= 0 or frozen:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
		if not _player:
			return

	_wait -= delta
	if _anim.current_animation in [&"attack", &"hurt"]:
		return

	var player_feet := _player.global_position
	var gap := _flat_distance(player_feet)
	if not _alert and gap > awareness:
		return
	var visible_target := gap < awareness + sight_margin and _clear_to(player_feet)
	if visible_target:
		_last_seen = player_feet
		if not _alert:
			_alert = true
			_wait = initial_delay
			$Notice.play()
	elif not _alert:
		return
	elif gap > awareness + abandon_margin or _flat_distance(_last_seen) < arrival_radius:
		_alert = false
		_play(&"idle")
		return

	if visible_target and gap <= attack_range and _wait <= 0.0:
		# Commit to the position seen at wind-up. The player can dodge the bolt.
		_aim = player_feet + Vector3.UP * 1.25
		_windup = true
		_method_reached = false
		_marker_time = -1.0
		var clip := _anim.get_animation(&"attack")
		var marker := &"Release" if ranged else &"Contact"
		if follow_attack_marker and clip.has_marker(marker):
			_marker_time = clampf(clip.get_marker_time(marker), 0.0, clip.length)
		_play(&"attack")
		return

	var offset := _last_seen - global_position
	offset.y = 0.0
	var remaining := offset.length() - (stand_off if visible_target else 0.0)
	if remaining <= 0.005:
		_play(&"idle")
		return
	velocity = offset.normalized() * minf(speed, remaining / delta)
	move_and_slide()
	var pace := get_position_delta().length() / delta
	if pace < 0.02:
		_play(&"idle")
		return
	_play(&"walk")
	if not ranged:
		# One four-frame cycle covers 1.38 metres at the default walking pace.
		_anim.speed_scale = pace / 1.95


func _play(clip: StringName) -> void:
	if frozen or _anim.current_animation == clip:
		return
	velocity = Vector3.ZERO
	_anim.speed_scale = 1.0
	_anim.play(clip)
	if ranged and clip in [&"idle", &"walk"]:
		_sync_flow()


func _clear_to(feet: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(_chest.global_position, feet + Vector3.UP * 1.25, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _flat_distance(point: Vector3) -> float:
	var delta := point - global_position
	return Vector2(delta.x, delta.z).length()


# The method key supplies the fallback time when the named marker is absent.
func _release_attack() -> void:
	_method_reached = true


func _after_pose() -> void:
	# current_animation is cleared as the final frame is applied.
	if not _windup or hp <= 0 or not active or _anim.assigned_animation != &"attack":
		return
	if _marker_time >= 0.0:
		if _anim.current_animation_position + 0.000001 < _marker_time:
			return
	elif not _method_reached:
		return
	_windup = false
	_wait = cooldown
	$Release.play()
	if ranged:
		var origin := _source.global_position
		var facing := _aim - origin
		facing.y = 0.0
		origin += facing.normalized() * 0.135
		shoot.emit(origin, origin.direction_to(_aim))
	elif is_instance_valid(_player):
		var feet := _player.global_position
		if _flat_distance(feet) <= melee_reach and _clear_to(feet):
			_player.call(&"take_hit", melee_damage, feet + Vector3.UP * 1.25)


func _damage(damage: int) -> bool:
	if hp <= 0 or damage <= 0:
		return false
	hp = maxi(0, hp - damage)
	if hp == 0:
		hide()
		set_physics_process(false)
		died.emit(_chest.global_position)
		queue_free()
		return false
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	_alert = true
	if _player:
		_last_seen = _player.global_position
	return true


func take_hit(damage: int, point: Vector3) -> void:
	if not _damage(damage):
		return
	$Impact.global_position = point
	_flash = 0.89
	_sprite.set_instance_shader_parameter(&"flash", _flash)
	set_process(true)
	$Feedback.stop()
	$Feedback.play(&"flash")
	if frozen or (_windup and damage < interrupt_threshold):
		return
	_windup = false
	$Tell.stop()
	_anim.stop()
	_play(&"hurt")


func take_rime_hit(damage: int, point: Vector3, right: bool, duration := 2.4) -> void:
	# Apply HP loss without playing the ordinary hit flash before the freeze.
	if _damage(damage):
		apply_freeze(point, right, duration)


func apply_freeze(point: Vector3, right: bool, duration: float) -> void:
	if hp <= 0 or is_queued_for_deletion() or duration <= 0. or not is_finite(duration):
		return
	# Invalidate the committed attack before the next animation callback.
	_windup = false
	_method_reached = false
	_marker_time = -1.
	velocity = Vector3.ZERO
	_anim.stop(true)
	$Tell.stop()
	$Feedback.stop()
	$Impact.light_energy = 0.
	_flash = 0.
	_sprite.set_instance_shader_parameter(&"flash", 0.)
	set_process(ranged)
	if ranged:
		$Gaze.hide()
		$Aura.hide()
		$CastLight.light_energy = 0.
	if not _rime:
		_rime = RIME.instantiate()
		add_child(_rime)
		_rime.thawed.connect(_on_thaw)
	var rest_y := 1.18 * 440. / 443. + _cantor_drift() if ranged else _sprite.position.y
	_rime.bind_ice(_sprite, ranged, point, right, rest_y, duration)


func _on_thaw() -> void:
	# Captive can still own the body, even through the short fall.
	_wait = maxf(_wait, .2)
	_play(&"idle" if is_physics_processing() else &"hurt")
	_anim.advance(0.)
	if ranged:
		_float_cantor()
