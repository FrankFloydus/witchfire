extends RefCounted
## Each slot has a frozen comparison pose, an editable copy and a save baseline.
const OUTFITS := ["res://lab/ring/slots/left.tres", "res://lab/ring/slots/right.tres"]
const FINGERS := ["index_fit", "middle_fit", "thumb_fit"]
const POSES := ["rest_", "clasp_", "push_", "cupped_"]
const FIELDS := ["base", "tip", "at", "wrap"]
const BACKUPS := "user://ring_backups"

var message := ""
var _slots: Array[Dictionary] = []
var _backup_root := BACKUPS

# Tests can redirect all six files to isolated user data.
func _init(paths := PackedStringArray()) -> void:
	paths = paths.duplicate()
	if paths.is_empty():
		for outfit_path in OUTFITS:
			var outfit := load(outfit_path)
			for key in FINGERS:
				paths.append(outfit.get(key).resource_path)
	else:
		assert(paths.size() == 6)
		_backup_root = paths[0].get_base_dir().path_join("backups")
	for path in paths:
		var source := FileAccess.get_file_as_bytes(path)
		var fit := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		_slots.append({
			"path": path, "before": fit.duplicate(true), "working": fit.duplicate(true),
			"saved": fit, "source": source
		})

func get_fit(hand: int, finger: int) -> Resource:
	return _slots[hand * 3 + finger].working

func original(hand: int, finger: int) -> Resource:
	return _slots[hand * 3 + finger].before

func _read(fit: Resource, pose: int) -> Dictionary:
	var state := {}
	for key in FIELDS:
		state[key] = fit.get(POSES[pose] + key)
	return state

func snapshot(hand: int, finger: int, pose: int) -> Dictionary:
	return _read(get_fit(hand, finger), pose)

func _valid(state: Dictionary) -> bool:
	if not state.has_all(FIELDS) or not state.base is Vector2 or not state.tip is Vector2:
		return false
	if not state.wrap is Vector3 or not (state.at is float or state.at is int):
		return false
	var profile: Vector3 = state.wrap
	return (state.base.is_finite() and state.tip.is_finite() and state.base != state.tip
		and is_finite(state.at) and state.at >= 0.0 and state.at <= 1.0 and profile.is_finite()
		and profile.x >= 3.0 and profile.x <= 68.0 and absf(profile.y) <= 89.0 and absf(profile.z) <= 80.0)

func put(hand: int, finger: int, pose: int, data: Dictionary) -> bool:
	if hand < 0 or hand > 1 or finger < 0 or finger > 2 or pose < 0 or pose > 3 or not _valid(data):
		return false
	var fit := get_fit(hand, finger)
	for key in FIELDS:
		if fit.get(POSES[pose] + key) != data[key]:
			fit.set(POSES[pose] + key, data[key])
	return true

func reset_pose(hand: int, finger: int, pose: int) -> void:
	put(hand, finger, pose, _read(original(hand, finger), pose))

func pose_dirty(hand: int, finger: int, pose: int) -> bool:
	var slot := _slots[hand * 3 + finger]
	return _read(slot.working, pose) != _read(slot.saved, pose)

func dirty_count() -> int:
	var count := 0
	for hand in 2:
		for finger in 3:
			for pose in 4:
				if pose_dirty(hand, finger, pose):
					count += 1
	return count

# Keep the source header, UID, script link and unrelated values byte-for-byte.
# ResourceSaver would omit properties equal to the current script defaults.
func _component(value: float) -> String:
	for decimals in [1, 3, 6, 9]:
		var text := String.num(value, decimals)
		if Vector2(text.to_float(), 0.0).x == value:
			return text
	return String.num(value, 17)

func _literal(value: Variant) -> String:
	if value is Vector2:
		return "Vector2(%s, %s)" % [_component(value.x), _component(value.y)]
	if value is Vector3:
		return "Vector3(%s, %s, %s)" % [_component(value.x), _component(value.y), _component(value.z)]
	return String.num(value, 17)

func _encode(slot: Dictionary) -> PackedByteArray:
	var remaining := {}
	for prefix in POSES:
		for key in FIELDS:
			var property: String = prefix + key
			if slot.working.get(property) != slot.saved.get(property):
				remaining[property] = slot.working.get(property)
	var text: String = slot.source.get_string_from_utf8()
	var lines := text.split("\n")
	var body := -1
	for i in lines.size():
		if lines[i].strip_edges() == "[resource]":
			body = i
			break
	if body < 0:
		return PackedByteArray()
	var binding := -1
	for i in range(body + 1, lines.size()):
		var key := lines[i].get_slice("=", 0).strip_edges()
		if key == "script":
			binding = i
		if not remaining.has(key):
			continue
		var ending := "\r" if lines[i].ends_with("\r") else ""
		lines[i] = key + " = " + _literal(remaining[key]) + ending
		remaining.erase(key)
	# Godot discards script properties encountered before the script binding.
	if binding < 0:
		return PackedByteArray()
	for key in remaining:
		var ending := "\r" if lines[binding].ends_with("\r") else ""
		lines.insert(binding + 1, key + " = " + _literal(remaining[key]) + ending)
	return "\n".join(lines).to_utf8_buffer()

