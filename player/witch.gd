extends CharacterBody3D

signal launch(kind: StringName, origin: Vector3, aim: Vector3, power: float)
signal awakened
signal wounded
signal defeated
signal footstep

@export_group("Movement")
@export_range(0.5, 15.0) var walk_speed := 3.64
@export_range(0.5, 15.0) var sprint_speed := 5.84
## Metres between opposite foot contacts. These also set head and wrist pace.
@export_range(0.4, 3.0, 0.01) var walk_step := 1.4
@export_range(0.4, 3.0, 0.005) var sprint_step := 1.825
@export_range(0.2, 2.0, 0.01) var jump_height := 0.9
@export_range(5.0, 40.0, 0.1) var gravity := 20.0
## Horizontal steering in m/s². Releasing the controls preserves momentum.
@export_range(0.0, 40.0, 0.5) var air_control := 13.0
@export_range(0.0001, 0.02, 0.0001) var sensitivity := 0.00232
@export_range(0.0, 0.15) var bob := 0.039
@export_group("Combat")
@export var max_hp := 100
@export_range(0.15, 2.0, 0.01) var cast_period := 0.30
@export_range(0.1, 4.0, 0.01) var full_charge := 0.83
@export var kick_scale := 1.0
@export_range(0.0, 6.0, 0.05) var void_light := 1.55
@export_range(0.0, 6.0, 0.05) var witchfire_light := 0.85

@onready var hp := max_hp
@onready var eye: Camera3D = $Head/Eye
@onready var _sorcery: OmniLight3D = $Head/Eye/Sorcery
@onready var _flame: OmniLight3D = $Head/Eye/GreenFlame
@onready var motion: AnimationPlayer = $Locomotion
@onready var _step_volume: float = $Audio/Step.volume_db
@onready var hands = $Foreground/Hands
@onready var eye_height: float = eye.position.y
@onready var _pitch: float = eye.rotation.x
var awake := false
var charge := 0.0
var targeting := false
var _buttons := 0
var _charging := false
var _releasing := false
var _free_look := false
var _delays := [0.0, 0.0]
var _stride := PI * 0.5
var _pace := 0.0
var _first_tick := true
var _in_flight := false
var _clock := 0.0
var _kick := 0.0
var _shock := 0.0
## Assigned only while the playable Atelier owns both wrists.
var gestures: Node

func _wake() -> void:
	if not awake:
		awake = true
		awakened.emit()

func cancel() -> void:
	if gestures:
		gestures.cancel()
	_buttons = 0
	_charging = false
	_releasing = false
	_free_look = false
	charge = 0.0
	hands.cancel_charge()
	$Audio/Summon.stop()
	_sorcery.light_energy = 0.0
	_flame.light_energy = 0.0

func _input(event: InputEvent) -> void:
	# A release over a UI control must still stop an attack started in the world.
	if event.is_action_released("mouselook"):
		_free_look = false
	if event.is_action_released("cast_void"):
		trigger(1, false)
	if event.is_action_released("cast_witchfire"):
		trigger(2, false)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _free_look:
			_turn(event.screen_relative * sensitivity)
	elif event.is_action_pressed("mouselook"):
		_free_look = true
	elif event.is_action_pressed("cast_void"):
		trigger(1, true)
	elif event.is_action_pressed("cast_witchfire"):
		trigger(2, true)

func _turn(offset: Vector2) -> void:
	rotation.y -= offset.x
	_pitch = clampf(_pitch - offset.y, -PI * 0.499, PI * 0.499)

func trigger(bit: int, down: bool) -> void:
	if gestures:
		if down:
			_wake()
		gestures.trigger("right" if bit == 1 else "left", down)
		return
	if down:
		if _buttons & bit:
			return
		_buttons |= bit
		_wake()
		if _buttons == 3 and not _releasing:
			_charge()
		else:
			_repeat()
	elif _buttons & bit:
		_buttons &= ~bit
		if _charging:
			_charging = false
			_releasing = true
			$Audio/Summon.stop()
			hands.release_charge()

func _charge() -> void:
	_charging = true
	charge = 0.0
	hands.begin_charge()
	$Audio/Summon.play()

func _repeat() -> void:
	if _releasing or _charging or not _buttons:
		return
	if _buttons == 3:
		_charge()
		return
	var i := _buttons - 1
	if _delays[i] <= 0.0:
		_delays[i] = cast_period
		hands.play_cast(&"void" if i == 0 else &"witchfire")

func _launch(kind: StringName) -> void:
	if gestures:
		return
	var combined := kind == &"combined"
	var power := maxf(0.09, charge) if combined else 0.33
	var canvas_point: Vector2 = hands.get_launch_position(kind)
	var origin := eye.project_position(canvas_point, 0.78)
	launch.emit(kind, origin, -eye.global_basis.z, power)
	_kick = (0.55 + power * 0.65 if combined else 0.145) * kick_scale
	_shock = _kick * 0.38
	if combined:
		charge = 0.0
		_releasing = false
		_delays = [0.23, 0.23]
		$Audio/Combined.play()
	else:
		($Audio/Void if kind == &"void" else $Audio/Witchfire).play()

