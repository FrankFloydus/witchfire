extends Resource
const Definition := preload("res://framework/abilities/casting/ability_definition.gd")
## Ordered as in Tab. Combined actions are omitted from single-wrist lists.
@export var spells: Array[Definition] = []
@export var starting_spell := "cast"
@export var combined := "charge"
@export var grip_preview := "undertow"
