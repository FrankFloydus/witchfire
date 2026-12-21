extends SceneTree
## Two instances share a disposable disk file. Neither touches the live profile.
const Collection = preload("res://game/ui/sights/sight_collection.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _instance(id := "") -> Collection:
	var book := Collection.new()
	root.add_child(book)
	book.load_progress(id)
	return book

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var path := "user://sight-test-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(path):
		quit(3)
		return
	set_meta(&"sight_collection_test_file", path)
	var first := _instance("E2")
	first.save_carried()
	var second := _instance("B2")
	var enemy := preload("res://game/characters/enemies/warden/SCN_Warden.tscn").instantiate()
	root.add_child(enemy)
	first.rewards.kill(enemy)
	first.rewards.hit(enemy, &"void")
	await process_frame
	second.rewards.escape()
	second.rewards.hit(enemy, &"void")
	await process_frame
	first.rewards.hit(enemy, &"witchfire")
	first.free() # close before deferred flush
	second.free()
	var fresh := _instance()
	var data := fresh.rewards.snapshot()
	_check(FileAccess.file_exists(path), "No disposable profile")
	_check(fresh.rewards.is_open("E3") and fresh.rewards.is_open("A1"), "A window lost an unlock")
	_check(data["void"] == 2 and data["mixed"] == 1 and data["kills"] == 1, "Stale counts or duplicate write")
	_check(fresh.rewards.is_open("E2") and fresh.rewards.is_open("B2"), "Lost a carried selection")
	_check(data["wardens"] == 1 and data["cantors"] == 0, "A carried mark credited imaginary kills")
	fresh.free()
	enemy.free()
	_check(DirAccess.remove_absolute(path) == OK, "Could not remove temporary file")
	print("Sight storage. Concurrent profiles and shutdown. Errors = ", failures)
	quit(1 if failures else 0)
