extends RefCounted
## Keep totals across dungeons. Target identities belong to the current run.
signal unlocked(id: String)
signal changed()

const DEFAULT_ID := "C2"
const GOALS := {
	"A1": ["kills", 1], "A2": ["kills", 3], "A3": ["kills", 7], "A4": ["witchfire", 3],
	"B2": ["cantors", 1], "C4": ["kills", 12], "D2": ["cantors", 3],
	"E1": ["mixed", 2], "E2": ["wardens", 4], "E3": ["escapes", 1], "E4": ["mixed", 5],
	"F1": ["void", 3], "F2": ["void", 7], "F3": ["witchfire", 7], "F4": ["wardens", 2],
}
const LABELS := {
	"kills": "Slay enemies", "wardens": "Slay Wardens", "cantors": "Slay Cantors",
	"witchfire": "Burn enemies", "void": "Hit enemies with Void",
	"mixed": "Hit enemies with both spells", "escapes": "Escape the dungeon",
}

var carried := {}
var _totals := {}
var _seen := {}

func _init() -> void:
	restore({})

func restore(data: Dictionary) -> void:
	_seen.clear()
	carried.clear()
	if data.get("carried") is Dictionary:
		for id in GOALS:
			if data.carried.get(id) is bool and data.carried[id]:
				carried[id] = true
	for key in LABELS:
		# JSON decodes whole counts as floats. Ignore invalid values and old IDs.
		var count: Variant = data.get(key, 0)
		_totals[key] = 0
		if count is int or (count is float and is_finite(count) and count == floorf(count)):
			_totals[key] = maxi(0, int(count))

func snapshot() -> Dictionary:
	return _totals.duplicate()

func keep_equipped(id: String) -> void:
	if GOALS.has(id) and not is_open(id):
		carried[id] = true

func is_open(id: String) -> bool:
	if carried.has(id):
		return true
	if not GOALS.has(id):
		return id == DEFAULT_ID
	var rule: Array = GOALS[id]
	return _totals[rule[0]] >= rule[1]

func goal(id: String) -> String:
	if not GOALS.has(id):
		return ""
	var rule: Array = GOALS[id]
	var progress := mini(_totals[rule[0]], rule[1])
	var label: String = LABELS[rule[0]]
	return "%s  %d / %d" % [label, progress, rule[1]]

func _first(enemy: Node, event: StringName) -> bool:
	# A fatal hit can arrive just after died, while the enemy awaits queue_free.
	if not is_instance_valid(enemy) or not enemy.is_in_group(&"enemies"):
		return false
	var id := enemy.get_instance_id()
	if not _seen.has(id):
		_seen[id] = {}
	if _seen[id].has(event):
		return false
	_seen[id][event] = true
	return true

func hit(enemy: Node, kind: StringName) -> void:
	if kind not in [&"witchfire", &"void"] or not _first(enemy, kind):
		return
	var other := &"witchfire" if kind == &"void" else &"void"
	var both: bool = _seen[enemy.get_instance_id()].has(other)
	_credit(String(kind), "mixed" if both else "")

func kill(enemy: Node) -> void:
	if _first(enemy, &"kill"):
		_credit("kills", "cantors" if enemy.ranged else "wardens")

func escape() -> void:
	_credit("escapes")

func _credit(primary: String, secondary := "") -> void:
	_totals[primary] += 1
	if not secondary.is_empty():
		_totals[secondary] += 1
	changed.emit()
	for id in GOALS:
		var rule: Array = GOALS[id]
		if not carried.has(id) and (rule[0] == primary or rule[0] == secondary) and _totals[rule[0]] == rule[1]:
			unlocked.emit(id)