func take_hit(damage: int, _point: Vector3) -> void:
	if hp <= 0:
		return
	if gestures and gestures.block_hit():
		return
	hp = maxi(0, hp - damage)
	_shock = 1.0
	$Audio/Hurt.play()
	wounded.emit()
	if hp == 0:
		defeated.emit()

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	var turn := Input.get_vector("turn_left", "turn_right", "turn_up", "turn_down")
	_turn(turn * delta * 1.95)
	if _first_tick:
		apply_floor_snap()
		_first_tick = false
	var grounded := is_on_floor()
	var jumping := grounded and Input.is_action_just_pressed("jump")
	if input.length_squared() > 0.0 or jumping:
		_wake()
	var running := Input.is_action_pressed("run")
	var speed := sprint_speed if running else walk_speed
	var desired := basis * Vector3(input.x, 0, input.y) * speed
	if not grounded:
		var horizontal := Vector3(velocity.x, 0.0, velocity.z)
		desired = horizontal if input.is_zero_approx() else horizontal.move_toward(desired, air_control * delta)
	velocity.x = desired.x
	velocity.z = desired.z
	if jumping:
		# Half a tick of gravity places the apex at jump_height.
		velocity.y = sqrt(2.0 * gravity * jump_height) - 0.5 * gravity * delta
	else:
		velocity.y -= gravity * delta
	var before := global_position
	move_and_slide()
	var travel := global_position - before
	var distance := Vector2(travel.x, travel.z).length()
	_flight(grounded, jumping)
	if not grounded or not is_on_floor() or input.is_zero_approx():
		distance = 0.0
	_gait(distance, running, delta)
	var query := PhysicsRayQueryParameters3D.create(eye.global_position, eye.global_position - eye.global_basis.z * 26, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	targeting = not hit.is_empty() and hit.collider.is_in_group(&"enemies")

func _flight(grounded: bool, jumping: bool) -> void:
	if jumping and not is_on_floor():
		_in_flight = true
		var duration := 2.0 * sqrt(2.0 * jump_height / gravity)
		motion.speed_scale = (motion.get_animation(&"takeoff").length + motion.get_animation(&"airborne").length) / duration
		motion.play(&"takeoff", 0.025)
		motion.queue(&"airborne")
		$Audio/Takeoff.play()
	elif _in_flight and is_on_floor():
		_in_flight = false
		motion.speed_scale = 1.0
		motion.clear_queue()
		motion.play(&"land", 0.035)
		$Audio/Landing.play()
		# Landing is already a contact. Leave a whole step before the next one.
		_stride = 0.0 if _stride >= PI else PI
	elif not grounded and not is_on_floor() and not _in_flight and velocity.y < -1.5:
		_in_flight = true
		motion.play(&"airborne", 0.08)

# A full turn is a left/right pair. Only resolved ground travel advances it.
func _gait(distance: float, running: bool, delta: float) -> void:
	var moving := distance > 0.06 * delta
	if moving:
		var phase := _stride + PI * distance / (sprint_step if running else walk_step)
		var contact := floori(phase / PI) != floori(_stride / PI)
		_stride = fposmod(phase, TAU)
		if contact:
			$Audio/Step.volume_db = _step_volume + (2.0 if running else 0.0)
			$Audio/Step.pitch_scale = randf_range(0.96, 1.05) * (1.04 if running else 1.0)
			$Audio/Step.play()
			footstep.emit()
	var weight := clampf(distance / (sprint_speed * delta), 0.0, 1.0) if moving else 0.0
	_pace = lerpf(_pace, weight, 1.0 - exp(-16.0 * delta))
	hands.set_motion(_pace, _stride, _kick)

func _process(delta: float) -> void:
	_clock += delta
	for i in 2:
		_delays[i] = maxf(0.0, _delays[i] - delta)
	_repeat()
	if _charging:
		charge = minf(1.0, charge + delta / full_charge)
	var pulse := sin(_clock * 16.0) * 0.085
	_sorcery.light_energy = (gestures.glow("right") if gestures else charge) * void_light * (1.0 + pulse)
	_flame.light_energy = (gestures.glow("left") if gestures else charge) * witchfire_light * (1.0 - pulse)
	_kick *= exp(-12.6 * delta)
	_shock *= exp(-11.0 * delta)
	eye.position.x = bob * _pace * 0.42 * cos(_stride)
	eye.position.y = eye_height + 0.011 * sin(_clock * 1.93) - bob * _pace * cos(2.0 * _stride)
	eye.rotation = Vector3(_pitch + _kick * 0.037 + _shock * sin(_clock * 139.0) * 0.024, _shock * cos(_clock * 102.0) * 0.021, _shock * sin(_clock * 75.0) * 0.025)
