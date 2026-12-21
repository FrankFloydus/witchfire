extends SceneTree
## Use --measure without --fixed-fps for real elapsed times. Image readback
## is restricted to fixed-step visual checks and the final idle report.
const LAB := preload("res://lab/performance/performance_lab.tscn")
const Samples := preload("res://lab/performance/measurements.gd")
var lab
var panel
var errors := 0
var render := false
var measure := false
var mode := "retro"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--test-no-mouse-capture" not in args:
		quit(3)
		return
	render = DisplayServer.get_name() != "headless"
	measure = "--measure" in args
	if measure and (not render or "--fixed-fps" in OS.get_cmdline_args()):
		push_error("Use a rendered, real-time run for --measure")
		quit(3)
		return
	if "--native" in args:
		mode = "native"
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _key(k: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = k
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func _save(label: String) -> void:
	if render:
		await RenderingServer.frame_post_draw
		var path := "res://proof/lab-%s-%s.png" % [mode, label]
		_check(root.get_texture().get_image().save_png(path) == OK, "Capture " + label)

func _wait_idle() -> void:
	var deadline := Time.get_ticks_msec() + 180000
	while lab.busy and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not lab.busy, "Never returned to idle")

func _controls() -> void:
	panel.set_option("count", 50)
	panel.set_option("distance", 2)
	panel.set_option("mix", 2)
	for i in 4: await process_frame
	_check(lab.stage.actors.size() == 50 and lab.stage.actors.all(func(e): return e.ranged), "Far Cantors")
	await _save("far")
	panel.set_option("pooling", true)
	panel.set_option("budget", true)
	panel.set_option("repeats", 2)
	_key(KEY_R)
	for i in 385: await process_frame
	_check(lab.records.size() == 1 and panel._rows.is_empty(), "Mid-series report changed the HUD")
	_check(lab._bank.reused == 50 and lab._bank.particles == 5000, "Maximum wave")
	_key(KEY_ESCAPE)
	_check(panel._rows.size() == 1 and not panel.get_node("%Export").disabled, "Lost partial report")
	_check(lab._bank.idle_count == 0 and lab._bank.active_count == 0, "Interrupted pool")
	panel.get_node("%Reset").pressed.emit()
	panel.set_option("count", 1)
	panel.set_option("distance", 1)
	panel.set_option("mix", 1)
	panel.set_option("sound", true)
	panel.set_option("lights", false)
	await process_frame
	_key(KEY_R)
	_check(lab.busy and panel.get_node("%Run").disabled, "Run shortcut or lock")
	panel.set_option("count", 45)
	_check(panel.settings().count == 1, "Unlocked control")
	await _wait_idle()
	_check(lab.records.size() == 2, "Two runs")
	if lab.records.size() == 2:
		_check(lab.records[0].created == 1 and lab.records[1].reused == 1, "Run failed cold/warm")
		_check(lab.records[1].particles == 1000 and panel._rows[0].n == 2, "Single actor budget")
	panel.get_node("%Reset").pressed.emit()
	_check(lab.records.is_empty() and lab.get_node("Limited").idle_count == 0, "Reset")
	panel.set_option("count", 20)
	panel.set_option("mix", 0)
	panel.set_option("distance", 0)
	panel.set_option("lights", true)
	panel.set_option("sound", false)
	panel.set_option("repeats", 1)
	panel.set_option("budget", false)
	panel.set_option("pooling", false)
	for i in 3: await process_frame
	_key(KEY_C)
	for i in 96: await process_frame
	_check(lab.phase == lab.Phase.DEBRIS and lab._bank.active_count == 20, "Missing first warmup")
	_key(KEY_ESCAPE)
	_check(not lab.busy and lab.records.is_empty() and lab._bank.active_count == 0, "Stop")
	for i in 10: await process_frame
	_check(lab.get_node("Full").get_child_count() == 0, "Orphaned instances")

func _run() -> void:
	var tuning := FileAccess.get_sha256("res://data/tuning/TUN_Game.json")
	var limit := Engine.max_fps
	var sync := DisplayServer.window_get_vsync_mode() if render else -1
	lab = LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	panel = lab.panel
	if mode == "native": _key(KEY_V)
	for i in 18: await process_frame
	_check(lab.display.retro == (mode == "retro"), "Retro shortcut")
	_check(lab.stage.actors.size() == 20 and lab.stage.actors.filter(func(e): return e.ranged).size() == 10, "Default scene")
	_check(not lab.busy and panel.get_node("%Export").disabled, "Idle UI")
	if not measure:
		await _save("ready")
		await _controls()
	if "--repeat" in OS.get_cmdline_user_args(): panel.set_option("repeats", 3 if measure else 2)
	var repeats: int = panel.settings().repeats
	panel.get_node("%Compare").pressed.emit()
	_check(lab.busy and lab._plan.size() == 4 * repeats + 1, "Comparison schedule")
	if not measure and render:
		for i in 2:
			for j in 71: await process_frame
			_check(lab.stage.actors.all(func(e): return e.frozen), "Frozen group")
			await _save("frozen" if i == 0 else "budget-frozen")
			for j in 23: await process_frame
			await _save("full" if i == 0 else "limited")
			while lab.busy and lab._job.wave == 0 and lab._job.variant == 1 + 2 * i:
				await process_frame
	await _wait_idle()
	for i in 6: await process_frame
	_check(lab.records.size() == 4 * repeats and panel._rows.size() == 4, "Warmups leaked into results")
	for row in lab.records:
		_check(row.wave >= 1 and row.frames > 1, "Invalid sample interval")
		_check(row.kill >= row.dispatch and row.peak >= row.kill and row.p95 > 0., "Missing frame costs")
		_check(row.reused == (20 if row.variant & 1 else 0), "Misreported reuse")
		_check(row.particles == (5000 if row.variant & 2 else 20000), "Budget not applied")
	_check(lab.get_node("Full").idle_count == 20 and lab.get_node("Limited").idle_count == 20, "Pool retention")
	_check(panel._stats.active == 0 and panel._stats.idle == 40, "Stale pool counts")
	_check(panel.get_node("%Export").disabled == false, "Export disabled")
	_check(Engine.max_fps == limit and (not render or DisplayServer.window_get_vsync_mode() == sync), "Frame pacing leaked")
	var out := "res://proof/lab-%s-%s.csv" % [mode, "timed" if measure else ("check" if render else "headless")]
	_check(Samples.write_csv(out, lab.records, lab._setup) == OK, "Export failed")
	var file := FileAccess.open(out, FileAccess.READ)
	_check(file.get_csv_line().size() == Samples.CSV.size(), "CSV header")
	for row in lab.records:
		var values := file.get_csv_line()
		_check(values.size() == Samples.CSV.size() and values[0] == row.label, "CSV row")
	_check(FileAccess.get_sha256("res://data/tuning/TUN_Game.json") == tuning, "Settings changed")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	await _save("results" if not measure else "timed")
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(40, 88)
	panel._table.gui_input.emit(click)
	_check(panel._selected == 2 and lab.graph._caption.begins_with("Budget "), "Graph selection")
	panel.set_option("count", 8)
	await process_frame
	await process_frame
	_check(lab._setup.count == 20 and lab.stage.actors.size() == 8, "Edited previous measurements")
	lab.queue_free()
	for i in 16:
		await process_frame
		OS.delay_msec(10)
	print("Performance Lab ", mode, " · ", out, " · errors ", errors)
	quit(1 if errors else 0)
