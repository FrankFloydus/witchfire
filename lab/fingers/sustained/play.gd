extends "res://lab/fingers/motion/tuning/session.gd"
## Isolated dual-cast experiment. No changes to the combined sphere in Motion.
@onready var grip := $Grip
@onready var flame := $GreenFlame

@onready var collection := $Collection
@onready var sights := $Crosshairs/Sights
@onready var _open: Button = $Crosshairs/Open
var choosing := false

func _ready() -> void:
	hud.get_node("Play/Reticle").hide()
	collection.bind(spells, flame)
	sights.bind(collection.rewards, display.post)
	sights.retro_requested.connect(request.bind(&"retro"))
	_open.pressed.connect(_set_picker.bind(true))
	sights.picked.connect(_picked)
	sights.close_requested.connect(_set_picker.bind(false))
	grip.bind(player.hands, trial.left)
	player.bind(grip, flame)
	controls.get_node("Tabs/Preview").text = "Preview flame"
	hud.get_node("Play/Hints/Controls").text = "WASD Move   ·   Shift Run   ·   Space Jump   ·   F Mouse look   ·   Hold RMB Flame   ·   LMB Void"
	super._ready()
	trial.casts._show_hint("Hold RMB   Witchfire    ·    LMB   Void    ·    C   Crosshair    ·    R   Tuning")

func _finish(won: bool) -> void:
	if won and not ended:
		collection.rewards.escape()
	super._finish(won)
	_update_sights()

func _preview(on: bool) -> void:
	super._preview(on)
	if previewing:
		player.preview_only()

func _restore_tuning() -> void:
	super._restore_tuning()
	var mark: Variant = tuning.section("sights").get("id")
	if mark is String:
		sights.select_id(mark)

func _collect_tuning() -> void:
	super._collect_tuning()
	tuning.set_section("sights", {"id": sights.selected_id}, _tuning_ready)

func _picked(_id: String) -> void:
	_tuning_changed()
	_flush_tuning()
	_set_picker(false)

func _set_picker(on: bool) -> void:
	if ended or choosing == on:
		return
	if on:
		_release()
		panel = false
		atlas = false
	choosing = on
	trial.casts.get_node("Notice").visible = not on
	hud.get_node("Play").visible = not on
	sights.present_grid(on)
	_sync()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not ended:
		if event.keycode == KEY_C or (choosing and event.keycode == KEY_ESCAPE):
			_set_picker(not choosing)
			get_viewport().set_input_as_handled()
			return
		if choosing and event.is_action_pressed(&"retro"):
			request(&"retro")
			get_viewport().set_input_as_handled()
			return
	if not choosing:
		super._input(event)

func _sync() -> void:
	super._sync()
	if choosing:
		get_tree().paused = true
	_update_sights()

func _update_sights() -> void:
	sights.set_playing(not (atlas or ended))
	_open.visible = not (choosing or ended or atlas) and hud.get_node("Play/Header").visible
	sights.set_state(player.targeting, display.retro, display.post.get_shader_parameter("pixels"))

func _process(delta: float) -> void:
	if not choosing:
		super._process(delta)
	_update_sights()
