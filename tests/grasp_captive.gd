extends SceneTree
## Exercise Catch and Crush directly on physics ticks with the real left flame.
var game
var hero
var hold
var warden
var cantor
var hits: Array[String] = []
var shots := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	solid.add_child(shape)
	solid.position = at
	game.add_child(solid)
	return solid

func _raise(enemy: CharacterBody3D) -> void:
	var start := enemy.global_position
	var shade: Vector3 = enemy.get_node("ContactShadow").global_position
	var chest: Vector3 = enemy.get_node("Chest").global_position
	var body: Vector3 = enemy.get_node("Body").global_position
	_check(hold.capture(hero) and hold.target == enemy, "Wrong first victim")
	_check(not hold.capture(hero) and not enemy._windup, "Second capture or armed attack")
	_check(hold.lift(0.) and enemy.global_position == start, "Jump at Catch")
	for i in range(1, 13):
		await physics_frame
		_check(hold.lift(i / 12.), "Lost grip during rise")
		_check(enemy.get_node("ContactShadow").global_position.is_equal_approx(shade), "Floating shadow")
	var rise := Vector3.UP * .60
	_check(enemy.global_position.is_equal_approx(start + rise), "Body missed height")
	_check(enemy.get_node("Chest").global_position.is_equal_approx(chest + rise), "Damage point left behind")
	_check(enemy.get_node("Body").global_position.is_equal_approx(body + rise), "Collider left behind")

func _release() -> void:
	warden.active = true
	await _ticks(4)
	_check(warden._windup, "Expected melee windup")
	await _raise(warden)
	hero.rotation.y = .12
	await _ticks(42)
	_check(hold.lift(1.) and hero.hp == hero.max_hp and not warden.is_physics_processing(), "Melee escaped grip")
	hero.rotation.y = 0.
	warden.active = false
	hold.release_target(false)
	_check(not hold.target and not hold.crush(), "Crush during fall")
	await _ticks(4)
	_check(warden.global_position.y > 0. and warden.global_position.y < .60, "Missing fall")
	await _ticks(10)
	_check(is_zero_approx(warden.global_position.y) and warden.is_physics_processing(), "Landing")
	_check(hold.capture(hero) and hold.lift(1.), "Recast")
	game.request(&"map")
	_check(paused and not hold.target and is_zero_approx(warden.global_position.y), "Suspended in map")
	game.request(&"map")

func _cover() -> void:
	_check(hold.capture(hero) and hold.lift(1.), "Catch before cover")
	var wall := _slab(Vector3(0, 1.5, -.28), Vector3(2, 3, .15))
	await _ticks(2)
	_check(not hold.lift(1.) and not hold.target and not hold.crush(), "Kept through cover")
	hold.release_target(true)
	_check(is_zero_approx(warden.global_position.y) and not hold.capture(hero), "Grab through wall")
	wall.free()
	var ceiling := _slab(Vector3(0, 2.52, -1.16), Vector3(2, .2, 2))
	await _ticks(2)
	_check(hold.capture(hero) and hold.lift(1.), "Catch below vault")
	_check(warden.global_position.y > .1 and warden.global_position.y < .3, "Passed through vault")
	hold.release_target(true)
	ceiling.free()
	_check(hold.capture(hero) and hold.lift(1.), "Catch before turning")
	hero.rotation.y = PI
	_check(not hold.crush() and not hold.target and hits.is_empty(), "Crush after turning away")
	hero.rotation.y = 0.
	hold.release_target(true)

func _damage() -> void:
	_check(hold.capture(hero) and hold.lift(.5), "Capture before failed damage")
	var damage: int = hold.damage
	hold.damage = 0
	_check(not hold.crush() and not hold.target and hits.is_empty(), "Credited a hit without damage")
	hold.damage = damage
	hold.release_target(true)
	warden.hp = 6
	hero.trigger(2, true)
	await _raise(warden)
	await _ticks(12)
	_check(warden.hp == 5 and hold.lift(1.), "Left flame missed or dropped lifted Warden")
	hero.trigger(2, false)
	_check(hold.crush() and warden.hp == 1 and not hold.crush(), "Repeated or wrong damage")
	_check(hits == ["Warden"] and not hold.target, "Nonlethal credit")
	await _ticks(20)
	hero.trigger(2, true)
	await _raise(warden)
	await _ticks(18)
	hero.trigger(2, false)
	_check(not is_instance_valid(warden) and not hold.target, "Flame death retained victim")
	_check(not hold.crush() and hits.size() == 1, "Double credit after flame")
	cantor.initial_delay = 0.
	cantor.active = true
	await _ticks(4)
	_check(cantor._windup, "Expected ranged windup")
	await _raise(cantor)
	await _ticks(60)
	_check(shots == 0 and not cantor._windup, "Cantor fired under restraint")
	_check(hold.crush() and not hold.target and not hold.crush(), "Lethal release")
	await _ticks(3)
	_check(not is_instance_valid(cantor) and hits == ["Warden", "Cantor"] and game.kills == 2, "Death count")

func _removal() -> void:
	var stray := preload("res://enemies/cantor/cantor.tscn").instantiate()
	stray.position.z = -3.
	game.add_child(stray)
	stray.set_physics_process(false)
	await _ticks(2)
	_check(hold.capture(hero) and hold.lift(1.), "Capture before enemy removal")
	game.remove_child(stray)
	_check(not hold.target and not stray.is_physics_processing() and is_zero_approx(stray.position.y), "Removed enemy state")
	game.add_child(stray)
	await _ticks(2)
	_check(hold.capture(hero) and hold.lift(1.), "Reacquire after removal")
	game.remove_child(hold)
	_check(not hold.target and is_zero_approx(stray.position.y), "Casting node removed while holding")
	hold.free()
	stray.free()

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	game = preload("res://lab/fingers/sustained/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	hero.awakened.disconnect(game._start)
	hold = preload("res://lab/fingers/grasp/binding/captive.tscn").instantiate()
	game.add_child(hold)
	hold.struck.connect(func(victim): hits.append(victim.name))
	warden = game.dungeon.get_node("Entrance/Warden")
	cantor = game.dungeon.get_node("Entrance/Cantor")
	cantor.shoot.connect(func(_at, _aim): shots += 1)
	warden.global_position = Vector3(0, 0, -11)
	cantor.global_position = Vector3(0, 0, -13)
	await _ticks(8)
	_check(not hold.capture(hero) and not hold.lift(1.) and not hold.crush(), "Out of range")
	warden.global_position = Vector3(0, 0, -1.16)
	cantor.global_position = Vector3(0, 0, -5.)
	await _release()
	await _cover()
	await _damage()
	await _removal()
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Grasp captive. Struck ", hits, ". Errors ", failures)
	quit(1 if failures else 0)
