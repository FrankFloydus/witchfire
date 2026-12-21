extends SceneTree
# godot --headless --path . --script res://tests/ring_session.gd -- --test-no-mouse-capture
const Session = preload("res://lab/ring/bench/session.gd")

# Simulate losing access to file two after replacing file one.
class LateConflict extends Session:
	var probes := 0
	func _check_source(slot: Dictionary) -> Error:
		probes += 1
		if probes == 4:
			message = "Conflict during save."
			return ERR_BUSY
		return super._check_source(slot)

var faults := 0
var folder := "user://ring-session-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var paths := PackedStringArray()

func check(ok: bool, label: String) -> void:
	if not ok:
		faults += 1
		push_error(label)

func write_test(path: String, data: PackedByteArray) -> bool:
	if not path.begins_with(folder + "/"):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	var wrote := file.store_buffer(data)
	file.close()
	return wrote

func fixtures() -> bool:
	if DirAccess.make_dir_absolute(folder) != OK:
		return false
	var preview := Session.new()
	for hand in 2:
		var outfit := load(Session.OUTFITS[hand])
		for finger in 3:
			var master: Resource = outfit.get(Session.FINGERS[finger])
			var path := folder.path_join(master.resource_path.get_file())
			var source := FileAccess.get_file_as_string(master.resource_path)
			if hand == 0 and finger == 1:
				# Exercise a saved UID, missing defaults and mixed line endings.
				var lines := source.replace("\r\n", "\n").split("\n")
				if not lines[0].contains("uid="):
					var uid := ResourceUID.id_to_text(ResourceUID.create_id())
					lines[0] = lines[0].trim_suffix("]") + " uid=\"%s\"]" % uid
				for i in range(lines.size() - 1, 0, -1):
					match lines[i].get_slice("=", 0).strip_edges():
						"rest_base", "push_base": lines.remove_at(i)
						"[resource]", "clasp_wrap": lines[i] += "\r"
				source = "\n".join(lines)
			if not write_test(path, source.to_utf8_buffer()):
				return false
			paths.append(path)
			var working := preview.get_fit(hand, finger)
			check(working != master and working != preview.original(hand, finger), "Shared resource")
			for pose in 4:
				check(working.frame(pose) == master.frame(pose) and working.wrap(pose) == master.wrap(pose), "Wrong slot")
	return paths.size() == 6

func files() -> Array[PackedByteArray]:
	var result: Array[PackedByteArray] = []
	for path in paths:
		result.append(FileAccess.get_file_as_bytes(path))
	return result

