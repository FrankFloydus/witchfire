extends "res://framework/delivery/projectiles/projectile_profile.gd"
## A travelling front. Damage and dimensions are authored independently from the hands.
@export_range(0.1, 10.0, .05) var half_width := 1.65
@export_range(0.1, 10.0, .05) var full_half_width := 3.25
@export_range(0.1, 4.0, .05) var half_height := .85

class Sweep:
	var touched := {}
	var sounded := false
	var eye: Vector3
	var power: float
	var extent: float
	var height: float
	var reach: float
	var travelled := 0.
	var query := PhysicsShapeQueryParameters3D.new()

	func _init(spell: Resource, origin: Vector3, charge: float) -> void:
		eye = origin
		power = clampf(charge, 0., 1.)
		extent = lerpf(spell.half_width, spell.full_half_width, power)
		height = spell.half_height
		reach = spell.reach
		query.collision_mask = 2
		query.shape = BoxShape3D.new()

	func contacts(space: PhysicsDirectSpaceState3D, art: Node3D, end: Vector3) -> Array:
		var start := art.global_position
		var distance := start.distance_to(end)
		travelled += distance
		var width := lerpf(.48, extent, smoothstep(0., 4., travelled))
		art.set_front(width, height, travelled, power, reach)
		query.shape.size = Vector3(2. * width, 2. * height, distance + .06)
		query.transform = Transform3D(art.global_basis, start.lerp(end, .5))
		var hits := []
		for shape in space.intersect_shape(query, 96):
			var body = shape.collider
			if touched.has(shape.collider_id) or not body.has_method("take_hit"):
				continue
			# Count the body once, even across several physics ticks or hit shapes.
			var chest: Node3D = body.get_node_or_null("Chest")
			var point: Vector3 = chest.global_position if chest else body.global_position + Vector3.UP
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, point, 1)).is_empty():
				continue
			touched[shape.collider_id] = true
			hits.append({"collider": body, "position": point, "normal": art.global_basis.z})
		return hits
