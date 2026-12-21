extends SceneTree
## Guarded Play test. The meter comparison uses a fixed sample for identical timing across video modes.
var errors := 0
var game
var panel: Panel

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _click(button: Control) -> void:
	var hover := InputEventMouseMotion.new()
	hover.position = button.get_global_rect().get_center()
	hover.global_position = hover.position
	root.push_input(hover, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = down
		root.push_input(event, true)

func _key(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event, true)

func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var output := "res://proof/casting-%s-%d.png" % [label, root.size.x]
	_check(root.get_texture().get_image().save_png(output) == OK, "Could not render " + output)

func _run() -> void:
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	panel = game.controls.get_node("Casting")
	for i in 8:
		await process_frame
	var controls = game.controls
	_check(not panel.is_visible_in_tree() and not controls.casting.overlay, "Visible on first play")
	game.request(&"settings")
	_check(paused and panel.is_visible_in_tree(), "R did not reveal dual casting")
	_check(not panel.get_global_rect().intersects(game.hud.get_node("Play/HandSettings").get_global_rect()), "Overlapping panels")
	var alternate: Button = panel.get_node("Alternating")
	alternate.disabled = true
	_click(alternate)
	_check(controls.casting.mode == "independent", "Disabled button activated")
	alternate.disabled = false
	_click(alternate)
	_check(controls.casting.mode == "alternating" and not panel.get_node("Independent").button_pressed, "Alternate")
	panel.get_node("Synchronized").grab_focus()
	_key(KEY_ENTER)
	_check(controls.casting.mode == "synchronized", "Keyboard mode")
	panel.get_node("Left").grab_focus()
	_key(KEY_RIGHT)
	_check(is_equal_approx(controls.casting.left_speed, 1.05), "Keyboard step")
	panel.get_node("Left").value = 0.5
	panel.get_node("Right").value = 2.0
	_click(panel.get_node("Overlay"))
	_check(controls.casting.overlay and controls.casting.left_speed == 0.5 and controls.casting.right_speed == 2.0, "Limits or overlay")
	_check(panel.get_node("Left/Readout").text == "50%" and panel.get_node("Right/Readout").text == "200%", "Percent labels")
	await _capture("settings")
	_click(controls.get_node("Tabs/Retro"))
	_check(panel.is_visible_in_tree() and game.hud.get_node("Play/Settings").visible, "Retro tab")
	_click(panel.get_node("Reset"))
	_check(controls.casting.mode == "independent" and controls.casting.overlay and controls.casting.left_speed == 1.0 and controls.casting.right_speed == 1.0, "Timing reset")
	_click(panel.get_node("Alternating"))
	_check(not game.cast_meter.is_visible_in_tree(), "Meter shown over tuning")
	game.request(&"settings")
	_check(not paused and not panel.is_visible_in_tree(), "Close settings")
	var meter: Panel = game.cast_meter
	_check(meter.is_visible_in_tree() and game.tuning.section("casting").overlay, "Meter not enabled")
	_check(meter.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Meter intercepts clicks")
	game.set_physics_process(false)
	var stats = game.telemetry
	stats.record_cast({"side": "both", "action": "projectile", "instance_id": 1})
	stats.record_damage(120, "both")
	stats.advance(0.9)
	for i in 36:
		var side := "left" if i % 2 == 0 else "right"
		stats.record_cast({"side": side, "action": "projectile", "instance_id": i + 2})
		if i % 5 != 0:
			stats.record_damage(20, side)
		stats.advance(0.25)
	meter.update_stats(stats.snapshot())
	await _capture("meter-retro")
	game.request(&"retro")
	await _capture("meter-native")
	var profile: Dictionary = controls.casting.duplicate()
	var previous: int = stats.session
	_key(KEY_BACKSPACE)
	_check(stats.session == previous + 1 and meter._stats.elapsed == 0., "Backspace reset")
	_check(meter._stats.total.hits == 0 and meter._stats.total.casts == 0 and meter._stats.events.is_empty(), "Stale meter")
	stats.record_damage(4, "left", previous)
	_check(stats.snapshot().total.damage == 0, "Previous session hit counted")
	stats.record_damage(2, "left")
	game.request(&"settings")
	_check(not meter.is_visible_in_tree(), "R did not hide meter")
	_click(panel.get_node("ResetMeter"))
	_check(stats.snapshot().total.damage == 0 and stats.session == previous + 2, "Reset button")
	_check(profile == controls.casting and stats.enabled and paused, "Meter reset changed settings or pause")
	game.tuning.set_section("casting", {"mode": "bad", "overlay": "no", "left_speed": -3, "right_speed": 1.37}, false)
	controls.restore(game)
	_check(controls.casting.mode == "independent" and not controls.casting.overlay, "Invalid profile")
	_check(controls.casting.left_speed == 1.0 and is_equal_approx(controls.casting.right_speed, 1.35), "Fallback and rounding")
	controls.restore(game)
	_check(controls.casting.mode == "independent" and panel.get_node("Right/Readout").text == "135%", "Repeated restore")
	game.request(&"settings")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	# Let the dummy mixer release the dungeon's queued audio.
	for i in 14:
		await process_frame
		OS.delay_msec(10)
	print("Casting UI. Errors ", errors)
	quit(1 if errors else 0)
