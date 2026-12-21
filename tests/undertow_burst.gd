extends SceneTree
## At 60 fps, check the handoff from the first painted frame to the inherited
## particles. Two simultaneous kills have different drops and floor heights.

const BURST := preload("res://lab/fingers/undertow/burst/burst.tscn")
const VOLLEY := preload("res://lab/fingers/grasp/volley.gd")
const PAVING := preload("res://game/environments/catacombs/architecture/SCN_Architecture_Paving.tscn")
const SHARED := preload("res://game/characters/enemies/shared/death/MAT_Death_FragmentsProcess.tres")
var errors := 0

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		push_error("Pass -- --test-no-mouse-capture")
		quit(1)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func _first_frame(burst: Node3D, chest: Vector3) -> void:
	_check(burst.global_position.is_equal_approx(chest), "Shatter origin moved")
	for sprite: Sprite3D in [burst.get_node("Core/Mist"), burst.get_node("Core/Splatter"),
			burst.get_node("Core/Drops"), burst.get_node("Core/Scrap")]:
		_check(sprite.is_visible_in_tree() and sprite.modulate.a > 0.8, "Missing first-frame " + sprite.name)
		var sheet := Rect2(Vector2.ZERO, sprite.texture.get_size())
		_check(sprite.region_enabled and sheet.encloses(sprite.region_rect) and sprite.region_rect.has_area(), "Paint crop")
	_check(not burst.get_node("BloodPool").visible, "Pool appeared before ground query")

func _landed(burst: Node3D, floor_y: float) -> void:
	var remains: GPUParticles3D = burst.get_node("FlyingRemains")
	var process: ShaderMaterial = remains.process_material
	var pool: MeshInstance3D = burst.get_node("BloodPool")
	var drop: float = process.get_shader_parameter(&"floor_drop")
	_check(is_equal_approx(drop, burst.global_position.y - floor_y), "Incorrect fall distance")
	_check(pool.visible and is_equal_approx(pool.global_position.y, floor_y + 0.009), "Floating pool")
	_check(remains.draw_passes == 2 and remains.draw_pass_2.material.get_shader_parameter(&"layer") == 3,
			"Missing contact pass")
	_check(not burst.is_physics_processing(), "Floor query repeated")

func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var book := VOLLEY.new()
	book.shatter = BURST
	stage.add_child(book)
	for spot: Vector3 in [Vector3.ZERO, Vector3(7, 1.4, 0)]:
		var floor_tile := PAVING.instantiate() as Node3D
		floor_tile.position = spot
		stage.add_child(floor_tile)
	await physics_frame
	await physics_frame
	var first_chest := Vector3(0, 1.73, 0)
	var second_chest := Vector3(7, 2.53, 0)
	book.explode(first_chest)
	book.explode(second_chest)
	var first := book.get_child(0) as Node3D
	var second := book.get_child(1) as Node3D
	_first_frame(first, first_chest)
	_first_frame(second, second_chest)
	var one: ShaderMaterial = first.get_node("FlyingRemains").process_material
	var two: ShaderMaterial = second.get_node("FlyingRemains").process_material
	_check(one != two and one != SHARED and two != SHARED, "Shared gravity material")
	await process_frame
	await process_frame
	_landed(first, 0.0)
	_landed(second, 1.4)
	_check(is_equal_approx(SHARED.get_shader_parameter(&"floor_drop"), 1.0), "Base effect changed")
	_check(first.get_node("Core").scale.x > 1.0 and first.get_node("Core/Mist").modulate.a > 0.45,
			"No animated handoff")
	for i in 6:
		await process_frame
	_check(not first.get_node("Core").visible and first.get_node("AnimationPlayer").is_playing(),
			"Paint outlived its 90 ms window or inherited animation stopped")
	await create_timer(book.death_duration).timeout
	_check(not is_instance_valid(first) and not is_instance_valid(second), "Shatter did not expire")
	stage.queue_free()
	await process_frame
	print("Undertow burst complete. Errors ", errors)
	quit(1 if errors else 0)
