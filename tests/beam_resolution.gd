extends SceneTree
## Real channel markers, spread rays and damage signals in the Play entrance at 60 Hz.
var game
var errors := 0
var streams := {}
var scorched := []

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

func _aim(target: Node3D) -> void:
	var hero = game.player
	var d: Vector3 = target.get_node("Chest").global_position - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-d.x, -d.z), hero._pitch - atan2(d.y, Vector2(d.x, d.z).length())))

func _practice() -> void:
	_aim(game.practice)
	await _ticks(6)
	game.player.trigger(2, true)
	game.player.trigger(1, true)
	await _ticks(92)
	var rows: Array = game.spells.combat.snapshot()
	var stats: Dictionary = game.telemetry.snapshot()
	_check(streams.size() == 2 and streams.left != streams.right, "One cast ID per wrist")
	var last_frame := {}
	var counts := {"left": 0, "right": 0}
	for row in rows:
		_check(row.delivery == "stream" and row.spell_id == "sustained" and row.marker == "Emit"
			and row.cast_id == streams.get(row.side) and row.source_id == game.player.get_instance_id(),
			"Tick lost the original stream identity")
		_check(row.target_id == game.practice.get_instance_id() and row.attempted == 1 and row.dealt == 1,
			"Unexpected practice hit")
		if row.side not in counts:
			continue
		if last_frame.has(row.side):
			_check(row.physics_frame - last_frame[row.side] == 21, "Spread stacked or tick cadence changed")
		last_frame[row.side] = row.physics_frame
		counts[row.side] += 1
	for side in counts:
		_check(counts[side] == 4 and stats[side].casts == 1 and stats[side].hits == counts[side]
			and stats[side].damage == counts[side], "Tick attribution for " + side)
	_check(game.practice.total_damage == rows.size() and scorched.is_empty(), "Practice damage or enemy signal")

	game.player.trigger(2, false)
	game._reset_meter()
	await _ticks(42)
	game.player.trigger(1, false)
	await _ticks(30)
	stats = game.telemetry.snapshot()
	var tail: Array = game.spells.combat.snapshot().slice(rows.size())
	_check(tail.size() == 2 and stats.total.casts == 0 and stats.total.damage == 2 and stats.right.hits == 2,
		"Reset or opposite release interrupted the surviving beam")
	for row in tail:
		_check(row.cast_id == streams.get("right"), "Surviving beam changed cast ID")

func _finish_enemy() -> void:
	var warden = game.dungeon.get_node("Entrance/Warden")
	var target_id: int = warden.get_instance_id()
	var previous = streams.get("left")
	warden.hp = 1
	game.atelier.focus.left.beam.damage = 3
	_aim(warden)
	game._reset_meter()
	await _ticks(4)
	game.player.trigger(2, true)
	await _ticks(24)
	game.player.trigger(2, false)
	await _ticks(12)
	var rows: Array = game.spells.combat.snapshot()
	var stats: Dictionary = game.telemetry.snapshot()
	_check(streams.get("left") != previous and not rows.is_empty() and rows.back().cast_id == streams.get("left"),
		"Recast reused the old stream")
	_check(not rows.is_empty() and rows.back().target_id == target_id and rows.back().attempted == 3
		and rows.back().dealt == 1 and rows.back().killed, "Beam overkill should count only remaining HP")
	_check(stats.left.damage == 1 and stats.total.hits == 1 and game.kills == 1
		and scorched == [target_id], "Expected one damage event, enemy signal and kill")

func _run() -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	await _ticks(10)
	var config := {"mode": "independent", "left_speed": 1., "right_speed": 1., "overlay": true}
	game.atelier.configure_casting(config)
	game.telemetry.configure(config)
	game.atelier.casts.executed.connect(func(ctx):
		if ctx.action == "stream":
			streams[ctx.side] = ctx.instance_id)
	for side in ["left", "right"]:
		game.atelier.equip(side, game.atelier.KINDS.find("sustained"))
		game.atelier.focus[side].beam.scorched.connect(func(target, _point): scorched.append(target.get_instance_id()))
	await _practice()
	await _finish_enemy()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Beam resolution errors ", errors)
	quit(1 if errors else 0)
