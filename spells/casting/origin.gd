extends Resource
## Space is the painted wrist for a socket and the camera viewport for screen.
@export_enum("socket", "between", "screen") var space := "socket"
@export var socket := "Push"
@export var screen_uv := Vector2(.5, .67)
## Socket offsets use painting pixels and follow wrist rotation and mirroring.
## Screen and midpoint offsets use 1280x720 reference pixels.
@export var offset := Vector2.ZERO
@export var right_adjustment := Vector2.ZERO
@export_range(.01, 5., .01, "suffix:m") var depth := .78

func anchor(paint: Control, side: String) -> Marker2D:
	if not socket.is_valid_identifier():
		return null
	return paint.get_node_or_null(side.capitalize() + "/Anchors/" + socket) as Marker2D

func valid(paint: Control, side: String) -> bool:
	if not is_finite(depth) or depth <= 0. or not offset.is_finite() or not right_adjustment.is_finite():
		return false
	match space:
		"socket": return side != "both" and anchor(paint, side) != null
		"between": return anchor(paint, "left") != null and anchor(paint, "right") != null
		"screen": return screen_uv.is_finite()
	return false

func local_offset(side: String) -> Vector2:
	return offset + (right_adjustment if side == "right" else Vector2.ZERO)

func point(paint: Control, side: String) -> Vector2:
	var adjust := local_offset(side)
	if space == "socket":
		return anchor(paint, side).to_global(adjust)
	var center := paint.size * screen_uv
	if space == "between":
		center = anchor(paint, "left").global_position.lerp(anchor(paint, "right").global_position, .5)
	return center + adjust * minf(paint.size.x / 1280., paint.size.y / 720.)
