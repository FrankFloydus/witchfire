extends Node

signal save_status_changed(text: String)

const SHORTCUTS := [&"look", &"free_cursor", &"settings", &"map", &"retro", &"nearest", &"textures", &"new", &"retry"]
@onready var dungeon = $Stage/Dungeon
@onready var practice = $Stage/Practice
var _practicing := false
@onready var player = $Stage/Witch
@onready var spells = $Stage/Spells
@onready var hud = $HUD
@onready var display = $Display
@onready var _save_timer: Timer = $SaveTuning
@onready var _hand_settings = $HUD/Play/HandSettings
@onready var controls = $HUD/Play/CastControls
@onready var camera = $CastCamera
@onready var sights = $PlaySights
@onready var atelier = $Stage/Atelier
var telemetry := preload("res://framework/combat/cast_telemetry.gd").new()
@onready var cast_meter = preload("res://game/ui/hud/UI_CastMeter.tscn").instantiate()
var _meter_elapsed := 0.
var previewing := false
var _cursor_free := false
var _focused := true
var _framing := Vector3.ZERO
var tuning := preload("res://framework/core/tuning_store.gd").new()
var _tuning_ready := false
var _unsaved := false
var kills := 0
var ended := false
var panel := false
var atlas := false
var _revealed := {}
var _here := Vector2i.MAX
var _last_yaw := INF

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		$Stage/Witch/Audio/Drone.play()
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.shoot.connect(spells.shoot)
		enemy.died.connect(_enemy_died.bind(enemy))
	_save_timer.timeout.connect(_flush_tuning)
	_hand_settings.adjusted.connect(_hand_adjusted)
	save_status_changed.connect(_hand_save_status)
	$HUD/Play/Header/Retro.text = "Tuning"
	$HUD/Play/Header/Retro.tooltip_text = "Casting, camera, hands and Retro (R)"
	tuning.load_settings(get_tree())
	atelier.bind(self)
	$HUD/Play.add_child(cast_meter)
	atelier.casts.executed.connect(_cast)
	spells.damage_dealt.connect(telemetry.record_damage)
	spells.enemy_hit.connect(_leave_practice.unbind(2))
	for side in atelier.HANDS:
		var wrist = atelier.focus[side]
		wrist.beam.combat = spells.combat
		wrist.beam.damage_dealt.connect(telemetry.record_damage.bind(side))
		wrist.beam.scorched.connect(_leave_practice.unbind(2))
		wrist.captive.struck.connect(_leave_practice.unbind(1))
		wrist.captive.damage_dealt.connect(telemetry.record_damage.bind(side))
		wrist.practice_damage.connect(telemetry.record_damage.bind(side))
	camera.bind(player)
	spells.camera_contact.connect(camera.contact)
	controls.attach(hud.get_node("Play/Settings"))
	controls.changed.connect(_camera_changed)
	controls.meter_reset_requested.connect(_reset_meter)
	controls.preview_requested.connect(_preview)
	controls.profile_changed.connect(_preview_profile)
	controls.copy_requested.connect(_copy_tuning)
	controls.close_requested.connect(request.bind(&"settings"))
	save_status_changed.connect(controls.set_save_status)
	_restore_tuning()
	_collect_tuning()
	sights.bind(self)
	_tuning_ready = true
	_sync()

func _camera_changed() -> void:
	camera.configure(controls.channel, controls.grasp)
	camera.motion.configure(controls.camera_motion)
	atelier.playback.configure(controls.channel)
	atelier.configure_casting(controls.casting)
	telemetry.configure(controls.casting)
	_meter_elapsed = .1
	_tuning_changed()

func _preview_profile() -> void:
	if previewing:
		_preview(true)

func _preview(on: bool) -> void:
	previewing = on and panel and not ended
	controls.set_preview(previewing)
	# Rehearse the same clips and lens while the dungeon and player stay paused.
	atelier.process_mode = PROCESS_MODE_ALWAYS if previewing else PROCESS_MODE_INHERIT
	camera.process_mode = PROCESS_MODE_ALWAYS if previewing else PROCESS_MODE_PAUSABLE
	camera.cancel()
	if not previewing:
		atelier.cancel(true)
	elif controls.lifting:
		atelier.preview_grasp()
	else:
		atelier.preview_charge()

func _copy_tuning() -> void:
	_flush_tuning()
	controls.show_copy_result(_copy_text(tuning.as_json()))

func _copy_text(text: String) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) or "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		return false
	DisplayServer.clipboard_set(text)
	return DisplayServer.clipboard_get().replace("\r\n", "\n") == text

