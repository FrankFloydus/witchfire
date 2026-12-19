extends Resource
## Edit a .tres file to change an existing spell, including its world effects.
@export var id: StringName
@export var projectile: PackedScene
@export var impact: PackedScene
@export_range(0.5, 96.0, 0.1) var speed := 29.0
@export_range(1, 200) var damage := 1
@export_range(0.2, 60.0) var reach := 26.0
@export_range(0.0, 1.0, 0.01) var impact_offset := 0.027
@export_range(0.1, 10.0, 0.01) var impact_duration := 0.69
