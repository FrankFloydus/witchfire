extends SceneTree
# At 60 fps this uses real flight, geometry, impact orientation and display.
# Native sheet rows are Witchfire, Void, combined and enemy. Columns advance
# from the first flash to the dissipating cloud. Surface rows are wall, floor
# and corner. Left pair native, right pair Retro. Rime repeats the three
# surfaces for each wrist and compares the opening burst to the falling ice.

const KINDS := [&"witchfire", &"void", &"combined", &"enemy"]
const RIME := [&"rime_left", &"rime_right"]
const Shard := preload("res://game/abilities/shared/frozen/ice_shard.gd")
const TILE := Vector2i(362, 298)
const TIMES := [2, 6, 12, 19]
const EYE := Vector3(.92, 1.55, .63)
const TARGETS := [Vector3(-2., 1.33, -1.19), Vector3(.1, 0., -2.35), Vector3(-2., .105, -1.19)]
var game
var failures := 0
var rendered := false
var images: Image
var surfaces: Image
var ice: Image
var previous_brush := Vector2.ZERO

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func validate_assets() -> void:
	for name in [&"surge", &"splinters"]:
		var sheet := Image.new()
		var path := "res://game/abilities/shared/textures/TEX_Spell_Surge.png" if name == &"surge" else "res://game/abilities/shared/textures/TEX_Spell_Splinters.png"
		check(sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK, "Reading " + path)
		var rows := 3 if name == &"surge" else 2
		check(sheet.get_width() * rows == 4 * sheet.get_height(), "%s atlas layout" % name)
		check(sheet.detect_alpha() == Image.ALPHA_BLEND, "%s coverage" % name)
	for kind in KINDS:
		var profiles: Array = game.get_node("Stage/Spells").spells
		var matches := profiles.filter(func(p): return p and p.id == kind)
		check(matches.size() == 1, "%s unique profile in Play" % kind)
		if matches.size() != 1:
			continue
		var spec = matches[0]
		var bolt = spec.projectile.instantiate()
		var first = spec.impact.instantiate()
		var second = spec.impact.instantiate()
		var draw = first.get_node("Bloom").material_override
		var stain = first.get_node("Afterfire").material_override
		var sparks = first.get_node("Sparks")
		var orb = bolt.get_node("Plasma").draw_pass_1.material
		check(draw != second.get_node("Bloom").material_override, "%s independent plume" % kind)
		check(stain != second.get_node("Afterfire").material_override, "%s independent surface" % kind)
		for material in [draw, stain, sparks.draw_pass_1.material]:
			check(material.get_shader_parameter("primary") == orb.get_shader_parameter("cold"), "%s primary" % kind)
			check(material.get_shader_parameter("secondary") == orb.get_shader_parameter("hot"), "%s secondary" % kind)
		check(sparks.one_shot and sparks.lifetime < spec.impact_duration, "%s particles" % kind)
		var impact = first.get_node("AnimationPlayer").get_animation("impact")
		check(impact.length < spec.impact_duration, "%s cleanup" % kind)
		var track: int = impact.find_track(NodePath("Bloom:material_override:shader_parameter/cell"), Animation.TYPE_VALUE)
		check(track >= 0 and impact.track_get_key_count(track) == 12, "%s flipbook" % kind)
		first.free()
		second.free()
		bolt.free()

func frames(count: int) -> void:
	for i in count:
		await process_frame

func _keep_playing() -> void:
	# This guarded test has no menus. Window focus can change during a
	# minimized GPU run and would otherwise stop all later flights.
	if paused:
		paused = false

func grab(table: Image, col: int, row: int) -> void:
	await RenderingServer.frame_post_draw
	var view := root.get_texture().get_image()
	view.convert(Image.FORMAT_RGBA8)
	var at := (view.get_size() - TILE) / 2
	table.blit_rect(view,Rect2i(at,TILE),Vector2i(col,row)*TILE)

func check_apex(bolt: Node3D, dir: Vector3) -> void:
	# Check the actual tip through growth and roll on each tick, not only
	# the trajectory of the invisible projectile root.
	var lance: Node3D = bolt.get_node("Lance")
	var blade: MeshInstance3D = lance.get_node("Ice")
	var vertices: PackedVector3Array = blade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var apex := vertices[0]
	for vertex in vertices:
		if vertex.y > apex.y:
			apex = vertex
	check(apex.is_equal_approx(Vector3(0., .81, 0.)), "Rime tip off center")
	check(lance.global_basis.y.normalized().dot(dir) > .99999, "Rime lance off axis")
	check(blade.global_basis.y.normalized().dot(dir) > .99999, "Rime blade off axis")
	check(blade.to_global(apex).distance_to(bolt.global_position) < .00001, "Rime tip missed collision point")

