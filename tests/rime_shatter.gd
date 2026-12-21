extends SceneTree
## Death belongs to the victim's current state, including kills from the other wrist.
const PLAY := preload("res://game/environments/catacombs/LVL_Main.tscn")
const BURST := "res://game/abilities/shared/frozen/shatter/VFX_Frozen_Shatter.tscn"
var game
var errors := 0
var slain := 0
var awards := 0

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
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

func _start() -> void:
	game = PLAY.instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	game.player.awakened.disconnect(game._start)
	slain = 0
	game.spells.slain.connect(func(): slain += 1)
	awards = game.sights.collection.rewards.snapshot().kills
	await _ticks(8)

func _count(expected: int) -> void:
	_check(game.kills == expected and slain == expected, "Kill counter or slain signal")
	_check(game.sights.collection.rewards.snapshot().kills == awards + expected, "Sight reward count")

func _cast(kind: StringName, enemy: Node3D) -> void:
	var eye: Vector3 = game.player.eye.global_position
	game.spells.cast(kind, eye, eye.direction_to(enemy.get_node("Chest").global_position), .33, eye)

func _effects(path: String) -> Array:
	return game.spells.get_children().filter(func(node): return node.scene_file_path == path)

func _check_shatter(chests: Array) -> void:
	var ice := _effects(BURST)
	_check(ice.size() == chests.size(), "Expected one ice burst per death")
	for chest: Vector3 in chests:
		_check(ice.any(func(node): return node.global_position.is_equal_approx(chest)), "Ice missed chest")
	var paints := []
	for burst in ice:
		var plates: MeshInstance3D = burst.get_node("Plates")
		var ink: ShaderMaterial = plates.material_override
		_check(plates.mesh != null and ink.get_shader_parameter("atlas") != null, "Missing victim paint")
		_check(ink not in paints, "Deaths shared a material")
		paints.append(ink)
		var ground: float = ink.get_shader_parameter("ground")
		_check(absf(plates.global_position.y + ground) < .05, "Fragments missed the entrance floor")
	_check(_effects(game.spells.shatter.resource_path).is_empty(), "Blood mixed with ice")
	_check(not game.player.get_node("Audio/Shatter").playing, "Ordinary death sound layered on ice")
	_count(chests.size())

func _projectiles() -> void:
	await _start()
	var warden = game.dungeon.get_node("Entrance/Warden")
	var cantor = game.dungeon.get_node("Entrance/Cantor")
	warden.hp = 2
	cantor.hp = 2
	_cast(&"rime_left", warden)
	_cast(&"rime_right", cantor)
	await _ticks(52)
	_check(warden.frozen and cantor.frozen, "Missed freeze before execution")
	var chests := [warden._chest.global_position, cantor._chest.global_position]
	# Two lethal bolts arrive at the same target on the same physics tick.
	_cast(&"witchfire", warden)
	_cast(&"witchfire", warden)
	_cast(&"rime_left", cantor)
	await _ticks(40)
	_check(not is_instance_valid(warden) and not is_instance_valid(cantor), "Failed to remove a victim")
	_check_shatter(chests)
	paused = true
	await _ticks(196)
	paused = false
	_check_shatter(chests)
	await _ticks(196)
	_check(_effects(BURST).is_empty(), "Unexpired frozen death")
	_count(2)
	game.queue_free()
	await process_frame

func _lift() -> void:
	await _start()
	var victim = game.dungeon.get_node("Entrance/Warden")
	var hero = game.player
	var chest: Vector3 = victim._chest.global_position
	var d: Vector3 = chest - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))
	victim.take_rime_hit(1, chest, true)
	game.atelier.equip("left", game.atelier.KINDS.find("grasp"))
	hero.trigger(2, true)
	hero.trigger(2, false)
	await _ticks(43)
	var lifted: Vector3 = victim._chest.global_position
	_check(lifted.y > chest.y + .5 and victim.frozen, "No lifted frozen pose")
	await _ticks(13)
	_check(not is_instance_valid(victim) and not game.atelier.focus.left.captive.target, "Grasp held a dead victim")
	_check_shatter([lifted])
	game.queue_free()
	await process_frame

func _ordinary() -> void:
	await _start()
	var warden = game.dungeon.get_node("Entrance/Warden")
	var cantor = game.dungeon.get_node("Entrance/Cantor")
	warden.take_rime_hit(1, warden._chest.global_position, true)
	await _ticks(150)
	_check(not warden.frozen, "Warden did not thaw")
	warden.take_hit(warden.hp, warden._chest.global_position)
	# A lethal first ice hit never starts the freeze window.
	cantor.take_rime_hit(cantor.hp, cantor._chest.global_position, false)
	_check(_effects(BURST).is_empty(), "Unfrozen death used ice")
	_check(_effects(game.spells.shatter.resource_path).size() == 2, "Changed ordinary death")
	_check(game.player.get_node("Audio/Shatter").playing, "Missing ordinary death sound")
	_count(2)
	game.queue_free()
	await process_frame

func _run() -> void:
	await _projectiles()
	await _lift()
	await _ordinary()
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	print("Rimebind frozen death errors ", errors)
	quit(1 if errors else 0)
