extends Node
## A manually sampled AnimationPlayer is the single clock for the painted
## knuckles, the grab and the impact. A rehearsal never queries a victim.
signal caught
signal crushed(hit: bool)
const CLIP := &"grasp/crush"

@export var wrist_clips: AnimationLibrary
@export var left_wrist_clips: AnimationLibrary
@export_range(.1,2.,.05) var playback_speed := 1.
@export_range(.25,6.,.05) var return_speed := 2.8
@export_range(.0,1.,.01) var tension := .58

@onready var _right_cels: Sprite2D = $Cels
@onready var _left_cels: Sprite2D = $LeftCels
@onready var captive := $Captive
@onready var veil := $Veil
@onready var _seize: AudioStreamPlayer = $Seize
@onready var _crack: AudioStreamPlayer = $Crack

var cels: Sprite2D
var active := false
var rehearsing := false
var elapsed := 0.
var _reversing := false
var _caught := false
var _closed := false
var _catch_time := 0.
var _crush_time := 0.
var _hero
var _hand
var _motion
var _wrist: Node2D
var _player: AnimationPlayer
var _clip: Animation
var _side := 1.

func bind(hero) -> void:
	_hero = hero
	# Both libraries stay attached. An in-game swap never rebuilds the rigs.
	_right_cels.reparent(hero.hands.right.get_node("Wrist"), false)
	_left_cels.reparent(hero.hands.left.get_node("Wrist"), false)
	hero.hands.right.player.add_animation_library(&"grasp", wrist_clips)
	hero.hands.left.player.add_animation_library(&"grasp", left_wrist_clips)

func select_hand(left: bool, motion) -> void:
	assert(not active)
	_side = -1. if left else 1.
	_hand = _hero.hands.left if left else _hero.hands.right
	cels = _left_cels if left else _right_cels
	_motion = motion
	_wrist = _hand.get_node("Wrist")
	_player = _hand.player
	_clip = _player.get_animation(CLIP)

func begin(preview := false) -> void:
	if active:
		return
	_elapsed_reset()
	rehearsing = preview
	active = true
	_hand.player.start_clip(CLIP)
	_player.pause()
	_sample()

func _elapsed_reset() -> void:
	elapsed = 0.
	_reversing = false
	_caught = false
	_closed = false
	_catch_time = _clip.get_marker_time(&"Catch") if _clip.has_marker(&"Catch") else INF
	_crush_time = _clip.get_marker_time(&"Crush") if _clip.has_marker(&"Crush") else INF

func let_go() -> void:
	if active and not _closed and not rehearsing:
		_reversing = true
		_seize.stop()
		veil.clear()
		captive.release_target(false)

func cancel() -> void:
	if not _player:
		return
	_seize.stop()
	_crack.stop()
	veil.clear()
	captive.release_target(true)
	if active:
		_rest()

func _rest() -> void:
	active = false
	rehearsing = false
	cels.hide()
	if _player.assigned_animation == CLIP:
		_hand.rest()

func _physics_process(delta: float) -> void:
	if not active:
		return
	if _player.assigned_animation != CLIP:
		cancel()
		return
	if _reversing:
		elapsed = maxf(0., elapsed - delta * return_speed)
		_sample()
		if elapsed <= 0.:
			_rest()
		return
	elapsed = minf(_clip.length, elapsed + delta * playback_speed)
	_sample()
	if not _caught and elapsed + .000001 >= _catch_time:
		_caught = true
		if not rehearsing:
			_seize.pitch_scale = playback_speed
			_seize.play()
			if captive.capture(_hero):
				caught.emit()
	if _caught and not _closed and not rehearsing:
		var progress := clampf((elapsed-_catch_time) / maxf(.001, _crush_time-_catch_time), 0., 1.)
		if captive.lift(progress):
			veil.drive(captive.target.get_node("Chest").global_position, progress)
		else:
			veil.clear()
	if not _closed and elapsed + .000001 >= _crush_time:
		_closed = true
		if not rehearsing:
			_impact()
	if elapsed >= _clip.length:
		if rehearsing:
			_elapsed_reset()
		else:
			if not _closed:
				captive.release_target(false)
				veil.clear()
			_rest()

func _impact() -> void:
	_seize.stop()
	_crack.volume_db = -15.
	var hit := false
	if is_instance_valid(captive.target):
		var center: Vector3 = captive.target.get_node("Chest").global_position
		hit = captive.crush()
		if hit:
			_crack.volume_db = -7.
			_hero.recoil()
			veil.burst(center)
	if not hit:
		veil.clear()
	_crack.play()
	crushed.emit(hit)

func _sample() -> void:
	_player.seek(elapsed, true, true)
	# Wrist rotation and translation are recomputed by the clip on every seek.
	# A touch of resistance builds through Squeeze and ends with the impact.
	if cels.visible and not _reversing:
		var phase := elapsed * 50.
		var strength := tension * smoothstep(.34, .82, elapsed) * (1.-smoothstep(.82,.855,elapsed))
		_wrist.position += strength * Vector2(_side*2.6*sin(phase), 3.*sin(phase*1.35+.3))
		_wrist.rotation += _side * .012 * strength * cos(phase*.74)
	# HandMotion registers a fresh Rest, Clasp or Push on mixer_applied.
	# Hide the old rectangle for every cel of this gesture only.
	if cels.visible:
		_motion.paint.hide()

func _process(_delta: float) -> void:
	if not active or not cels.visible:
		return
	_motion.paint.hide()
	# Read lighting and Retro from the wrist that is actually casting.
	for key in [&"classic", &"points", &"radiance", &"clock"]:
		cels.material.set_shader_parameter(key, _motion.ink.get_shader_parameter(key))
