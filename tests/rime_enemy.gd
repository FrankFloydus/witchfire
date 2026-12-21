extends SceneTree
## Freeze just before a real attack, then exercise refreshed ice, independent
## damage, recovery and both orders of the shared Grasp / Undertow lift.
const WARDEN := preload("res://game/characters/enemies/warden/SCN_Warden.tscn")
const CANTOR := preload("res://game/characters/enemies/cantor/SCN_Cantor.tscn")
const CAPTIVE := preload("res://game/abilities/grasp/binding/grasp_captive.gd")
var errors := 0
var kills := 0
var hero := Target.new()

class Target extends CharacterBody3D:
	var hits := 0
	var eye := Camera3D.new()

	func _ready() -> void:
		add_to_group(&"player")
		eye.position.y = 1.25
		add_child(eye)

	func take_hit(_damage: int, _at: Vector3) -> void:
		hits += 1

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

func _enemy(ranged: bool):
	var enemy = (CANTOR if ranged else WARDEN).instantiate()
	enemy.max_hp = 6
	enemy.initial_delay = 0.
	enemy.shoot.connect(func(_at, _direction): hero.hits += 1)
	enemy.died.connect(func(_at): kills += 1)
	root.add_child(enemy)
	return enemy

func _interrupt(ranged: bool) -> void:
	hero.hits = 0
	var enemy = _enemy(ranged)
	var label: String = enemy.name
	enemy.active = true
	await _ticks(55 if ranged else 38)
	_check(enemy._windup and enemy._anim.current_animation == "attack", label + " missing windup")
	var at: Vector3 = enemy._chest.global_position
	enemy.take_rime_hit(1, at, ranged)
	_check(enemy.hp == 5 and enemy.frozen and not enemy._windup, label + " interruption")
	_check(not enemy.get_node("Tell").playing, label + " tell left playing")
	if ranged:
		_check(not enemy.get_node("Aura").visible and not enemy.get_node("Gaze").visible and
			enemy.get_node("CastLight").light_energy == 0., label + " still casting")
	var ice = enemy._rime
	await _ticks(32)
	_check(ice.get_node("Spill").light_energy > 0., label + " no reflected light")
	var pose: Transform3D = enemy._sprite.transform
	_check(enemy._sprite.frame == (6 if ranged else 7), label + " hurt painting")
	var age: float = ice._age
	paused = true
	await _ticks(12)
	_check(ice._age == age, label + " status advanced through pause")
	paused = false
	enemy.take_hit(2, at)
	await _ticks(39)
	_check(enemy.hp == 3 and enemy._sprite.transform == pose, label + " damage disturbed lock")
	enemy.take_rime_hit(1, at, not ranged)
	await _ticks(105)
	_check(enemy._rime == ice and enemy.hp == 2 and enemy.frozen, label + " refresh")
	_check(enemy.position == Vector3.ZERO and enemy.velocity == Vector3.ZERO, label + " drift")
	_check(enemy.get_node("ContactShadow").position.y < .02, label + " floating shadow")
	await _ticks(30)
	_check(enemy._sprite.frame == (0 if ranged else 5) and enemy.frozen, label + " no recovery pose")
	await _ticks(11)
	_check(not enemy.frozen and not ice.visible and not ice.is_physics_processing(), label + " stale timer")
	_check(ice.get_node("Spill").light_energy == 0., label + " stale light")
	_check(not enemy._windup and hero.hits == 0, label + " delayed contact")
	if ranged:
		_check(enemy.get_node("Gaze").visible, label + " gaze failed to return")
	await _ticks(20)
	_check(enemy._windup and hero.hits == 0, label + " missing new windup")
	await _ticks(58)
	_check(hero.hits == 1, label + " missing fresh attack")
	enemy.take_rime_hit(1, at, ranged)
	_check(enemy.frozen and enemy.hp == 1, label + " cannot refreeze after thaw")
	var before := kills
	if ranged:
		enemy.take_rime_hit(1, at, false)
	else:
		enemy.take_hit(1, at)
	enemy.take_rime_hit(1, at, true)
	await _ticks(3)
	_check(kills == before + 1 and not is_instance_valid(ice), label + " death cleanup")

func _refresh_edges() -> void:
	var enemy = _enemy(true)
	await _ticks(4)
	var at: Vector3 = enemy._chest.global_position
	enemy.take_rime_hit(1, at, true)
	var ice = enemy._rime
	await _ticks(9)
	var coat: float = ice._cover
	enemy.take_rime_hit(1, at, false)
	_check(coat > 0. and coat < 1. and is_equal_approx(ice._cover, coat), "Partial frost restarted")
	await _ticks(126)
	coat = ice._cover
	var height: float = enemy._sprite.position.y
	enemy.take_rime_hit(1, at, true)
	_check(coat > 0. and coat < 1. and is_equal_approx(ice._cover, coat), "Thaw refresh lost frost")
	_check(is_equal_approx(height, enemy._sprite.position.y), "Thaw refresh jumped in height")
	await _ticks(143)
	height = enemy._sprite.position.y
	_check(enemy.frozen and enemy.hp == 3, "Refresh left a stale expiry")
	await _ticks(2)
	_check(not enemy.frozen and absf(height - enemy._sprite.position.y) < .01, "Cantor drift popped")
	enemy.queue_free()
	await _ticks(2)

func _grip(first: bool) -> void:
	var grip := CAPTIVE.new()
	root.add_child(grip)
	var enemy = _enemy(first)
	var shadow: Node3D = enemy.get_node("ContactShadow")
	await _ticks(3)
	var y := shadow.global_position.y
	if not first:
		enemy.take_rime_hit(1, enemy._chest.global_position, false)
	_check(grip.capture(hero) and grip.lift(1.), "Lift failed")
	if first:
		enemy.take_rime_hit(1, enemy._chest.global_position, true)
	await _ticks(48)
	_check(is_equal_approx(shadow.global_position.y, y) and enemy.frozen and
		not enemy.is_physics_processing() and enemy.position.y > .5, "Lost grip ownership")
	if first:
		await _ticks(100)
		_check(not enemy.frozen and not enemy.is_physics_processing(), "Thaw stole ownership")
	grip.release_target(false)
	await _ticks(18)
	_check(enemy.is_physics_processing() and enemy.position.y == 0. and
		is_equal_approx(y, shadow.global_position.y), "Failed to land")
	if not first:
		_check(enemy.frozen and enemy._sprite.frame == 7, "Landing cancelled frost")
		await _ticks(92)
		_check(not enemy.frozen, "Frost outlived grip indefinitely")
	enemy.queue_free()
	grip.queue_free()
	await _ticks(2)

func _run() -> void:
	hero.position.z = 1.75
	root.add_child(hero)
	await physics_frame
	for ranged in [false, true]:
		await _interrupt(ranged)
		await _grip(ranged)
	await _refresh_edges()
	hero.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Rimebind enemy errors ", errors)
	quit(1 if errors else 0)
