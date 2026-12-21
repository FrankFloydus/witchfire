extends Resource
## A shared authored spell. Per-cast state belongs to Motion.Playback.
const Effect := preload("res://framework/combat/effects/effect_definition.gd")
const Rules := preload("res://framework/abilities/casting/cast_rules.gd")
const Gesture := preload("res://framework/abilities/gestures/gesture_definition.gd")
const Presentation := preload("res://framework/abilities/casting/cast_presentation.gd")
const Emission := preload("res://framework/abilities/casting/cast_emission.gd")
@export var id := ""
@export var title := ""
@export var hint := ""
@export var school: StringName
@export var tags := PackedStringArray()
@export var rules: Rules
@export var gesture: Gesture
@export var presentation: Presentation
@export var emissions: Array[Emission] = []
## Drag EFF_Damage.tres or EFF_ApplyFrozen.tres here. Empty means no gameplay effects on contact.
@export var on_hit: Array[Effect] = []

func effect_problem() -> String:
	var seen := {}
	for effect in on_hit:
		if not effect:
			return "missing contact effect"
		var issue := effect.problem()
		if issue:
			return issue
		var key := effect.key()
		if seen.has(key):
			return "duplicate contact effect " + String(key)
		seen[key] = true
	return ""
