extends SceneTree
## Phase 2A. Trace real F6 casts through delivery and probe enemy reactions in isolation.
const HitContext := preload("res://framework/combat/hits/hit_context.gd")
const Resolver := preload("res://framework/combat/hits/hit_resolver.gd")
var game
var errors := 0
var contacts := 0
var probe := Resolver.new()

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

func _aim(at: Vector3) -> void:
	var hero = game.player
	var d: Vector3 = at - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))

func _resolved(result) -> void:
	contacts += 1
	_check(result.sequence == contacts and result.context.direction.is_normalized(), "Contact order or path")
	_check(result.context.source_id == game.player.get_instance_id() and result.context.cast_id > 0, "Missing cast origin")

func _shots() -> void:
	_aim(game.practice.get_node("Chest").global_position)
	await _ticks(5)
	var hero = game.player
	var session: int = game.telemetry.session
	hero.trigger(2, true)
	hero.trigger(2, false)
	await _ticks(13)
	_check(game.spells._flights.size() == 1 and contacts == 0, "Expected a shot in flight")
	game._reset_meter()
	await _ticks(45)
	_check(game.telemetry.snapshot().total.damage == 0 and game.practice.total_damage == 1, "Late damage after reset")
	game.atelier.equip("left", game.atelier.KINDS.find("quick_fist"))
	game.atelier.equip("right", game.atelier.KINDS.find("rime"))
	for button in [2, 1]:
		hero.trigger(button, true)
		hero.trigger(button, false)
		await _ticks(55)
	var rows: Array = game.spells.combat.snapshot()
	_check(rows.size() == 3 and contacts == 3, "Missing projectile contacts")
	if rows.size() != 3:
		return
	_check(rows[0].session == session and rows[1].session == session + 1, "Launch session drift")
	var cycles := {}
	for i in 3:
		var row: Dictionary = rows[i]
		cycles[row.cast_id] = true
		_check(row.target_id == game.practice.get_instance_id() and row.target_kind == "dummy"
			and row.dealt == 1 and row.attempted == 1 and row.frozen == (i == 2), "Wrong dummy outcome")
		_check(row.spell_id == ["cast", "quick_fist", "rime"][i] and row.side == ["left", "left", "right"][i]
			and row.payload == ["witchfire", "witchfire", "rime_right"][i], "Ability and payload conflated")
	_check(cycles.size() == 3 and game.telemetry.snapshot().total.damage == 2, "Distinct casts and meter")
	_aim(Vector3(0, 1.4, -15))
	await _ticks(5)
	hero.trigger(1, true)
	hero.trigger(1, false)
	await _ticks(100)
	var wall: Dictionary = game.spells.combat.snapshot().back()
	_check(contacts == 4 and wall.target_kind == "surface" and wall.dealt == 0, "Wall dealt damage or lost contact")

func _wave(key: Key, count: int, amount: int) -> void:
	game._reset_meter()
	var start := contacts
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game.atelier.shortcut(event)
	if key == KEY_6:
		await _ticks(70)
	event.pressed = false
	game.atelier.shortcut(event)
	await _ticks(76)
	var rows: Array = game.spells.combat.snapshot().slice(start)
	var bodies := {}
	var damage := 0
	for row in rows:
		_check(row.delivery == "wave" and row.side == "both" and row.cast_id == rows[0].cast_id
			and row.spell_id == ("level_push" if key == KEY_5 else "level_charge"), "Lost wave identity")
		if row.target_kind == "dummy":
			bodies[row.target_id] = true
			damage += row.dealt
	_check(bodies.size() == count and damage == amount and game.telemetry.snapshot().both.damage == amount, "Wave duplicate or drop")

func _hit(enemy: Node, damage: int, ice := false):
	var hit := {"collider": enemy, "position": enemy.get_node("Chest").global_position}
	var ctx := HitContext.new(null, hit, damage, "projectile", Vector3.FORWARD)
	if ice:
		ctx.effects.append(preload("res://data/combat/effects/EFF_ApplyFrozen.tres").resolve())
	ctx.payload = &"rime_left" if ice else &"witchfire"
	return probe.resolve(ctx)

func _enemy() -> void:
	var enemy = preload("res://game/characters/enemies/warden/SCN_Warden.tscn").instantiate()
	enemy.max_hp = 5
	root.add_child(enemy)
	enemy._windup = true
	var light = _hit(enemy, 1)
	_check(not light.interrupted and enemy.winding_up and light.before_hp == 5 and light.after_hp == 4, "Weak bolt cancelled windup")
	var ice = _hit(enemy, 1, true)
	_check(ice.interrupted and not ice.was_frozen and ice.frozen, "Rime interruption")
	var refresh = _hit(enemy, 1, true)
	_check(refresh.was_frozen and refresh.frozen and not refresh.interrupted, "Rime refresh")
	var lethal = _hit(enemy, 5)
	_check(lethal.killed and lethal.was_frozen and not lethal.frozen and lethal.dealt == 2 and lethal.attempted == 5, "Lethal overkill")
	var late = _hit(enemy, 1)
	_check(late.dealt == 0 and not late.killed and late.sequence == lethal.sequence + 1
		and late.context.physics_frame == light.context.physics_frame, "Repeated kill or changed event order")
	await _ticks(2)
	var rows := probe.snapshot()
	rows[0].dealt = 100
	_check(not is_instance_valid(enemy) and probe.snapshot()[0].dealt == 1, "Snapshot lifetime or alias")
	var wall := StaticBody3D.new()
	for i in Resolver.HISTORY_LIMIT:
		probe.resolve(HitContext.new(null, {"collider": wall, "position": Vector3.ZERO}, 1, "projectile", Vector3.FORWARD))
	wall.free()
	rows = probe.snapshot()
	_check(rows.size() == Resolver.HISTORY_LIMIT and rows.front().sequence == 6, "Unbounded or out-of-order history")

func _run() -> void:
	var saved: Dictionary = (load("res://data/tuning/TUN_Game.json") as JSON).data.duplicate(true)
	saved.casting = {"mode": "independent", "left_speed": 1., "right_speed": 1., "overlay": true}
	set_meta(&"witchfire_tuning_cache", saved)
	game = load("res://game/environments/training_ground/LVL_PracticeHall.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _ticks(14)
	game.spells.combat.resolved.connect(_resolved)
	await _shots()
	_aim(Vector3(-9, 1.35, 9))
	await _ticks(6)
	await _wave(KEY_5, 3, 6)
	await _wave(KEY_6, 5, 25)
	await _enemy()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Hit resolution errors ", errors)
	quit(1 if errors else 0)