func _restore_tuning() -> void:
	controls.restore(self)
	_camera_changed()
	var hands := tuning.section("hands")
	_framing = Vector3(
		_slider_value(_hand_settings.get_node("Height"), hands.get("height"), 0.0),
		_slider_value(_hand_settings.get_node("Angle"), hands.get("angle"), 0.0),
		_slider_value(_hand_settings.get_node("Spacing"), hands.get("spacing"), 0.0))
	_hand_settings.set_values(_framing.x, _framing.y, _framing.z)
	_apply_hand_framing()
	var video := tuning.section("video")
	if video.is_empty():
		return
	for key in ["low", "nearest", "retro"]:
		if video.get(key) is bool:
			display.set(key, video[key])
	var settings: Control = hud.get_node("Play/Settings")
	settings._preset(
		_slider_value(settings.get_node("Pixels"), video.get("pixels"), display.post.get_shader_parameter("pixels")),
		_slider_value(settings.get_node("Levels"), video.get("levels"), display.post.get_shader_parameter("levels")),
		_slider_value(settings.get_node("Dither"), video.get("dither"), display.post.get_shader_parameter("dither"))
	)
	display.refresh()

func _slider_value(slider: Range, value: Variant, fallback: float) -> float:
	if (value is float or value is int) and is_finite(value) and value >= slider.min_value and value <= slider.max_value:
		return snappedf(value, slider.step)
	return fallback

func _casting_preferences() -> Dictionary:
	return controls.casting

func _collect_tuning() -> void:
	tuning.set_section("casting", _casting_preferences(), _tuning_ready)
	tuning.set_section("camera_motion", controls.camera_motion, _tuning_ready)
	tuning.set_section("channel", controls.channel, _tuning_ready)
	tuning.set_section("grasp_camera", controls.grasp, _tuning_ready)
	tuning.set_section("hands", {"height": _framing.x, "angle": _framing.y,
			"spacing": _framing.z}, _tuning_ready)
	var video := {"low": display.low, "nearest": display.nearest, "retro": display.retro}
	for key in ["pixels", "levels", "dither"]:
		video[key] = display.post.get_shader_parameter(key)
	tuning.set_section("video", video, _tuning_ready)

func _apply_hand_framing() -> void:
	player.hands.set_hand_framing(_framing.x, _framing.y, _framing.z)
	atelier.paint.set_hand_framing(_framing.x, _framing.y, _framing.z)

func _hand_adjusted(height_px: float, angle_deg: float, spacing_px: float) -> void:
	_framing = Vector3(height_px, angle_deg, spacing_px)
	_apply_hand_framing()
	_tuning_changed()

func _hand_save_status(status: String) -> void:
	if is_instance_valid(_hand_settings):
		_hand_settings.get_node("Status").text = "Saved to project" if status == "Saved" and tuning.in_project() else status

func _tuning_changed() -> void:
	if not _tuning_ready:
		return
	# Take the snapshot now. On window close the HUD may already be gone.
	_collect_tuning()
	_unsaved = true
	_save_timer.start()
	save_status_changed.emit("Saving…")

func _flush_tuning() -> void:
	if not _unsaved:
		return
	var error := tuning.save()
	_unsaved = error != OK
	if _unsaved:
		push_warning("Could not save tuning. " + error_string(error))
	if _save_timer.is_inside_tree():
		_save_timer.stop()
		save_status_changed.emit("Save failed" if _unsaved else "Saved")

func _exit_tree() -> void:
	_flush_tuning()

func _adjusted(pixels: float, levels: float, dither: float) -> void:
	display.adjust(pixels, levels, dither)
	if panel and not display.retro:
		request(&"retro")
	else:
		_tuning_changed()

func _start() -> void:
	# Only defer the first wake-up. Turning back never pacifies an active fight.
	_practicing = _facing_practice(.96)
	if not _practicing:
		_wake_enemies()

func _facing_practice(threshold: float) -> bool:
	var offset: Vector3 = practice.global_position - player.global_position
	offset.y = 0.
	return player.global_position.z > -2. and -player.global_basis.z.dot(offset.normalized()) > threshold

func _wake_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.active = true

func _leave_practice() -> void:
	if _practicing:
		_practicing = false
		_wake_enemies()

func _cast(ctx) -> void:
	telemetry.record_cast(ctx)
	if ctx.action == "projectile":
		# Keep the emitting wrist through flight, even if the player changes spells.
		spells.cast(ctx.payload, ctx.origin, ctx.direction, ctx.power, player.eye.global_position,
				ctx.side, telemetry.session, camera.motion.launch(ctx), ctx)

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if _practicing and not _facing_practice(.94):
		_leave_practice()
	if not telemetry.enabled:
		return
	telemetry.advance(delta)
	_meter_elapsed += delta
	if _meter_elapsed >= .1:
		cast_meter.update_stats(telemetry.snapshot())
		_meter_elapsed = 0.

