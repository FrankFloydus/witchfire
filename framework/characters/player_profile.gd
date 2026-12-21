extends Resource

const MovementProfile := preload("res://framework/characters/movement_profile.gd")

@export_range(1, 100, 1, "or_greater") var max_hp := 100
@export var movement: MovementProfile = MovementProfile.new()
