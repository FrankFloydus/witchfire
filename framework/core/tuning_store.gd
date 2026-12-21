extends RefCounted
## Merge sections edited in another window and keep the JSON order stable.

const PROJECT := "res://data/tuning/TUN_Game.json"
const PLAYER := "user://tuning.json"
const CACHE := &"witchfire_tuning_cache"
const SECTIONS := ["video", "channel", "grasp_camera", "sights", "hands", "robe_glow", "casting", "camera_motion"]
const DEFAULTS := {"version": 1, "video": {}, "channel": {}}

var _tree: SceneTree
var _path := ""
var _settings := DEFAULTS.duplicate(true)
var _changes := {}


func load_settings(tree: SceneTree) -> void:
	_tree = tree
	_settings = DEFAULTS.duplicate(true)
	_changes.clear()
	if "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		_path = ""
		var test: Variant = tree.get_meta(&"witchfire_tuning_test_file", "")
		if test is String and test.begins_with("user://tuning-test-") and test.ends_with(".json"):
			if test.trim_prefix("user://").is_valid_filename():
				_path = test
	elif OS.has_feature("editor"):
		# F5 and F6 edit the game itself. Never overlay an old player profile.
		_path = PROJECT
	else:
		# Exported builds start with the authored values and write only to user://.
		_path = PLAYER
		# Load only here. Editor recovery must work even if only the backup exists.
		var preset := load(PROJECT) as JSON
		if preset:
			_merge(_settings, preset.data)
	_refresh(_settings)


func in_project() -> bool:
	return _path == PROJECT


func section(key: String) -> Dictionary:
	return _settings.get(key, {}).duplicate() if key in SECTIONS else {}


func set_section(key: String, data: Dictionary, changed := true) -> void:
	if key not in SECTIONS:
		return
	var values := _values(data)
	if changed and values != _settings.get(key, {}):
		_changes[key] = true
	_settings[key] = values


func as_json() -> String:
	return _serialize(_settings)


func _serialize(data: Dictionary) -> String:
	var ordered := {"version": data.version}
	for key in SECTIONS:
		if data.has(key):
			ordered[key] = data[key]
	return JSON.stringify(ordered, "  ", false)


func save() -> Error:
	if not is_instance_valid(_tree):
		return ERR_UNCONFIGURED
	# Merge external changes for storage only. Copy still reflects the controls.
	var merged := _settings.duplicate(true)
	var err := _refresh(merged)
	if err != OK:
		return err
	if _path.is_empty():
		_tree.set_meta(CACHE, merged)
	else:
		err = _write(merged)
	if err == OK:
		_changes.clear()
	return err


func _values(data: Dictionary) -> Dictionary:
	var result := {}
	for key in data:
		var value: Variant = data[key]
		if value is float:
			value = roundf(value * 100.0) / 100.0
			if not is_finite(value):
				continue
		elif value is StringName:
			value = String(value)
		elif not (value is int or value is bool or value is String):
			continue
		result[str(key)] = value
	return result


func _refresh(dest: Dictionary) -> Error:
	var data: Variant
	if _path.is_empty():
		if not _tree.has_meta(CACHE):
			return OK
		data = _tree.get_meta(CACHE)
	else:
		# A shutdown between the two renames leaves the old file here.
		var source := _path if FileAccess.file_exists(_path) else _path + ".bak"
		if not FileAccess.file_exists(source):
			return OK
		var file := FileAccess.open(source, FileAccess.READ)
		if not file:
			return FileAccess.get_open_error()
		var json := JSON.new()
		if json.parse(file.get_as_text()) != OK:
			return ERR_PARSE_ERROR
		data = json.data
	return _merge(dest, data)


func _merge(dest: Dictionary, data: Variant) -> Error:
	# Don't overwrite a newer or incomplete profile with fallback values.
	if not data is Dictionary or data.get("version") not in [1, 1.0]:
		return ERR_INVALID_DATA
	for key in SECTIONS:
		if not _changes.has(key) and data.get(key) is Dictionary:
			var section_values: Dictionary = dest.get(key, {})
			section_values.merge(_values(data[key]), true)
			dest[key] = section_values
	return OK


func _write(merged: Dictionary) -> Error:
	var temp := "%s.%d.tmp" % [_path, OS.get_process_id()]
	var backup := _path + ".bak"
	var bytes := _serialize(merged).to_utf8_buffer()
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var wrote := file.store_buffer(bytes)
	file.close()
	var err := OK
	if not wrote or FileAccess.get_file_as_bytes(temp) != bytes:
		err = ERR_FILE_CANT_WRITE
	elif FileAccess.file_exists(_path):
		err = DirAccess.rename_absolute(_path, backup)
	if err == OK:
		err = DirAccess.rename_absolute(temp, _path)
		if err != OK and FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup, _path)
	if err != OK:
		DirAccess.remove_absolute(temp)
	elif FileAccess.file_exists(backup):
		DirAccess.remove_absolute(backup)
	return err
