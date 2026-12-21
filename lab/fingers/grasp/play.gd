extends "res://lab/fingers/sustained/play.gd"
## Buttons stay attached to the wrists. Spell assignments can change in play.
@export var left_grasp := false
@onready var grasp := $Grasp
@onready var right_grip := $RightGrip
@onready var _swap: Button = $Crosshairs/Swap
var _grasp_tint: Vector3
var _flame_tint: Vector3

func _ready() -> void:
	super._ready()
	player.grasp = grasp
	collection.rewards.void_goal = "Hit enemies with Grasp"
	right_grip.bind(player.hands, trial.right)
	grasp.bind(player)
	grasp.captive.struck.connect(spells.void_hit.emit)
	controls.get_node("Tabs/Preview").text = "Preview grasp"
	_flame_tint = trial.left.ink.get_shader_parameter(&"tint")
	_grasp_tint = trial.right.ink.get_shader_parameter(&"tint")
	# Replace the fixed spell positions in the world pass with the moving lights.
	player.get_node("Head/Eye/GreenFlame").add_to_group(&"choir_dynamic")
	player.get_node("Head/Eye/Sorcery").add_to_group(&"choir_dynamic")
	_equip(get_tree().get_meta(&"grasp_left_hand", left_grasp))

func _update_sights() -> void:
	super._update_sights()
	_swap.visible = _open.visible and not panel

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_X and event.pressed and not event.echo:
		swap_casts()
		get_viewport().set_input_as_handled()
		return
	super._input(event)

func swap_casts() -> void:
	if choosing or atlas or ended:
		return
	_equip(not left_grasp)
	# Keep the assignment through a new dungeon or a retry in this session.
	get_tree().set_meta(&"grasp_left_hand", left_grasp)

func _equip(left: bool) -> void:
	# Resolve the old victim and held input before changing wrist owners.
	player.equip_casts(left, right_grip if left else grip)
	camera.cancel()
	left_grasp = left
	grasp.select_hand(left, trial.left if left else trial.right)
	trial.left.ink.set_shader_parameter(&"tint", _grasp_tint if left else _flame_tint)
	trial.right.ink.set_shader_parameter(&"tint", _flame_tint if left else _grasp_tint)
	if previewing:
		grasp.begin(true)
	var bindings := "LMB  Witchfire    ·    RMB  Grasp" if left else "LMB  Grasp    ·    RMB  Witchfire"
	hud.get_node("Play/Hints/Controls").text = "WASD Move   ·   F Mouse look   ·   %s   ·   X Swap" % bindings
	if player.awake or previewing:
		trial.casts._show_hint(bindings)
	else:
		var key := "RMB" if left else "LMB"
		trial.casts._show_hint("Hold %s to crush    ·    Release early to drop" % key)

func _preview(on: bool) -> void:
	on = on and panel and not ended
	controls.set_preview(on)
	if on == previewing:
		return
	previewing = on
	_set_cast_input(not on)
	player.cancel()
	if on:
		grasp.begin(true)

func _set_cast_input(enabled: bool) -> void:
	player.set_process_input(enabled)
	player.set_process_unhandled_input(enabled)

func _begin_tuning() -> void:
	if grasp.active:
		# Enter a live, damage-free rehearsal, even if a victim is dangling.
		_preview(true)
		return
	super._begin_tuning()
