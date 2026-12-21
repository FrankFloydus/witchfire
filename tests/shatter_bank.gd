extends SceneTree
## Lab-only object reuse must retain the current victim's paint and restore
## the exact emitters when moving from a dense wave back to a single death.
const Bank := preload("res://lab/performance/shatter_bank.gd")
const WARDEN := preload("res://game/characters/enemies/warden/SCN_Warden.tscn")
const CANTOR := preload("res://game/characters/enemies/cantor/SCN_Cantor.tscn")
var bank := Bank.new()
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _kill(scene: PackedScene, x: float) -> void:
	var enemy = scene.instantiate()
	enemy.position = Vector3(x, 0., -5.)
	root.add_child(enemy)
	var chest: Vector3 = enemy.get_node("Chest").global_position
	enemy.apply_freeze(chest, enemy.ranged, 2.4)
	enemy.died.connect(bank.burst.bind(enemy))
	enemy.take_hit(enemy.hp, chest)

func _run() -> void:
	root.add_child(Camera3D.new())
	root.add_child(bank)
	bank.position.x = 2.
	for count in range(1, 51):
		var budget := Bank.per_enemy(count, true)
		_check(budget * count <= 5000 and budget > 0, "Invalid budget")
		_check(Bank.per_enemy(count, false) == 1000, "Full density changed")
	bank.begin_wave(1, true, true, true, true)
	_kill(WARDEN, -1.)
	var first := bank._active[0]
	var ink := first._ink
	var atlas = ink.get_shader_parameter("atlas")
	var pattern = ink.get_shader_parameter("seed")
	var mesh := first.get_node("Plates").mesh as ArrayMesh
	_check(bank.created == 1 and bank.reused == 0 and bank.particles == 1000, "Cold wave")
	for i in 5:
		await physics_frame
	_check(first.get_node("Crack").playing and first.get_node("Flash").is_visible_in_tree(), "Missing feedback")
	_check(first._age > 0. and first._landed, "Inactive burst")
	ink.set_shader_parameter("ground", 3.)
	bank.clear_wave()
	var age := first._age
	for i in 3:
		await physics_frame
	_check(first._age == age and not first.can_process() and not first.visible, "Dormant burst advanced")
	_check(not first.get_node("Crack").playing and not first.get_node("Powder").emitting, "Stale effects")
	_check(bank.idle_count == 1 and bank.active_count == 0, "Lost pooled instance")
	bank.begin_wave(20, true, true, false, false)
	for i in 20:
		_kill(CANTOR if i % 2 == 0 else WARDEN, i + 1.)
	_check(bank.created == 19 and bank.reused == 1 and bank.active_count == 20, "Pool growth")
	_check(bank._active[0] == first and first.global_position.x == 1., "Stale transform")
	_check(not first._landed and first._age == 0. and ink.get_shader_parameter("ground") == -8., "Stale landing")
	_check(ink.get_shader_parameter("atlas") != atlas and ink.get_shader_parameter("seed") == pattern, "Victim or seed")
	_check(bank.particles == 5000, "Budget incorrect")
	for i in 3:
		await physics_frame
	for effect in bank._active:
		_check(effect.get_node("Plates").mesh == mesh, "Body mesh changed")
		_check(effect.get_node("Slivers").amount == 52 and effect.get_node("Powder").amount == 198, "Debris ratio")
		_check(not effect.get_node("Crack").playing and not effect.get_node("Flash").is_visible_in_tree(), "Muted feedback")
		_check(effect._age > 0. and effect._landed, "Recycled effect stayed dormant")
	# Restart in the middle of the burst. No old timeout may interrupt this wave.
	bank.begin_wave(20, true, false, true, true)
	for i in 20:
		_kill(WARDEN, -1.)
	_check(bank.created == 0 and bank.reused == 20 and bank.particles == 20000, "Warm wave")
	for effect in bank._active:
		_check(effect.get_node("Slivers").amount == 104 and effect.get_node("Powder").amount == 896, "Density not restored")
		_check(effect.get_node("Crack").playing and effect.get_node("Flash").is_visible_in_tree(), "Missing restored feedback")
		_check(is_equal_approx(effect.get_node("Crack").volume_db, -4.5 - linear_to_db(20.)), "Group gain")
	bank.begin_wave(1, true, true, true, false)
	_kill(CANTOR, 0.)
	_check(is_equal_approx(bank._active[0].get_node("Crack").volume_db, -4.5), "Single gain")
	bank.clear_wave()
	bank.begin_wave(1, false, false, false, false)
	_kill(WARDEN, 0.)
	_check(bank.created == 1 and bank.reused == 0 and bank.idle_count == 20, "Baseline used the pool")
	var dropped := bank._active[0]
	bank.clear_wave()
	await process_frame
	await process_frame
	_check(not is_instance_valid(dropped), "Baseline failed to release burst")
	bank.purge()
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	_check(bank.get_child_count() == 0 and bank.idle_count == 0, "Pool purge")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	print("Shatter bank errors ", errors)
	quit(1 if errors else 0)
