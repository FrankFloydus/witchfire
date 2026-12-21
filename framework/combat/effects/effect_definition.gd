@tool
@abstract
class_name EffectDefinition
extends Resource
## Shared authoring data. Only resolved values can be adjusted during play.
const Snapshot := preload("res://framework/combat/effects/resolved_effect.gd")

@abstract func problem() -> String

## Unique within a single on-hit list. Validate before requesting this key.
@abstract func key() -> StringName

@abstract func resolve() -> Snapshot
