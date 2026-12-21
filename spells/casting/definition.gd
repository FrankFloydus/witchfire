extends Resource
## A shared authored spell. Per-cast state belongs to Motion.Playback.
const Effect := preload("res://spells/combat/effect.gd")
const Rules := preload("res://spells/casting/cast_rules.gd")
const Gesture := preload("res://spells/casting/gesture.gd")
const Presentation := preload("res://spells/casting/presentation.gd")
const Emission := preload("res://spells/casting/emission.gd")
@export var id := ""
@export var title := ""
@export var hint := ""
@export var school: StringName
@export var tags := PackedStringArray()
@export var rules: Rules
@export var gesture: Gesture
@export var presentation: Presentation
@export var emissions: Array[Emission] = []
## Drag damage.tres or EFF_ApplyFrozen.tres here. Empty means no gameplay effects on contact.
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
