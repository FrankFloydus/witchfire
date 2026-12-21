extends Node3D
## A fixed view of a staggered formation. Keep the same slots, lighting
## and camera for each comparison, with the controls to the left and below.
const WARDEN := preload("res://game/characters/enemies/warden/SCN_Warden.tscn")
const CANTOR := preload("res://game/characters/enemies/cantor/SCN_Cantor.tscn")
const DISTANCE := [1., .64, 1.48]

var actors: Array = []

func _ready() -> void:
	# The Witch provides Eye and lantern inputs to the shared light field.
	$Witch/Foreground.hide()
	$Witch.collision_layer = 0
	$Witch.collision_mask = 0

func arrange(count: int, mix: int, distance: int) -> void:
	clear_actors()
	if count <= 0:
		return
	var columns := mini(count, ceili(sqrt(count * 1.45)))
	var rows := ceili(float(count) / columns)
	for i in count:
		var row := floori(float(i) / columns)
		var width := mini(columns, count - row * columns)
		var x := (i % columns - .5 * (width - 1)) * 1.26
		if rows > 1:
			x += .29 if row % 2 else -.29
		var ranged := mix == 2 or (mix == 0 and i % 2 == 1)
		var actor := (CANTOR if ranged else WARDEN).instantiate() as Node3D
		actor.position = Vector3(x, 0., -1.32 * row)
		$Crowd.add_child(actor)
		actor.reset_physics_interpolation()
		actors.append(actor)
	_frame(columns, rows, distance)

func _frame(columns: int, rows: int, distance: int) -> void:
	var eye := $Witch/Head/Eye as Camera3D
	var depth := (rows - 1) * 1.32
	var reach: float = maxf(4.35, columns * 1.04) * DISTANCE[distance]
	var height := minf(6.8, 2.45 + .62 * rows)
	$Witch.position = Vector3(0., 0., reach)
	eye.position.y = height
	# Preserve the reference horizontal framing on narrower viewports.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	eye.fov = rad_to_deg(2. * atan(tan(deg_to_rad(28.)) * maxf(1., (16. / 9.) / aspect)))
	var top := atan2(height - 2.55, reach + depth)
	var bottom := atan2(height, reach)
	eye.rotation = Vector3(-.5 * (top + bottom) - .118, .23, 0.)
	$Witch.reset_physics_interpolation()

func clear_actors() -> void:
	for actor in actors:
		if is_instance_valid(actor) and not actor.is_queued_for_deletion():
			actor.queue_free()
	actors.clear()