func roundtrip() -> void:
	var session := Session.new(paths)
	var initial := files()
	check(session.save_changes() == OK and not DirAccess.dir_exists_absolute(folder + "/backups"), "No-op save")
	var original := session.snapshot(0, 1, 0)
	var data := original.duplicate()
	for sample in [Vector3.ZERO, Vector3(NAN, 1, 2), Vector3(80, 0, 0), Vector3(16, 0, INF)]:
		data.wrap = sample
		check(not session.put(0, 1, 0, data), "Accepted invalid profile")
	data.wrap = Vector3(3, -89, 80)
	data.tip = data.base
	check(not session.put(0, 1, 0, data), "Zero axis")
	data.tip = Vector2(315.189, 47.1)
	data.at = NAN
	check(not session.put(0, 1, 0, data) and session.dirty_count() == 0, "Invalid placement")
	data.at = 0.348723913
	data.base += Vector2(0.25, 4.8123)
	check(session.put(0, 1, 0, data), "Radius minimum")
	session.get_fit(0, 1).clasp_wrap = Vector3(68, 89, -80)
	session.get_fit(1, 2).push_tip = Vector2(388.812, 91.25)
	check(session.dirty_count() == 3 and session.pose_dirty(1, 2, 2), "Wrong dirty count")
	check(session.original(0, 1).rest_base == original.base and files() == initial, "Edited source before Save")
	var result := session.save_changes()
	check(result == OK, "Save failed " + session.message)
	if result != OK:
		return
	check(session.dirty_count() == 0, "Baseline did not advance")
	var fresh := Session.new(paths)
	check(fresh.snapshot(0, 1, 0) == data, "Precision lost on disk")
	check(fresh.snapshot(1, 2, 2) == session.snapshot(1, 2, 2), "Second file lost")
	var current := files()
	for i in [0, 2, 3, 4]:
		check(initial[i] == current[i], "Untouched file rewritten")
	var old_text := initial[1].get_string_from_utf8()
	var new_text := current[1].get_string_from_utf8()
	check(new_text.begins_with(old_text.get_slice("[resource]", 0)), "Header or dependencies changed")
	check(new_text.count("\r\n") == old_text.count("\r\n"), "Line endings changed")
	check(new_text.contains("rest_base = ") and not new_text.contains("push_base = "), "Missing explicit or unexpected default")
	check(new_text.get_slice("push_tip =", 1) == old_text.get_slice("push_tip =", 1), "Untouched lines changed")
	var backups := folder.path_join("backups")
	var sub := DirAccess.get_directories_at(backups)
	check(sub.size() == 1, "Wrong number of backup folders")
	if sub.size() == 1:
		var backup := backups.path_join(sub[0])
		check(DirAccess.get_files_at(backup).size() == 2, "Wrong number of backups")
		for i in [1, 5]:
			check(FileAccess.get_file_as_bytes(backup.path_join(paths[i].get_file())) == initial[i], "Bad backup")
	session.reset_pose(0, 1, 0)
	check(session.snapshot(0, 1, 0) == original and session.dirty_count() == 1, "Reset lost original")
	check(session.save_changes() == OK, "Second Save failed " + session.message)
	check(FileAccess.get_file_as_string(paths[1]).contains("rest_base = Vector2("), "Default omitted on reset")

func conflicts() -> void:
	var session := Session.new(paths)
	session.get_fit(0, 0).rest_at = 0.2
	session.get_fit(1, 2).push_at = 0.8
	if OS.get_name() == "Windows":
		var unmodified := files()
		check(FileAccess.set_read_only_attribute(paths[5], true) == OK, "Could not set test permissions")
		var result := session.save_changes()
		check(FileAccess.set_read_only_attribute(paths[5], false) == OK, "Could not restore test permissions")
		check(result == ERR_FILE_NO_PERMISSION and files() == unmodified, "Read-only file overwritten")
	var replacement := FileAccess.get_file_as_bytes(paths[5])
	replacement.append(10)
	check(write_test(paths[5], replacement), "External edit setup")
	var before := files()
	check(session.save_changes() == ERR_BUSY and not session.message.is_empty(), "External edit overwritten")
	check(files() == before and session.dirty_count() == 2, "Partial write after stale file")
	var blocked := LateConflict.new(paths)
	blocked.get_fit(0, 0).rest_at = 0.1
	blocked.get_fit(1, 2).push_at = 0.9
	check(blocked.save_changes() == ERR_BUSY and blocked.probes == 4, "Expected late conflict")
	check(files() == before and blocked.dirty_count() == 2, "Rollback failed")
	blocked.get_fit(1, 2).rest_tip = Vector2.INF
	check(blocked.save_changes() == ERR_INVALID_DATA and files() == before, "Direct invalid edit saved")

func cleanup(target: String) -> void:
	if not target.begins_with("user://ring-session-test-") or not DirAccess.dir_exists_absolute(target):
		return
	for sub in DirAccess.get_directories_at(target):
		cleanup(target.path_join(sub))
	for name in DirAccess.get_files_at(target):
		DirAccess.remove_absolute(target.path_join(name))
	DirAccess.remove_absolute(target)

func _initialize() -> void:
	if not fixtures():
		push_error("Cannot prepare the six user data fixtures")
		quit(1)
		return
	roundtrip()
	conflicts()
	cleanup(folder)
	print("Ring session tests complete. Errors ", faults)
	quit(1 if faults else 0)