func shoot(kind: StringName, face: int, retro: bool) -> void:
	var eye: Camera3D = game.player.eye
	var rime := kind in RIME
	var accent := Shard.VIOLET if kind == &"rime_right" else Shard.MINT
	if game.display.retro != retro:
		game.request(&"retro")
	eye.global_position = EYE
	eye.look_at(TARGETS[face])
	await frames(3)
	var dir := EYE.direction_to(TARGETS[face])
	var previous := EYE + dir * .63
	if rime:
		# Launch off the eye ray, as in Play. Alignment must follow the
		# actual travel vector from each wrist to the common aim point.
		previous += eye.global_basis.x * (.23 if kind == &"rime_right" else -.23) - eye.global_basis.y * .1
	game.spells.cast(kind, previous, dir, 1., EYE)
	var hit: Node3D
	var launched := false
	for i in 72:
		await process_frame
		for child in game.spells.get_children():
			if rime and child.has_node("Lance"):
				var path := previous.direction_to(child.global_position)
				check_apex(child, path)
				launched = true
				previous = child.global_position
				check(-child.global_basis.z.dot(path) > .999, "Rime lance orientation")
				check(child.get_node("Wake").material_override.get_shader_parameter("vein") == accent, "Rime wake tint")
				check(child.get_node("Flakes").draw_pass_1.material.get_shader_parameter("primary") == accent, "Rime trail tint")
			if child.has_node("Bloom"):
				hit = child
				break
		if hit:
			break
	check(hit != null, "Missing %s impact on surface %d" % [kind, face])
	if not hit:
		return
	if rime:
		check(launched, "Missing Rime lance")
		check(hit.get_node("Shatter").autoplay and hit.get_node("Shatter").stream != null, "Rime contact cue")
		if not rendered:
			hit.get_node("Shatter").stop()
		for material in [hit.get_node("Bloom").material_override, hit.get_node("Afterfire").material_override,
				hit.get_node("Sparks").draw_pass_1.material, hit.get_node("Spray").draw_pass_1.material]:
			check(material.get_shader_parameter("primary") == accent, "Rime contact tint")
			check(material.get_shader_parameter("secondary") == Shard.FROST, "Rime contact frost")
	var plane = hit.get_node("Bloom").material_override.get_shader_parameter("rim_plane")
	var brush: Vector2 = hit.get_node("Bloom").material_override.get_shader_parameter("brush")
	check(brush != previous_brush, "Repeated stamp")
	previous_brush = brush
	check(brush == hit.get_node("Afterfire").material_override.get_shader_parameter("brush"), "Matching surface brush")
	print("Impact ", kind, " face ", face, " at ", hit.global_position, " direction ", hit.global_basis.z, " edge ", plane)
	check(hit.global_basis.z.dot(Vector3.UP if face == 1 else Vector3.RIGHT) > .84, "Impact axis")
	if face == 2:
		check(plane is Vector4 and plane.y > .84, "Secondary floor contact")
		check(plane == hit.get_node("Afterfire").material_override.get_shader_parameter("rim_plane"), "Second plane sent to afterfire")
	var hot_spray := false
	for age in 21:
		if age < 4 and hit.get_node("Spray").emitting:
			hot_spray = true
		if rendered and age in TIMES:
			var col := TIMES.find(age)
			if rime and age in [6, 19]:
				await grab(ice, (0 if age == 6 else 1) + (2 if retro else 0), RIME.find(kind)*3+face)
			if not rime and not retro and face == 0:
				await grab(images,col,KINDS.find(kind))
			if kind == &"combined" and col in [0,2]:
				if not retro and face == 0:
					surfaces.blit_rect(images, Rect2i(Vector2i(col,2)*TILE,TILE), Vector2i(col/2,0)*TILE)
				else:
					await grab(surfaces,col/2+(2 if retro else 0),face)
		await process_frame
	if rendered:
		check(hot_spray, "Missing hot fragments")
	if rime:
		var batch: MultiMesh = hit.get_node("Shards").multimesh
		check(batch.visible_instance_count >= 10, "Missing Rime shards")
		check(batch.mesh.surface_get_material(0).get_shader_parameter("vein") == accent, "Rime shard tint")
		var spread := 0.
		for fragment in hit._fragments:
			spread = maxf(spread, fragment.position.length())
			check(hit.to_global(fragment.position).y >= -.01, "Rime shard crossed floor")
		check(spread > .5, "Shards stayed at contact")
		await frames(40)
		check(is_instance_valid(hit) and not hit.get_node("Shards").visible, "Shards melt before scene expiry")
		await frames(12)
	else:
		await frames(24)
	check(not is_instance_valid(hit), "Impact expired")

func run() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		push_error("Pass -- --test-no-mouse-capture")
		quit(1)
		return
	rendered = DisplayServer.get_name() != "headless"
	physics_frame.connect(_keep_playing)
	game = load("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	validate_assets()
	root.add_child(game)
	current_scene = game
	if not game.atelier.enabled:
		push_error("Play failed to initialize. Cannot verify impacts.")
		quit(1)
		return
	if not rendered:
		# The dummy mixer cannot drain consecutive WAV playbacks between frames.
		game.spells.struck.disconnect(game.get_node("Stage/Witch/Audio/Hit").play)
	await frames(12)
	game.player.set_process(false)
	game.player.set_physics_process(false)
	if game.display.low:
		game.request(&"textures")
	if game.display.nearest:
		game.request(&"nearest")
	if rendered:
		images = Image.create(TILE.x*4,TILE.y*4,false,Image.FORMAT_RGBA8)
		surfaces = Image.create(TILE.x*4,TILE.y*3,false,Image.FORMAT_RGBA8)
		ice = Image.create(TILE.x*4,TILE.y*6,false,Image.FORMAT_RGBA8)
	for kind in KINDS:
		await shoot(kind,0,false)
	for face in 3:
		if face > 0:
			await shoot(&"combined",face,false)
		await shoot(&"combined",face,true)
	for kind in RIME:
		for retro in [false, true]:
			for face in 3:
				await shoot(kind,face,retro)
	if rendered:
		check(images.save_png("res://proof/impacts.png") == OK,"Saving impact timeline")
		check(surfaces.save_png("res://proof/impacts-surfaces.png") == OK,"Saving surface proof")
		check(ice.save_png("res://proof/rime-impacts.png") == OK,"Saving Rime surface proof")
	game.get_node("Stage/Witch/Audio/Drone").stop()
	game.get_node("Stage/Witch/Audio/Hit").stop()
	game.queue_free()
	await frames(14)
	print("Impact checks complete. Errors ",failures)
	quit(failures)
