extends Node

signal save_status_changed(text: String)

const SHORTCUTS := [&"look", &"free_cursor", &"settings", &"map", &"retro", &"nearest", &"textures", &"new", &"retry"]
@onready var dungeon = $Stage/Dungeon
@onready var player = $Stage/Witch
@onready var spells = $Stage/Spells
@onready var hud = $HUD
@onready var display = $Display
@onready var _save_timer: Timer = $SaveTuning
@onready var _hand_settings = $HUD/Play/HandSettings
@onready var _has_hand_settings := scene_file_path in ["res://game/main.tscn", "res://game/atelier.tscn"]
var _framing := Vector3.ZERO
var tuning := preload("res://game/tuning_store.gd").new()
var _tuning_ready := false
var _unsaved := false
var kills := 0
var ended := false
var panel := false
var atlas := false
var _revealed := {}
var _here := Vector2i.MAX
var _last_yaw := INF
var atelier: Node

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		$Stage/Witch/Audio/Drone.play()
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.shoot.connect(spells.shoot)
		enemy.died.connect(spells.explode)
	_save_timer.timeout.connect(_flush_tuning)
	if _has_hand_settings:
		_hand_settings.adjusted.connect(_hand_adjusted)
		save_status_changed.connect(_hand_save_status)
		$HUD/Play/Header/Retro.text = "Tuning"
		$HUD/Play/Header/Retro.tooltip_text = "Hand position and Retro settings (R)"
	tuning.load_settings(get_tree())
	_restore_tuning()
	_collect_tuning()
	_tuning_ready = true
	_sync()
	if has_node("Stage/Atelier"):
		atelier = $Stage/Atelier
		atelier.bind(self)
		_apply_hand_framing()
	elif scene_file_path == "res://game/main.tscn":
		$HUD/Play/Hints/Controls.text += "   ·   B Atelier"

func _restore_tuning() -> void:
	if _has_hand_settings:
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

func _collect_tuning() -> void:
	if _has_hand_settings:
		tuning.set_section("hands", {"height": _framing.x, "angle": _framing.y,
				"spacing": _framing.z}, _tuning_ready)
	var video := {"low": display.low, "nearest": display.nearest, "retro": display.retro}
	for key in ["pixels", "levels", "dither"]:
		video[key] = display.post.get_shader_parameter(key)
	tuning.set_section("video", video, _tuning_ready)

func _apply_hand_framing() -> void:
	player.hands.set_hand_framing(_framing.x, _framing.y, _framing.z)
	if atelier:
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
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.active = true

func _cast(kind: StringName, origin: Vector3, direction: Vector3, power: float) -> void:
	spells.cast(kind, origin, direction, power, player.eye.global_position)

func _slain() -> void:
	kills += 1
	$Stage/Witch/Audio/Shatter.play()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready():
		_flush_tuning()
		if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
			_release()

func _release() -> void:
	player.cancel()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.set_aiming(false)

func _input(event: InputEvent) -> void:
	if not (ended or panel or atlas) and event is InputEventKey and not event.echo:
		if event.pressed and event.keycode == KEY_B and scene_file_path in ["res://game/main.tscn", "res://game/atelier.tscn"]:
			if not atelier:
				atelier = load("res://player/atelier/atelier.tscn").instantiate()
				$Stage.add_child(atelier)
				atelier.bind(self)
				_apply_hand_framing()
			else:
				atelier.set_enabled(not atelier.enabled)
			get_viewport().set_input_as_handled()
			return
		if atelier and atelier.enabled and atelier.shortcut(event):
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
		&"look":
			var grab := Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
			panel = false
			atlas = false
			_release()
			if grab and not "--test-no-mouse-capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				hud.set_aiming(true)
		&"free_cursor":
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
	get_tree().paused = panel or atlas or (atelier != null and atelier.selecting)
	hud.set_options(display.low, display.nearest, display.retro, panel, atlas)
	_hand_settings.visible = _has_hand_settings and panel
	if atelier:
		atelier.picker.visible = atelier.enabled and not (panel or atlas or ended)

func _finish(won: bool) -> void:
	if ended:
		return
	ended = true
	if atelier:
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
