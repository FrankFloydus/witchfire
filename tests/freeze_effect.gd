extends SceneTree
## Exercise freeze separately from damage and from the projectile that requested it.
var errors := 0
var thaws := 0
var deaths := []
var flashes := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame

func _exercise(scene: PackedScene) -> void:
	var enemy = scene.instantiate()
	root.add_child(enemy)
	await _ticks(2)
	var point: Vector3 = enemy.get_node("Chest").global_position
	var hp: int = enemy.hp
	var before := thaws
	enemy.get_node("Feedback").animation_started.connect(func(_clip): flashes += 1)
	enemy.died.connect(func(_at): deaths.append(enemy.frozen))
	enemy._windup = true
	enemy.apply_freeze(point, false, 0.)
	_check(not enemy.frozen and enemy.winding_up, "Empty duration interrupted an attack")
	enemy.apply_freeze(point, false, .5)
	var ice = enemy._rime
	ice.thawed.connect(func(): thaws += 1)
	_check(enemy.frozen and not enemy.winding_up and enemy.hp == hp, "Standalone freeze changed HP or left windup")
	await _ticks(27)
	_check(enemy.frozen and ice._cover < 1., "Short freeze did not reach recovery")
	var cover: float = ice._cover
	enemy.apply_freeze(point, true, 3.)
	_check(enemy._rime == ice and is_equal_approx(ice._cover, cover) and ice._color == 1.,
		"Refresh during thaw discarded the current frost or the new wrist")
	await _ticks(150)
	_check(enemy.frozen and ice._cover == 1. and thaws == before, "Long freeze expired or shed its coat early")
	await _ticks(29)
	_check(enemy.frozen and enemy.hp == hp, "Freeze ended before the requested frame")
	await _ticks(1)
	_check(not enemy.frozen and thaws == before + 1 and not ice.visible, "Expected one thaw after 180 frames")

	enemy.take_rime_hit(1, point, false, .25)
	await _ticks(14)
	_check(enemy.frozen and enemy.hp == hp - 1, "Combined ice hit missed damage or duration")
	await _ticks(1)
	_check(not enemy.frozen and thaws == before + 2, "Custom combined freeze outlived 15 frames")
	enemy.take_rime_hit(1, point, true)
	await _ticks(143)
	_check(enemy.frozen and enemy.hp == hp - 2, "Legacy duration was not restored")
	await _ticks(1)
	_check(not enemy.frozen and thaws == before + 3 and flashes == 0, "Default expiry or generic hit flash")
	enemy.take_rime_hit(enemy.hp, point, false, 3.)
	enemy.apply_freeze(point, true, 1.)
	_check(not enemy.frozen and enemy.hp == 0, "A dead target acquired fresh ice")
	await _ticks(2)

func _run() -> void:
	await _exercise(preload("res://game/characters/enemies/warden/SCN_Warden.tscn"))
	await _exercise(preload("res://game/characters/enemies/cantor/SCN_Cantor.tscn"))
	_check(deaths == [false, false], "Expected one ordinary death per victim")
	# Allow the dummy audio mixer to release the thaw playbacks.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Freeze effect errors ", errors)
	quit(1 if errors else 0)
