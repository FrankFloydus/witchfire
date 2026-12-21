extends Resource
const Definition := preload("res://framework/items/glove_definition.gd")
## Wardrobe and Y cycle order. H restores the first pair until one is selected.
@export var models: Array[Definition] = []
