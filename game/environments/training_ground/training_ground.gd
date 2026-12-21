extends "res://game/environments/catacombs/play.gd"
## Practice uses Play's controls, gear, spellbook and hit accounting.
const Definition := preload("res://framework/abilities/casting/ability_definition.gd")
enum GestureMode { LIVE, HANDS, SLOW }
const MODES := ["Live", "Hands only", "Hands 40%"]
var gesture_mode := GestureMode.LIVE
var _automatic_meter := false

func _ready() -> void:
	super()
	spells.combat.preview_statuses = true
	$HUD/Play/Header/Map.hide()
	$HUD/Play/Header/New.hide()
	$PlaySights/Open.position.x = $HUD/Play/Header.position.x
	$HUD/Play/Hints/Goal/Verb.text = "Training"
	$HUD/Play/Hints/Goal/Gate.text = "Ground"
	$HUD/Play/Hints/Controls.text = "Z  Compare gestures    ·    C  Orb    ·    Tab  Spells & gear    ·    R  Tuning"
	$HUD/Play/CastControls/Casting/Overlay.tooltip_text = "Show damage and casting pace. Backspace resets the meter."

func _sync() -> void:
	super()
	$HUD/GestureTrial.visible = not get_tree().paused
	if gesture_mode != GestureMode.LIVE:
		cast_meter.hide()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_Z and event.pressed and not event.echo \
			and not event.get_modifiers_mask() and not get_tree().paused:
		if not _trial_running():
			_cycle_gestures()
		get_viewport().set_input_as_handled()
		return
	super(event)

func _trial_running() -> bool:
	if atelier.playback.active("both") or atelier.playback.held("both"):
		return true
	for side in atelier.HANDS:
		if atelier.wrist_trial and atelier.playback.active(side) == atelier.wrist_trial.id:
			return true
	return false

func _cycle_gestures() -> void:
	gesture_mode = (gesture_mode + 1) % MODES.size() as GestureMode
	$HUD/GestureTrial/Mode.text = MODES[gesture_mode]
	cast_meter.visible = telemetry.enabled and gesture_mode == GestureMode.LIVE
	# Only this room's catalog changes. Keep the authored slots as the Live originals.
	var entries: Dictionary = atelier.playback.catalog.entries
	var trials: Array = atelier.paired_slots.duplicate()
	trials.append(atelier.wrist_trial)
	for spell: Definition in trials:
		if not spell or not entries.has(spell.id) or spell.id == atelier.spell_library.combined:
			continue
		if gesture_mode == GestureMode.LIVE:
			entries[spell.id] = spell
			continue
		var trial := spell.duplicate() as Definition
		trial.gesture = spell.gesture.duplicate()
		if gesture_mode == GestureMode.SLOW:
			trial.gesture.speed *= 0.4
		trial.emissions = []
		trial.presentation = Definition.Presentation.new()
		trial.presentation.show_orb = false
		trial.presentation.kick = 0.
		trial.presentation.shock = 0.
		entries[spell.id] = trial

func request(action: StringName) -> void:
	if action not in [&"map", &"new", &"retry"]:
		super(action)

func _restore_tuning() -> void:
	super()
	_automatic_meter = not controls.casting.overlay
	$HUD/Play/CastControls/Casting/Overlay.button_pressed = true

func _casting_preferences() -> Dictionary:
	# Leave Play's saved choice intact until the player touches the switch.
	if not controls.casting.overlay:
		_automatic_meter = false
	if _automatic_meter:
		return controls.casting.merged({"overlay": false}, true)
	return controls.casting