func _write_new(path: String, data: PackedByteArray) -> Error:
	if FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var wrote := file.store_buffer(data)
	file.close()
	if not wrote or FileAccess.get_file_as_bytes(path) != data:
		return ERR_FILE_CANT_WRITE
	return OK

func _check_source(slot: Dictionary) -> Error:
	var path: String = slot.path
	if not FileAccess.file_exists(path) or FileAccess.get_file_as_bytes(path) != slot.source:
		message = "%s changed outside Ring Atelier. Reopen the scene before saving." % path.get_file()
		return ERR_BUSY
	var probe := FileAccess.open(path, FileAccess.READ_WRITE)
	if not probe:
		message = "%s is locked or read-only. Check the project folder permissions." % path.get_file()
		return ERR_FILE_NO_PERMISSION
	probe.close()
	return OK

func _stage(item: Dictionary) -> Error:
	var slot: Dictionary = item.slot
	var err := _write_new(item.backup, slot.source)
	if err != OK:
		message = "Could not back up %s. Check available disk space." % slot.path.get_file()
		return err
	item.data = _encode(slot)
	if item.data.is_empty():
		message = "Unrecognized resource format in %s." % slot.path.get_file()
		return ERR_FILE_CORRUPT
	err = _write_new(item.temp, item.data)
	if err != OK:
		message = "Could not stage %s. Check the project folder permissions." % slot.path.get_file()
		return err
	var check := ResourceLoader.load(item.temp, "", ResourceLoader.CACHE_MODE_IGNORE)
	for i in 4:
		if not check or check.get_script() != slot.working.get_script() or _read(check, i) != _read(slot.working, i):
			message = "Could not verify the saved values for %s." % slot.path.get_file()
			return ERR_INVALID_DATA
	return OK

# Prepare and verify the whole batch before replacing even one source.
func _commit(items: Array[Dictionary]) -> Error:
	for item in items:
		var err := _stage(item)
		if err != OK:
			return err
	for item in items:
		var err := _check_source(item.slot)
		if err != OK:
			return err
		var path: String = item.slot.path
		err = DirAccess.rename_absolute(item.temp, path)
		item.replaced = err == OK or not FileAccess.file_exists(path)
		if err != OK:
			message = "Could not replace %s." % path.get_file()
			return err
	return OK

func _rollback(item: Dictionary) -> bool:
	var path: String = item.slot.path
	if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) != item.data:
		return false
	var recovery: String = item.temp + ".restore"
	if _write_new(recovery, item.slot.source) != OK:
		return false
	return DirAccess.rename_absolute(recovery, path) == OK

func save_changes() -> Error:
	var items: Array[Dictionary] = []
	var id := "%s-%d-%d" % [Time.get_datetime_string_from_system().replace(":", "-"), OS.get_process_id(), Time.get_ticks_usec()]
	var folder := _backup_root.path_join(id)
	for slot in _slots:
		var changed := false
		for pose in 4:
			var current := _read(slot.working, pose)
			if not _valid(current):
				message = "Invalid pose in %s. Reset the pose and try again." % slot.path.get_file()
				return ERR_INVALID_DATA
			changed = changed or current != _read(slot.saved, pose)
		if not changed:
			continue
		var err := _check_source(slot)
		if err != OK:
			return err
		var path: String = slot.path
		items.append({"slot": slot, "backup": folder.path_join(path.get_file()),
			"temp": path.get_base_dir().path_join("." + id + "-" + path.get_file()), "replaced": false})
	if items.is_empty():
		message = "Nothing to save."
		return OK
	var result := DirAccess.make_dir_recursive_absolute(folder)
	if result != OK:
		message = "Could not create the backup folder in user data."
		return result
	result = _commit(items)
	for item in items:
		if result == OK:
			item.slot.saved = item.slot.working.duplicate(true)
			item.slot.source = item.data
		elif item.replaced and not _rollback(item):
			message += " Restore %s manually from %s." % [item.slot.path.get_file(), folder]
		if FileAccess.file_exists(item.temp):
			DirAccess.remove_absolute(item.temp)
	if result == OK:
		var noun := "file" if items.size() == 1 else "files"
		message = "Saved %d calibration %s. Backups in %s." % [items.size(), noun, folder]
	return result
