extends Control
## Both sight styles are composited once inside the room post-process.
## The collection, labels and reward notices stay above it.
signal picked(id: String)
signal close_requested
signal retro_requested

const PixelArt = preload("res://game/ui/sights/pixel_art.gd")
const Marks = preload("res://game/ui/sights/sight_marks.gd")
const Rewards = preload("res://game/ui/sights/sight_rewards.gd")
const TRIAL_SECONDS := 15
@export var selected_id: String = Rewards.DEFAULT_ID
@onready var size_slider: HSlider = $Picker/Book/Size
@onready var _grid: GridContainer = $Picker/Book/Grid
@onready var _aim: TextureRect = $Ink/Aim
@onready var _book: Panel = $Picker/Book
var rewards := Rewards.new()
var trying := ""
var _time_left := 0.
var _post: ShaderMaterial
var _pitch := -24
var _samples := 24
var _grid_samples := 24
var _inspected := ""
var _density := 0.
var _targeting := false
var _playing := true

func _ready() -> void:
	$Picker/Book/Retro.pressed.connect(retro_requested.emit)
	$Picker/Book/Close.pressed.connect(close_requested.emit)
	for tile in _grid.get_children():
		var id := String(tile.name)
		tile.pressed.connect(_pick.bind(id))
		tile.mouse_entered.connect(_inspect.bind(id))
		tile.mouse_exited.connect(_restore)
		tile.focus_entered.connect(_inspect.bind(id))
		tile.focus_exited.connect(_restore)
	select_id(selected_id)
	present_grid(false)

func bind(progress: Rewards, post: ShaderMaterial) -> void:
	_post = post
	rewards = progress
	rewards.unlocked.connect(_unlocked)
	_refresh()

func _unlocked(id: String) -> void:
	$Unlock.announce(id)
	_refresh()

func _refresh() -> void:
	var total := 0
	for tile in _grid.get_children():
		var owned := rewards.is_open(String(tile.name))
		total += int(owned)
		tile.mark(tile.name == selected_id, owned)
	_book.get_node("Count").text = "%d / %d Unlocked" % [total, _grid.get_child_count()]
	_restore()

func select_id(id: String) -> void:
	selected_id = id if Marks.NAMES.has(id) and rewards.is_open(id) else Rewards.DEFAULT_ID
	if not is_node_ready():
		return
	_end_trial()
	_refresh()

func _pick(id: String) -> void:
	if rewards.is_open(id):
		select_id(id)
		picked.emit(id)
	else:
		# A fitting never changes which sight the player has earned or saved.
		trying = id
		_time_left = TRIAL_SECONDS
		_apply()
		_refresh()
		close_requested.emit()

func _end_trial() -> void:
	trying = ""
	_time_left = 0.
	_apply()
	$Trial.hide()

func _process(delta: float) -> void:
	if trying.is_empty():
		return
	var running: bool = _playing and not get_tree().paused
	$Trial.visible = running and not $Unlock.visible
	if running:
		_time_left -= delta
		if _time_left <= 0.:
			_end_trial()
		else:
			$Trial.text = "Trying  %s    ·    %d s" % [Marks.NAMES[trying], ceili(_time_left)]

func set_playing(playing: bool) -> void:
	if _playing == playing:
		return
	_playing = playing
	_apply()

func present_grid(on: bool) -> void:
	var opening: bool = on and not $Picker.visible
	$Picker.visible = on
	_apply()
	if opening:
		_refresh()
		_show_grid_art()
		_grid.get_node(trying if trying else selected_id).grab_focus()
		_restore()

func _apply() -> void:
	var showing: bool = _playing and not $Picker.visible
	var id := trying if trying else selected_id
	_aim.texture = Marks.texture(id)
	# The TextureRect doubles as a preview when running just this scene.
	_aim.visible = showing and not _post
	if _post:
		_post.set_shader_parameter(&"sight_pitch", float(_pitch) if showing else 0.)
		if showing:
			_post.set_shader_parameter(&"sight_ink", _art(id))

func set_state(targeting: bool, retro: bool) -> void:
	if _targeting != targeting:
		_targeting = targeting
		_aim.material.set_shader_parameter(&"targeting", targeting)
		if _post:
			_post.set_shader_parameter(&"sight_target", targeting)
	var density := get_viewport().get_stretch_transform().x.length()
	# Keep the original display-dependent footprint at 100%. The grid uses
	# fixed swatches so dragging only resamples the one life-size preview.
	var base_pitch := maxi(1, roundi(density / 1.5))
	var base := 32 if base_pitch == 1 and density >= 1.25 else 24
	var side := base * base_pitch * size_slider.value
	# Match the native shader's aim point. Whole texels in even pairs keep
	# the pin centered independently of the size of the world's Retro blocks.
	var step := maxi(1, floori(side / 24.))
	var samples := 2 * roundi(side / (2. * step))
	# Positive pitch means texels. Negative passes the full vector diameter.
	var pitch := step if retro else -(samples * step)
	if _pitch == pitch and _samples == samples and is_equal_approx(_density, density):
		return
	var refresh_grid := _grid_samples != base or (_pitch > 0) != retro or not is_equal_approx(_density, density)
	_grid_samples = base
	_pitch = pitch
	_samples = samples
	_density = density
	_book.get_node("Retro").set_pressed_no_signal(retro)
	if refresh_grid:
		$Unlock.set_style(_grid_samples if retro else 0)
	_apply()
	if $Picker.visible:
		if refresh_grid:
			_show_grid_art()
		_inspect(_inspected)

func _art(id: String) -> Texture2D:
	return PixelArt.texture(id, _samples) if _pitch > 0 else Marks.texture(id)

func _show_grid_art() -> void:
	for tile in _grid.get_children():
		var id := String(tile.name)
		tile.show_art(PixelArt.texture(id, _grid_samples) if _pitch > 0 else Marks.texture(id), _pitch > 0)

func _restore() -> void:
	_inspect(trying if trying else selected_id)

func _inspect(id: String) -> void:
	_inspected = id
	var preview: TextureRect = _book.get_node("Preview")
	preview.texture = _art(id)
	preview.texture_filter = TEXTURE_FILTER_NEAREST if _pitch > 0 else TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var side := _pitch * _samples if _pitch > 0 else -_pitch
	preview.material.set_shader_parameter(&"sight_pitch", float(_pitch))
	preview.size = Vector2.ONE * (side / _density if _density > 0. else float(side))
	preview.position = Vector2(606., 41.) - preview.size * .5
	_book.get_node("Selection").text = "%s   %s" % [id, Marks.NAMES[id]]
	var goal: Label = _book.get_node("Goal")
	var action: Label = _book.get_node("Action")
	if not rewards.is_open(id):
		goal.text = rewards.goal(id)
		action.text = "Click to try for %d seconds" % TRIAL_SECONDS
	elif id == selected_id:
		goal.text = "Equipped   ·   " + Marks.NAMES[id]
		action.text = "Click a locked sight to try it" if trying.is_empty() else "Click to end preview"
	else:
		goal.text = "Unlocked   ·   " + Marks.NAMES[id]
		action.text = "Click to equip"
