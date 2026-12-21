extends SceneTree
## Exercise real enemy types and a ConfigFile round trip entirely in memory.
const Rewards := preload("res://game/ui/sights/sight_rewards.gd")
const WARDEN := preload("res://game/characters/enemies/warden/SCN_Warden.tscn")
const CANTOR := preload("res://game/characters/enemies/cantor/SCN_Cantor.tscn")
const IDS := ["A1", "A2", "A3", "A4", "B2", "C4", "D2", "E1", "E2", "E3", "E4", "F1", "F2", "F3", "F4"]
var rewards := Rewards.new()
var earned: Array[String] = []
var changes := 0
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _defaults() -> void:
	rewards.restore({"id": "D4", "kills": -1, "wardens": "4", "cantors": true,
		"void": INF, "witchfire": 3.5, "mixed": NAN, "escapes": []})
	_check(rewards.is_open("C2") and Rewards.DEFAULT_ID == "C2", "Missing New Moon")
	for id in IDS:
		_check(not rewards.is_open(id) and not rewards.goal(id).is_empty(), "Initial state " + id)
	for id in ["", "c2", "D4", "X1"]:
		_check(not rewards.is_open(id) and rewards.goal(id).is_empty(), "Unknown ID " + id)
	var wall := StaticBody3D.new()
	rewards.hit(null, &"void")
	rewards.hit(wall, &"witchfire")
	rewards.kill(wall)
	wall.free()
	var target := WARDEN.instantiate()
	for kind in [&"preview", &"enemy", &"combined", &""]:
		rewards.hit(target, kind)
	target.free()
	_check(changes == 0 and earned.is_empty(), "Credit for a miss, preview or invalid save")

func _reload() -> void:
	var store := ConfigFile.new()
	var data := rewards.snapshot()
	data["id"] = "A1"
	store.set_value("sights", "counts", data)
	var saved := ConfigFile.new()
	_check(saved.parse(store.encode_to_text()) == OK, "In-memory progress save")
	var before := changes
	rewards.restore(saved.get_value("sights", "counts", {}))
	_check(changes == before and not rewards.snapshot().has("id"), "Restore changed the profile")
	_check(rewards.goal("E2") == "Slay Wardens  2 / 4", "Partial progress lost")
	_check(rewards.is_open("E1") and not rewards.is_open("E4"), "Mixed progress lost")

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	rewards.changed.connect(func(): changes += 1)
	rewards.unlocked.connect(func(id: String): earned.append(id))
	_defaults()
	for i in 12:
		var enemy := (CANTOR if i % 4 == 0 else WARDEN).instantiate()
		# Five mixed targets, two fire-only, two Void-only. Vary the fatal hit order.
		var first := &"witchfire" if i % 2 == 0 else &"void"
		var second := &"void" if i % 2 == 0 else &"witchfire"
		if i < 9:
			rewards.hit(enemy, first)
			rewards.hit(enemy, first)
		rewards.kill(enemy)
		rewards.kill(enemy)
		if i < 5:
			rewards.hit(enemy, second)
			rewards.hit(enemy, second)
		enemy.free()
		if i == 0:
			_check(earned == ["A1", "B2"] and changes == 3, "First kill or repeated hits")
		if i == 2:
			_reload()
	_check(not rewards.is_open("E3"), "Escape credited without victory")
	rewards.escape()
	rewards.escape()
	var expected := {"kills": 12, "wardens": 9, "cantors": 3, "void": 7,
		"witchfire": 7, "mixed": 5, "escapes": 2}
	_check(rewards.snapshot() == expected and changes == 28, "Duplicate or missing event")
	earned.sort()
	_check(earned == IDS, "Expected each reward once, got " + str(earned))
	for id in IDS:
		_check(rewards.is_open(id), "Still locked " + id)
	print("Sight rewards. Unlocked ", earned.size(), ". Errors ", failures)
	quit(1 if failures else 0)
