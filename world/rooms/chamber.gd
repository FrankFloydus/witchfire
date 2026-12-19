extends Node3D
## Grid measured from the centre tile to the last tile, excluding the wall.
@export_range(1, 4) var half_width := 1
@export_range(1, 4) var half_depth := 1

## Each of the four sealed entrances is part of the authored room.
## The layout only removes seals where a corridor meets the room.
func open_passage(side: int) -> void:
	var cap := get_node_or_null(["NorthSeal", "EastSeal", "SouthSeal", "WestSeal"][side])
	if cap:
		cap.free()
