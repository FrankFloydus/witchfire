extends SceneTree
## Godot 4.8 snapshots from before the dungeon rules moved to a resource.
const Dungeon := preload("res://game/environments/catacombs/SCN_Dungeon.tscn")
const Plan := preload("res://framework/world/dungeon_plan.gd")
const Profile := preload("res://framework/world/dungeon_profile.gd")
const RULES := preload("res://data/encounters/generation/GEN_Dungeon.tres")

var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func _plan(rules: Profile, seed_id := 7649) -> Plan:
	var plan := Plan.new(rules)
	plan.generate(seed_id)
	return plan

func _digest(plan: Plan) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes([plan.tiles, plan.rooms, plan.pillars, plan.monsters,
		plan.finish, plan.lamps, plan.pieces, plan.state]))
	return context.finish().hex_encode()

func _reference() -> void:
	_check(_digest(_plan(RULES)) == "12c3cf44fe07cd69209734ca77b18e16d0bb08880e166ff2cf46196de84e4da2",
		"Authored plan changed")
	var digests := PackedStringArray()
	for seed_id in 128:
		digests.append(_digest(_plan(RULES, seed_id)))
	_check("".join(digests).sha256_text() == "06f04d0e3bcf7de2d030cf52330b17c1a71ec119141111ad5fbc73496117c7ba",
		"Layout, encounters or decoration changed for seeds 0 through 127")

func _layout() -> void:
	var rules := RULES.duplicate() as Profile
	rules.extra_routes = 0.0
	_check(_plan(rules).tiles.size() == 150, "Mandatory connections")
	rules.extra_routes = 1.0
	_check(_plan(rules).tiles.size() == 169, "Optional connections")
	rules.narrow_room_chance = 0.0
	rules.shallow_room_chance = 0.0
	rules.pillar_omission_chance = 0.0
	var full := _plan(rules)
	for room in full.rooms.values():
		_check(room.w == (1 if room.i == 1 else 2) and room.d == (1 if room.i < 3 else 2),
			"Room dimensions for %d" % room.i)
	rules.pillar_omission_chance = 1.0
	var sparse := _plan(rules)
	_check(sparse.pillars.size() < full.pillars.size() and sparse.monsters == full.monsters,
		"Skipping pillars must preserve encounter draws")

func _encounters() -> void:
	var rules := RULES.duplicate() as Profile
	rules.spawn_warden = false
	rules.spawn_cantor = false
	var other_rooms := _plan(RULES).monsters.filter(func(m): return m[3] != 1)
	_check(_plan(rules).monsters == other_rooms, "Entrance rolls shifted later rooms")
	rules.pair_chance = 0.0
	rules.warden_chance = 0.0
	var plan := _plan(rules)
	var wardens := plan.monsters.filter(func(m): return m[0] == "warden")
	_check(plan.monsters.size() == 8 and wardens.size() == 1 and wardens[0][3] == plan.tiles[plan.finish].room,
		"Only the exit should receive a Warden alongside its Cantor")
	rules.always_pair_at_exit = false
	_check(_plan(rules).monsters.size() == 7, "Exit follows pair chance")
	rules.pair_chance = 1.0
	_check(_plan(rules).monsters.size() == 14, "Every chamber gets both enemies")

func _scene() -> void:
	var dungeon = Dungeon.instantiate()
	_check(dungeon.profile == RULES and dungeon.layout_seed == 7649, "Scene defaults")
	var entrance := dungeon.get_node("Entrance") as Node3D
	var lamp := entrance.get_node("Lamp100") as Marker3D
	lamp.position.y += 0.5
	root.add_child(dungeon)
	_check(is_instance_valid(entrance) and dungeon.has_node("Wings/Sanctum")
		and dungeon.lamps[100].y == lamp.global_position.y, "Authored rooms and lamp edits")
	dungeon.free()

	dungeon = Dungeon.instantiate()
	dungeon.profile = RULES.duplicate()
	dungeon.profile.spawn_cantor = false
	dungeon.profile.warden_chance = 1.0
	dungeon.profile.pair_chance = 0.0
	dungeon.profile.always_pair_at_exit = false
	root.add_child(dungeon)
	_check(dungeon.goal != null and dungeon.find_children("Warden", "", true, false).size() == 8
		and dungeon.find_children("Cantor", "", true, false).is_empty(), "Encounter edits at seed 7649")
	dungeon.free()

	dungeon = Dungeon.instantiate()
	dungeon.profile = RULES.duplicate()
	dungeon.profile.extra_routes = 0.0
	root.add_child(dungeon)
	_check(dungeon.tiles.size() == 150 and dungeon.has_node("Wings/Chamber3")
		and dungeon.has_node("Entrance/Cantor"), "Layout edits at seed 7649 and isolated spawn overrides")
	dungeon.free()

func _run() -> void:
	_reference()
	_layout()
	_encounters()
	_scene()
	print("Dungeon profiles complete. Errors ", errors)
	quit(1 if errors else 0)
