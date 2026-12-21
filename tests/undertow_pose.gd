extends "res://tests/grasp.gd"
## Scrub the actual two F6 previews. The event, the first fully closed
## painting and the start of the shatter must stay on the same tick.
const Palm := preload("res://lab/fingers/undertow/hand/tremor.gd")

# Test the actual opaque fabric against the bottom of the view in rig units.
# A gap at the left or right edge of a cell becomes a vertical cut in game.
# Use the same inner four-pixel gutter as the shader.
func _cloth_edges(cel: Sprite2D) -> PackedVector2Array:
	var image := cel.texture.get_image()
	var size := image.get_size() / Vector2i(cel.hframes, cel.vframes)
	var origin := cel.frame_coords * size
	var points := PackedVector2Array()
	for x in [4, size.x - 5]:
		for y in range(4, size.y - 4):
			if image.get_pixel(origin.x + x, origin.y + y).a > .5:
				points.append(Vector2(x,y))
				break
	# Both corners bound the whole lower edge, even if the sleeve flares.
	points.append(Vector2(4, size.y - 5))
	points.append(Vector2(size.x - 5, size.y - 5))
	return points

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	for left in [false, true]:
		var desk := "left_preview" if left else "preview"
		var wrist = load("res://lab/fingers/undertow/hand/%s.tscn" % desk).instantiate()
		root.add_child(wrist)
		var clip: Animation = wrist.player.get_animation(&"grasp/crush")
		var cel: Palm = wrist.get_node("Wrist/LeftCels" if left else "Wrist/Cels")
		var rest: Control = wrist.get_node("Wrist/Paint")
		wrist.player.start_clip(&"grasp/crush")
		wrist.player.pause()
		var start := clip.get_marker_time(&"Hold")
		var release := clip.get_marker_time(&"Release")
		var crush := clip.get_marker_time(&"Crush")
		var poses := {}
		var first_close := INF
		var margin := INF
		var phases := []
		for marker in [start,release]:
			wrist.player.seek(marker, true, true)
			phases.append(cel.global_transform)
			_check(cel.visible and cel.frame == 0 and not cel.material.get_shader_parameter(&"turning"), "Held loop must have an open palm")
		_check(phases[0].is_equal_approx(phases[1]), "Mismatched hold endpoints")
		for tick in range(ceili(clip.length * 1000.) + 1):
			var t := minf(clip.length, tick / 1000.)
			wrist.player.seek(t, true, true)
			cel._process(.001)
			_check(cel.visible != rest.visible, "Inconsistent layer visibility")
			if not cel.visible:
				continue
			var turn := cel.texture.resource_path.ends_with("/turn.png")
			_check(turn == cel.material.get_shader_parameter(&"turning"), "Wrong cel lighting")
			_check((cel.scale.x < 0.) == left, "Wrong handedness")
			var id := cel.texture.resource_path.get_file() + str(cel.frame)
			if not poses.has(id):
				poses[id] = _cloth_edges(cel)
			var to_rig: Transform2D = wrist.get_node("Wrist").transform * cel.transform
			for edge: Vector2 in poses[id]:
				margin = minf(margin, (to_rig * (edge + cel.offset)).y)
			if not turn and cel.frame == 3:
				first_close = minf(first_close, t)
				_check(cel.position.is_zero_approx() and is_zero_approx(cel.rotation), "Residual shake on fist")
			if t >= start and t < release:
				_check(cel.frame == 0 and not turn, "Movement left palm-up pose during hold")
				_check(is_equal_approx(cel.effort, 1.), "Grip lost tension during Hold")
		_check(margin >= 8., "Cropped sleeve enters the view, margin %s" % margin)
		_check(poses.size() == 7, "Missing a turnover or squeeze pose")
		_check(absf(first_close - crush) < .00101, "Closed fist must start at Crush")
		print(desk, " poses ", poses.size(), " first fist ", first_close, " marker ", crush, " sleeve margin ", margin)
		wrist.queue_free()
		await process_frame
	print("Undertow pose errors ", errors)
	quit(1 if errors else 0)
