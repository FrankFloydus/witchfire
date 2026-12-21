extends "res://lab/fingers/grasp/play.gd"
## Spells change hands, but each wrist keeps its own ink and light.
const Palette := preload("res://lab/fingers/undertow/palette.gd")
const Burst := preload("res://lab/fingers/undertow/burst/burst.gd")

@export var left_magic: Palette
@export var right_magic: Palette
var _new_burst: Burst
var _resume_grasp := false

func _ready() -> void:
	# The jet normally shares its stream and flake materials with Sustained.
	# Isolate those two before Grasp's _ready equips either wrist.
	var stream: MeshInstance3D = flame.jet.get_node("Stream")
	stream.material_override = stream.material_override.duplicate()
	var flakes: QuadMesh = flame.jet.get_node("Embers").draw_pass_1.duplicate()
	flakes.material = flakes.material.duplicate()
	flame.jet.get_node("Embers").draw_pass_1 = flakes
	flame.jet.get_node("Contact/Spray").draw_pass_1 = flakes
	flame.get_node("Glow").add_to_group(&"choir_dynamic")
	flame.get_node("Impact").add_to_group(&"choir_dynamic")
	super._ready()
	spells.child_entered_tree.connect(_track_burst)
	spells.void_hit.connect(_on_grasp_hit)
	flame.scorched.connect(_on_flame_hit)

func _begin_tuning() -> void:
	# Before Catch, use a harmless rehearsal so no new victim can be found
	# while the owner is already moving the sliders.
	if not grasp.active or not grasp._caught or grasp._released or not (player._buttons & 1):
		super._begin_tuning()
		return
	# Leave the live wrist and its victim exactly where they are in the loop.
	player._keep_grasp_for_tuning()
	_resume_grasp = true
	previewing = true
	controls.set_preview(true)

func _input(event: InputEvent) -> void:
	# Only the original uninterrupted press can carry through the panel.
	# A later slider press on that same button must never rearm the spell.
	if _resume_grasp and event.is_action(&"cast_witchfire" if left_grasp else &"cast_void"):
		_resume_grasp = false
	super._input(event)

func _preview(on: bool) -> void:
	if not on:
		if not panel and _resume_grasp and grasp.active:
			previewing = false
		_resume_grasp = false
	super._preview(on)
	if panel:
		_set_cast_input(false)

func _sync() -> void:
	super._sync()
	# The panel owns mouse events even before Preview and after Stop.
	_set_cast_input(not panel)

func _equip(left: bool) -> void:
	if previewing and not grasp.rehearsing:
		_preview(false)
	super._equip(left)
	trial.left.ink.set_shader_parameter(&"tint", _flame_tint)
	trial.right.ink.set_shader_parameter(&"tint", _grasp_tint)
	_color_grasp(left_magic if left else right_magic)
	_color_jet(right_magic if left else left_magic)
	var fist := "RMB" if left else "LMB"
	var fire := "LMB" if left else "RMB"
	hud.get_node("Play/Hints/Controls").text = "WASD Move   ·   F Mouse look   ·   Hold %s to lift, release to crush   ·   %s Witchfire   ·   X Swap" % [fist, fire]
	trial.casts._show_hint("Hold %s to lift    ·    Release to crush" % fist)

func _color_grasp(palette: Palette) -> void:
	player._sorcery.light_color = palette.light
	grasp.veil.get_node("Glow").light_color = palette.light
	# Upper and Lower use one scene-local material, also driven by Veil.
	var cords: ShaderMaterial = grasp.veil.get_node("Lower").material_override
	palette.paint(cords)
	cords.set_shader_parameter(&"glint", palette.cord_glint)
	palette.paint(grasp.veil.get_node("Knot").material_override, &"primary", &"secondary")

func _color_jet(palette: Palette) -> void:
	player._flame.light_color = palette.light
	flame.get_node("Glow").light_color = palette.light
	flame.get_node("Impact").light_color = palette.light
	var stream: ShaderMaterial = flame.jet.get_node("Stream").material_override
	palette.paint(stream)
	stream.set_shader_parameter(&"glint", palette.jet_glint)
	palette.paint(flame.jet.get_node("Embers").draw_pass_1.material, &"primary", &"secondary")
	palette.paint(flame.jet.get_node("Contact/Bloom").material_override, &"primary", &"secondary")

# take_hit spawns the burst synchronously, then the killing spell reports
# its hit. A jet can kill the current captive before the fist closes.
func _track_burst(effect: Node) -> void:
	if effect is Burst:
		_new_burst = effect

func _on_grasp_hit(victim: Node) -> void:
	_color_burst(victim, left_magic if left_grasp else right_magic)

func _on_flame_hit(victim: Node, _at: Vector3) -> void:
	_color_burst(victim, right_magic if left_grasp else left_magic)

func _color_burst(victim: Node, palette: Palette) -> void:
	if victim.hp <= 0 and is_instance_valid(_new_burst):
		_new_burst.set_magic(palette)
		_new_burst = null
