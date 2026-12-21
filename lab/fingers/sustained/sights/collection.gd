extends Node
## Trial-specific cosmetic progress. Copy tuning and camera resets never change it.
const Rewards = preload("rewards.gd")
const FILE := "user://sustained_sights.cfg"
const CACHE := &"sustained_sight_rewards"
var rewards := Rewards.new()
var _path := FILE
var _baseline := {}
var _pending := false

func bind(spells, flame) -> void:
	if "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		_path = ""
		var test: Variant = get_tree().get_meta(&"sight_collection_test_file", "")
		if test is String and test.begins_with("user://sight-test-") and test.ends_with(".cfg"):
			if test.trim_prefix("user://").is_valid_filename():
				_path = test
	rewards.restore(_read())
	_baseline = rewards.snapshot()
	rewards.changed.connect(_schedule_save)
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.died.connect(_slain.bind(enemy))
	flame.scorched.connect(_burn)
	spells.void_hit.connect(rewards.hit.bind(&"void"))

func _burn(target: Node, _at: Vector3) -> void:
	rewards.hit(target, &"witchfire")

func _slain(_at: Vector3, enemy: Node) -> void:
	rewards.kill(enemy)

func _schedule_save() -> void:
	# A fatal blow can advance more than one goal on the same physics tick.
	_pending = true
	_save.call_deferred()

func _read() -> Dictionary:
	if _path.is_empty():
		return get_tree().get_meta(CACHE, {})
	var file := ConfigFile.new()
	if file.load(_path) != OK:
		return {}
	var data: Variant = file.get_value("sights", "counts", {})
	return data if data is Dictionary else {}

func _write(data: Dictionary) -> Error:
	if _path.is_empty():
		get_tree().set_meta(CACHE, data)
		return OK
	var file := ConfigFile.new()
	file.set_value("sights", "counts", data)
	var temp := "%s.%d.tmp" % [_path, OS.get_process_id()]
	var result := file.save(temp)
	if result == OK:
		result = DirAccess.rename_absolute(temp, _path)
	return result

func _save() -> void:
	if not _pending:
		return
	# Add only this window's new events to the latest file on disk. A stale
	# window must never roll back a cosmetic earned in a different dungeon.
	var previous := Rewards.new()
	previous.restore(_read())
	var merged := previous.snapshot()
	var current := rewards.snapshot()
	for key in current:
		merged[key] = maxi(merged[key], _baseline[key]) + current[key] - _baseline[key]
	var error := _write(merged)
	if error == OK:
		_baseline = current
		_pending = false
	else:
		push_warning("Could not save crosshair progress. " + error_string(error))

func _exit_tree() -> void:
	_save()
