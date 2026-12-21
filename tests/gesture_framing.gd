extends SceneTree
## Compare the active wrists and rendered silhouette over one authored cycle.
## This records framing, not a hard cap on charge poses or the owner's tuning.
const Motion := preload("res://game/characters/witch/atelier/wrist_motion.gd")
const Paint := preload("res://game/characters/witch/atelier/paint/SCN_Witch_Paint.tscn")
const SIDES := ["left", "right"]
const HZ := 60.
var motion := Motion.new()
var paint := Paint.instantiate()
var view := SubViewport.new()
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		quit(3)
		return
	_run.call_deferred()

func _run() -> void:
	view.size = Vector2i(640, 360)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(paint)
	var framing: Dictionary = preload("res://data/tuning/TUN_Game.json").data.hands
	paint.set_hand_framing(framing.height, framing.angle, framing.spacing)
	paint.set_equipment("ragged", {}, {})
	await process_frame
	var lines := PackedStringArray(["clip,side,samples,mean_scale,peak_scale,mean_screen_pct,peak_screen_pct,mean_center_pct,peak_center_pct,mean_focus_pct,peak_focus_pct,reticle_frames"])
	for id in ["idle-both", "walk", "run", "jump"]:
		lines.append(await _measure(id, "both", motion._clips[id], false))
	for file in DirAccess.get_files_at("res://data/abilities"):
		if not file.ends_with(".tres"):
			continue
		var spell = load("res://data/abilities/" + file)
		for side in ["left", "right", "both"]:
			if not spell.rules.allows(side):
				continue
			var clip = motion._clip_for(side, spell)
			if not clip:
				push_error("Missing track " + file + " " + side)
				errors += 1
				continue
			lines.append(await _measure(spell.id, side, clip, side == "both"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://proof"))
	var out := FileAccess.open("res://proof/gesture-framing.csv", FileAccess.WRITE)
	out.store_string("\n".join(lines) + "\n")
	out.close()
	print("\n".join(lines))
	view.queue_free()
	await process_frame
	quit(1 if errors else 0)

func _measure(id: String, side: String, clip, centered: bool) -> String:
	var samples := ceili(clip.duration * HZ)
	var total := Vector4.ZERO
	var peak := Vector4.ZERO
	var blocked := 0
	# A scale maximum can fall between rendered samples. The length of a
	# linearly interpolated basis cannot exceed both of its endpoints.
	for key in clip.frames:
		var sum := 0.
		for hand in key.hands:
			sum += Vector2(hand.matrix[0], hand.matrix[1]).length()
		peak.x = maxf(peak.x, sum / key.hands.size())
	for tick in samples:
		var t: float = tick * clip.duration / samples
		var scale_sum := 0.
		for wrist in SIDES:
			var active: bool = side == "both" or side == wrist
			var hand: Dictionary = clip.hand(wrist, t) if active else motion._clips["idle-both"].hand(wrist, t)
			paint.show_hand(hand, centered)
			if active:
				scale_sum += Vector2(hand.matrix[0], hand.matrix[1]).length()
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		if frame.get_pixel(320, 180).a > .5:
			blocked += 1
		frame.resize(160, 90, Image.INTERPOLATE_NEAREST)
		var covered := 0
		var center := 0
		var focus := 0
		for y in 90:
			for x in 160:
				if frame.get_pixel(x, y).a > .5:
					covered += 1
					if x >= 56 and x < 104 and y >= 30 and y < 60:
						center += 1
						if x >= 72 and x < 88 and y >= 40 and y < 50:
							focus += 1
		var values := Vector4(scale_sum / (2 if side == "both" else 1), covered / 144., center / 14.4, focus / 1.6)
		total += values
		peak = peak.max(values)
	var mean := total / samples
	if mean.y <= 0. or mean.y >= 99.:
		push_error("Unusable silhouette " + id)
		errors += 1
	if id in ["alt_cast", "double_crush", "stretch"] and blocked > 0:
		push_error("Trial obscures the reticle with current framing " + id)
		errors += 1
	return "%s,%s,%d,%.3f,%.3f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d" % [
		id, side, samples, mean.x, peak.x, mean.y, peak.y, mean.z, peak.z, mean.w, peak.w, blocked]
