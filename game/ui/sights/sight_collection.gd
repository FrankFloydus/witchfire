extends Node
## Cosmetic progress shared across runs. Copy tuning and camera resets never change it.
const Rewards = preload("res://game/ui/sights/sight_rewards.gd")
const FILE := "user://sustained_sights.cfg"
const CACHE := &"sustained_sight_rewards"
var rewards := Rewards.new()
var _path := FILE
var _baseline := {}
var _pending := false

func load_progress(saved_id: String) -> void:
	if "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		_path = ""
		var test: Variant = get_tree().get_meta(&"sight_collection_test_file", "")
		if test is String and test.begins_with("user://sight-test-") and test.ends_with(".cfg"):
			if test.trim_prefix("user://").is_valid_filename():
				_path = test
	rewards.restore(_read())
	rewards.keep_equipped(saved_id)
	_baseline = rewards.snapshot()
	rewards.changed.connect(_schedule_save)

func bind(spells, atelier) -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.died.connect(_slain.bind(enemy))
	spells.enemy_hit.connect(rewards.hit)
	for side in atelier.focus:
		var kind := &"witchfire" if side == "left" else &"void"
		var wrist = atelier.focus[side]
		wrist.beam.scorched.connect(rewards.hit.bind(kind).unbind(1))
		wrist.captive.struck.connect(rewards.hit.bind(kind))

func _slain(_at: Vector3, enemy: Node) -> void:
	rewards.kill(enemy)

func save_carried() -> void:
	if not rewards.carried.is_empty():
		_pending = true
		_save()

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
	# A profile can bring its equipped mark from a different machine.
	# Preserve that unlock without fabricating kills or other achievements.
	previous.carried.merge(rewards.carried)
	if not previous.carried.is_empty():
		merged["carried"] = previous.carried
	var error := _write(merged)
	if error == OK:
		_baseline = current
		_pending = false
	else:
		push_warning("Could not save crosshair progress. " + error_string(error))

func _exit_tree() -> void:
	_save()
