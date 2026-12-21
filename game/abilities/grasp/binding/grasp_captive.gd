extends Node3D
## The wrist calls capture, lift and crush on physics ticks. Only the short
## return to the floor outlives the gesture.
signal struck(victim: Node)
signal damage_dealt(amount: int)

const Enemy := preload("res://game/characters/enemies/shared/enemy.gd")
@export_range(1., 20., .1, "suffix:m") var reach := 10.
@export_range(.1, 1.2, .01, "suffix:m") var lift_height := .60
@export_range(1, 20) var damage := 4

var target: CharacterBody3D
var _body: Enemy
var _eye: Camera3D
var _shadow: Node3D
var _floor_y := 0.
var _shadow_y := 0.
var _was_processing := false
var _fall_speed := 0.

func _ready() -> void:
	set_physics_process(false)

func capture(hero: CharacterBody3D) -> bool:
	if target or not is_instance_valid(hero) or not hero.is_inside_tree():
		return false
	var camera: Camera3D = hero.eye
	var start := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(start, start - camera.global_basis.z * reach, 3)
	var enemy := get_world_3d().direct_space_state.intersect_ray(ray).get("collider") as Enemy
	if not enemy or enemy.hp <= 0 or enemy.is_queued_for_deletion() or not enemy.is_visible_in_tree():
		return false
	release_target(true)
	target = enemy
	_body = enemy
	_eye = camera
	_floor_y = enemy.global_position.y
	_shadow = enemy.get_node("ContactShadow")
	_shadow_y = _shadow.position.y
	_was_processing = enemy.is_physics_processing()
	# Stop pursuit and disarm the attack marker. Keep damage, flash, the
	# Cantor's drift and the collision body live during the hold.
	enemy.set_physics_process(false)
	enemy.velocity = Vector3.ZERO
	enemy._windup = false
	enemy.get_node("Tell").stop()
	enemy._play(&"hurt")
	enemy.died.connect(_lost)
	enemy.tree_exiting.connect(_lost)
	return true

func _connected() -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion() or _body.hp <= 0:
		return false
	if not is_instance_valid(_eye) or not _eye.is_inside_tree() or not target.is_visible_in_tree():
		return false
	# Allow some movement after Catch without ever switching victims.
	var start := _eye.global_position
	var chest := _body._chest.global_position
	if start.distance_to(chest) > reach + 1. or start.direction_to(chest).dot(-_eye.global_basis.z) < .8:
		return false
	var cover := PhysicsRayQueryParameters3D.create(start, chest, 1)
	return get_world_3d().direct_space_state.intersect_ray(cover).is_empty()

func lift(amount: float) -> bool:
	if not _connected():
		release_target(false)
		return false
	var height := _floor_y + lift_height * smoothstep(0., 1., amount)
	var rise := height - _body.global_position.y
	if rise > 0.:
		# Sweep the enemy's own solid shape under low vaults.
		var contact := _body.move_and_collide(Vector3.UP * rise, true)
		if contact:
			height = _body.global_position.y + clampf(contact.get_travel().y, 0., rise)
	_place(height)
	return true

func _place(y: float) -> void:
	_body.global_position.y = y
	# The shadow can already be outside the tree when its parent exits.
	_shadow.position.y = _shadow_y - (y - _floor_y)

func crush() -> bool:
	if not _connected():
		release_target(false)
		return false
	var victim := _body
	var before := victim.hp
	# Disarm before take_hit. A fatal blow emits died synchronously.
	release_target(false)
	victim.take_hit(damage, victim._chest.global_position)
	if victim.hp >= before:
		return false
	damage_dealt.emit(before - victim.hp)
	struck.emit(victim)
	return true

func release_target(immediate: bool) -> void:
	target = null
	_eye = null
	if not is_instance_valid(_body):
		return
	var alive := _body.hp > 0 and not _body.is_queued_for_deletion()
	if not immediate and alive and _body.global_position.y > _floor_y:
		set_physics_process(true)
		return
	set_physics_process(false)
	_fall_speed = 0.
	_body.died.disconnect(_lost)
	_body.tree_exiting.disconnect(_lost)
	if alive:
		_place(_floor_y)
		_body.set_physics_process(_was_processing)
		if not _was_processing or not _body.active:
			_body._play(&"idle")
	_body = null
	_shadow = null

func _physics_process(delta: float) -> void:
	_fall_speed += 36. * delta
	var y := _body.global_position.y - _fall_speed * delta
	if y > _floor_y:
		_place(y)
	else:
		release_target(true)

func _lost(_point := Vector3.ZERO) -> void:
	release_target(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		release_target(true)