func _reset_meter() -> void:
	telemetry.reset()
	cast_meter.update_stats(telemetry.snapshot())
	_meter_elapsed = 0.

func _enemy_died(at: Vector3, victim: Node3D) -> void:
	# Any killing blow can break the ice. Copy the last painting before tree exit.
	if victim.frozen:
		spells.shatter_frozen(at, victim)
	else:
		spells.explode(at)
		$Stage/Witch/Audio/Shatter.play()

func _slain() -> void:
	kills += 1

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
		_sync()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		_flush_tuning()
		if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
			_focused = false
			_release()
			_sync()

func _release() -> void:
	if previewing:
		_preview(false)
	camera.cancel()
	player.cancel(true)
	_set_capture(false)
	hud.set_aiming(false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_BACKSPACE and event.pressed and not event.echo:
		if telemetry.enabled and (cast_meter.visible or panel):
			_reset_meter()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.shift_pressed and not get_tree().paused:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if event.pressed:
				atelier.cycle_robe(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			get_viewport().set_input_as_handled()
			return
	if not (ended or panel or atlas) and event is InputEventKey and not event.echo:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and (event.keycode == KEY_C or atelier.paired_action(event)):
			get_viewport().set_input_as_handled()
			return
		if sights.shortcut(event):
			get_viewport().set_input_as_handled()
			return
		if sights.choosing:
			return # Let the focused tile receive ordinary GUI navigation.
		if atelier.shortcut(event):
			get_viewport().set_input_as_handled()
			return
	# Jump is polled in physics. A focused HUD button also accepts Space.
	if not (ended or panel or atlas) and event.is_action(&"jump"):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		for key in SHORTCUTS:
			if event.is_action_pressed(key):
				request(key)
				get_viewport().set_input_as_handled()
				return

func request(action: StringName) -> void:
	match action:
		&"new", &"retry":
			if action == &"retry" and not ended:
				return
			var tree := get_tree()
			_flush_tuning()
			tree.set_meta(&"witchfire_seed", randi() if action == &"new" else dungeon.layout_seed)
			_release()
			tree.paused = false
			tree.reload_current_scene.call_deferred()
			return
	if ended:
		return
	match action:
		&"look", &"free_cursor":
			if not panel and not atlas:
				_cursor_free = not _cursor_free
			panel = false
			atlas = false
			_release()
		&"map":
			atlas = not atlas
			panel = false
			_release()
			_last_yaw = INF
		&"settings":
			panel = not panel
			atlas = false
			_release()
		&"retro":
			display.retro = not display.retro
			display.post.set_shader_parameter("retro", display.retro)
		&"nearest":
			display.nearest = not display.nearest
			display.refresh()
		&"textures":
			display.low = not display.low
			display.refresh()
	if action in [&"retro", &"nearest", &"textures"]:
		_tuning_changed()
	_sync()

func _sync() -> void:
	if not panel and _hand_settings.visible:
		_flush_tuning()
	var paused: bool = ended or panel or atlas or atelier.selecting or sights.choosing or _cursor_free or not _focused
	get_tree().paused = paused
	cast_meter.visible = telemetry.enabled and not paused
	_set_capture(not paused)
	hud.set_aiming(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	hud.set_options(display.low, display.nearest, display.retro, panel, atlas)
	_hand_settings.visible = panel
	controls.present(panel)
	atelier.picker.visible = not (panel or atlas or ended or sights.choosing)
	sights.sync()

func _set_capture(capture: bool) -> void:
	if DisplayServer.get_name() == "headless" or "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		return
	var mode := Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode

func _finish(won: bool) -> void:
	if ended:
		return
	ended = true
	cast_meter.hide()
	sights.finish(won)
	atelier.picker.hide()
	_release()
	hud.show_result(won, kills)
	$Stage/Witch/Audio.process_mode = PROCESS_MODE_ALWAYS
	$Stage/Witch/Audio/Drone.stop()
	($Stage/Witch/Audio/Escape if won else $Stage/Witch/Audio/Defeat).play()
	get_tree().paused = true

func _process(_delta: float) -> void:
	if ended:
		return
	hud.update_state(player.hp, player.charge, player.awake, player.targeting, player.max_hp)
	var current: Vector2i = dungeon.cell(player.global_position)
	if current != _here:
		_here = current
		for place: Vector2i in dungeon.tiles:
			if place.distance_squared_to(_here) <= 6:
				_revealed[place] = true
		_last_yaw = INF
	if atlas and _last_yaw != player.rotation.y:
		_last_yaw = player.rotation.y
		hud.update_map(_revealed.keys(), _here, dungeon.exit_tile, _last_yaw)
	if dungeon.goal and player.global_position.distance_to(dungeon.goal.global_position) < 1.16:
		_finish(true)
