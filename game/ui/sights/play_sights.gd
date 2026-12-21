extends CanvasLayer
## The room shader draws the mark. The HUD still owns the charge ring.
@onready var picker := $Sights
@onready var collection := $Collection
var choosing := false
var _game

func bind(game: Node) -> void:
	_game = game
	var reticle := game.get_node("HUD/Play/Reticle")
	for part in ["Sight", "Heart", "HeartShadow"]:
		reticle.get_node(part).hide()
	var saved: Dictionary = game.tuning.section("sights")
	var id: String = saved.id if saved.get("id") is String else ""
	collection.load_progress(id)
	collection.bind(game.spells, game.atelier)
	picker.bind(collection.rewards, game.display.post)
	picker.select_id(id)
	picker.size_slider.value = game._slider_value(picker.size_slider, saved.get("size"), 1.)
	game.tuning.set_section("sights", _settings(), false)
	picker.size_slider.value_changed.connect(_settings_changed.unbind(1))
	picker.retro_requested.connect(game.request.bind(&"retro"))
	picker.picked.connect(_picked)
	picker.close_requested.connect(_menu.bind(false))
	$Open.pressed.connect(_menu.bind(true))

func _settings() -> Dictionary:
	return {"id": picker.selected_id, "size": picker.size_slider.value}

func _settings_changed() -> void:
	_sync_aim()
	_game.tuning.set_section("sights", _settings())
	_game._tuning_changed()

func _picked(_id: String) -> void:
	collection.save_carried()
	_settings_changed()
	_menu(false)

func _menu(open: bool) -> void:
	if _game.ended or choosing == open:
		return
	if open:
		_game._release()
	else:
		_game._flush_tuning()
	choosing = open
	_game.hud.get_node("Play").visible = not open
	picker.present_grid(open)
	_game._sync()

func shortcut(event: InputEventKey) -> bool:
	if _game.atelier.selecting:
		return false
	if event.pressed and not event.echo:
		if event.keycode == KEY_K or (choosing and event.keycode == KEY_ESCAPE):
			_menu(not choosing)
			return true
		if choosing and event.is_action_pressed(&"retro"):
			_game.request(&"retro")
			return true
	return false

func sync() -> void:
	var playing: bool = not (_game.atlas or _game.panel or _game.ended or _game.atelier.selecting)
	$Open.visible = playing and not choosing and _game.hud.get_node("Play/Header").visible
	picker.visible = playing
	picker.set_playing(playing)
	_sync_aim()

func _process(_delta: float) -> void:
	if _game and picker.visible:
		_sync_aim()

func _sync_aim() -> void:
	picker.set_state(_game.player.targeting, _game.display.retro)

func finish(won: bool) -> void:
	if won:
		collection.rewards.escape()
	choosing = false
	picker.present_grid(false)
	sync()
