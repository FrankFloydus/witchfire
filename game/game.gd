extends Node

const SHORTCUTS := [&"look", &"free_cursor", &"settings", &"map", &"retro", &"nearest", &"textures", &"new", &"retry"]
@onready var dungeon = $Stage/Dungeon
@onready var player = $Stage/Witch
@onready var spells = $Stage/Spells
@onready var hud = $HUD
@onready var display = $Display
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
		enemy.died.connect(spells.explode)
	var prefs: Dictionary = get_tree().get_meta(&"witchfire_video", {})
	if not prefs.is_empty():
		display.low = prefs.low
		display.nearest = prefs.nearest
		display.retro = prefs.retro
		hud.get_node("Play/Settings")._preset(prefs.pixels, prefs.levels, prefs.dither)
		display.refresh()
	_sync()

func _adjusted(pixels: float, levels: float, dither: float) -> void:
	display.adjust(pixels, levels, dither)
	if panel and not display.retro:
		request(&"retro")

func _start() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.active = true

func _cast(kind: StringName, origin: Vector3, direction: Vector3, power: float) -> void:
	spells.cast(kind, origin, direction, power, player.eye.global_position)

func _slain() -> void:
	kills += 1
	$Stage/Witch/Audio/Shatter.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_release()

func _release() -> void:
	player.cancel()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.set_aiming(false)

func _input(event: InputEvent) -> void:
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
			var prefs := {"low": display.low, "nearest": display.nearest, "retro": display.retro}
			for key in [&"pixels", &"levels", &"dither"]:
				prefs[key] = display.post.get_shader_parameter(key)
			tree.set_meta(&"witchfire_video", prefs)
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
	_sync()

func _sync() -> void:
	get_tree().paused = panel or atlas
	hud.set_options(display.low, display.nearest, display.retro, panel, atlas)

func _finish(won: bool) -> void:
	if ended:
		return
	ended = true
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
