extends SceneTree
## Render the transparent Atelier probe with the production postprocess in Forward+.
const BASE := "res://proof/hand_axes/retro/"
const SIZE := Vector2i(1280, 720)
const BACKDROP := Color("292630")
const MATERIAL := preload("res://game/ui/display/MAT_Retro.tres")


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture") or DisplayServer.get_name() == "headless":
		push_error("Use Forward+ and -- --test-no-mouse-capture")
		quit(2)
		return
	root.unfocusable = true
	_render.call_deferred()


func _render() -> void:
	var frame := Image.load_from_file(ProjectSettings.globalize_path(BASE + "undertow-preview.png"))
	if not frame or frame.get_size() != SIZE or frame.detect_alpha() == Image.ALPHA_NONE:
		push_error("Expected a transparent 1280 × 720 Undertow probe")
		quit(1)
		return

	# Read the actual button bindings without running the settings UI.
	var settings := preload("res://game/ui/hud/UI_Settings.tscn").get_state()
	var presets := {"Native": [], "Defaults": [], "Game": [3.0, 14.0, 0.49]}
	for i in settings.get_connection_count():
		if settings.get_connection_method(i) == &"_preset":
			presets[str(settings.get_connection_source(i))] = settings.get_connection_binds(i)
	if not presets.has_all(["Fine", "Classic", "Coarse"]):
		push_error("Missing Retro presets in game/ui/hud/UI_Settings.tscn")
		quit(1)
		return

	var view := SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var backdrop := ColorRect.new()
	backdrop.size = SIZE
	backdrop.color = BACKDROP
	view.add_child(backdrop)
	var pose := TextureRect.new()
	pose.texture = ImageTexture.create_from_image(frame)
	view.add_child(pose)
	var post := ColorRect.new()
	post.size = SIZE
	view.add_child(post)

	for preset in presets:
		post.visible = preset != "Native"
		var shader: ShaderMaterial = MATERIAL.duplicate()
		shader.set_shader_parameter("retro", true)
		var values: Array = presets[preset]
		if not values.is_empty():
			shader.set_shader_parameter("pixels", values[0])
			shader.set_shader_parameter("levels", values[1])
			shader.set_shader_parameter("dither", values[2])
		post.material = shader
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var screen := view.get_texture().get_image()
		if not screen or screen.get_size() != SIZE or screen.get_pixel(360, 550).r < 0.3 or screen.get_pixel(936, 550).r < 0.3:
			push_error("Missing hand pixels in %s" % preset)
			quit(1)
			return
		if (screen.get_pixel(0, 0).to_rgba32() == BACKDROP.to_rgba32()) != (preset == "Native"):
			push_error("Unexpected background in %s" % preset)
			quit(1)
			return
		var path := BASE + "godot-%s.png" % preset
		if screen.save_png(path) != OK:
			push_error("Could not save " + path)
			quit(1)
			return
		print(path, " ", values)
	quit(0)
