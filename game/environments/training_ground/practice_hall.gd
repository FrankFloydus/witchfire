extends Node3D
## Read authored cell positions and lamp settings for the map and Ambience.
const STEP := 4
var layout_seed := 7649
var tiles := {}
var lamps := []
var exit_tile := Vector2i(1000, 1000)
var goal: Marker3D

func cell(point: Vector3) -> Vector2i:
	var p := to_local(point)
	return Vector2i(floori(p.x / STEP + 0.5), floori(p.z / STEP + 0.5))

func _ready() -> void:
	for slab: Node3D in $Floor.get_children():
		tiles[cell(slab.global_position)] = true
	for marker: Marker3D in $Lamps.get_children():
		var lamp: Dictionary = marker.get_meta(&"light").duplicate()
		var p := marker.global_position
		lamp.merge({x=p.x, y=p.y, z=p.z})
		lamps.append(lamp)
