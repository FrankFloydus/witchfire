extends SceneTree

var failures := 0
var turns: Array[Vector2] = []
var error := 0.0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func record_spin(x: float, y: float) -> void:
	turns.append(Vector2(x,y))

# Feed only this viewport. No system cursor moves or mouse capture.
func check_input(probe, side: float) -> void:
	turns.clear()
	var start := Vector2(63,40)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(14,-8)
	drag.position = start + drag.relative
	root.push_input(drag,true)
	check(turns.is_empty(),"Hover changed the fit")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = start
	click.pressed = true
	root.push_input(click,true)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	click.pressed = false
	click.position = drag.position
	root.push_input(click,true)
	drag.button_mask = 0
	root.push_input(drag,true)
	check(turns.size()==1,"Expected one turn per drag, got "+str(turns))
	if turns.size()==1:
		check(turns[0].is_equal_approx(Vector2(side*14,8)*probe.degrees_per_pixel),"Incorrect turn sign")

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	var probe = load("res://lab/ring/bench/proxy.tscn").instantiate()
	root.add_child(probe)
	probe.rotated.connect(record_spin)
	var domani := load("res://lab/ring/domani.tres")
	var vesper := load("res://lab/ring/vesper.tres")
	var plain := load("res://lab/ring/band.tres")
	await process_frame
	var lens: Camera3D = probe.lens
	check(lens.projection == Camera3D.PROJECTION_ORTHOGONAL,"Camera must stay orthographic")
	check(probe.get_node("Studio").world_3d != root.world_3d,"Preview shares world lighting")
	for dimensions in [Vector2(352,155),Vector2(214,314)]:
		probe.size = dimensions
		await process_frame
		var zero := lens.unproject_position(Vector3.ZERO)
		var unit := lens.unproject_position(Vector3.RIGHT).distance_to(zero)
		check(absf(lens.unproject_position(Vector3.UP).distance_to(zero)-unit)<0.001,"Distorted pixels")
		check(absf(unit-minf(dimensions.x,dimensions.y)/probe.field_height)<0.01,"Unexpected field of view")
		for mirror in [false,true]:
			var side := -1. if mirror else 1.
			var slots := load("res://lab/ring/slots/"+("right" if mirror else "left")+".tres")
			for fit in [slots.middle_fit,slots.index_fit,slots.thumb_fit]:
				for i in 4:
					probe.update_fit(fit,i,mirror,vesper)
					var axis: Transform2D = fit.frame(i)
					var wrap: Vector3 = fit.wrap(i)
					var expected: Vector2 = (fit.seat(i)-axis.origin)/wrap.x * Vector2(side,1.)
					var projected := (lens.unproject_position(probe.seat.global_position)-zero)/unit
					error = maxf(error,projected.distance_to(expected))
					var basis: Basis = probe.seat.global_basis
					check(absf(basis.determinant()-1.)<0.0001,"Invalid mount")
					check(absf(basis.z.z-cos(deg_to_rad(wrap.y))*cos(deg_to_rad(wrap.z))) < 0.0001,"Foreshortening changed")
					var art: ShaderMaterial = probe.seat.get_node("Motif").material_override
					check(art.get_shader_parameter("ink")==vesper.face and art.get_shader_parameter("sign_x")==side, "Art mirror")
					check(art.get_shader_parameter("span").is_equal_approx(vesper.head_size / 18.5),"Ink aspect")
			check_input(probe,side)
	check(error<0.0001,"Mismatch against fit.seat")
	var sample := domani.fit.duplicate() as Resource
	sample.rest_wrap = Vector3(18.5,120,-91)
	probe.update_fit(sample,0,true,domani)
	check(absf(probe.mount.rotation_degrees.y + 89.)<0.01,"Roll clamp")
	check(absf(probe.bone.basis.y.z-sin(deg_to_rad(80.0)))<0.001,"Tilt clamp")
	probe.update_fit(sample,1,false,plain)
	check(probe.shank.visible and not probe.mount.visible,"Empty face")
	probe.update_fit(sample,2,true,null)
	check(not probe.shank.visible and not probe.mount.visible,"Empty slot")
	print("Ring proxy checks. 48 projections, max error ",error,", failures ",failures)
	probe.queue_free()
	await process_frame
	quit(1 if failures else 0)
