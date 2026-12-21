extends SceneTree
## Sample the playable Atelier at 60 Hz. The browser applies the player's
## shared hand settings to these unprojected 1280 × 720 wrist matrices.
const Motion := preload("res://game/characters/witch/atelier/wrist_motion.gd")
const OUT := "res://proof/hand_axes/game-preview.json"
const SIDES := ["left", "right"]
const FPS := 60.0
const EPS := 0.0000001

var _seen := {}
var _marker := ""
var _count := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var clips := []
	for source: Dictionary in Motion.LIBRARY.data:
		if source.id not in ["idle-left", "idle-right"]:
			var sample := _sample(source)
			if sample.is_empty():
				push_error("Cannot preview " + source.id)
				quit(1)
				return
			clips.append(sample)
	if clips.size() != 22 or _seen.size() != 30:
		push_error("Unexpected preview coverage: %d clips, %d drawings" % [clips.size(), _seen.size()])
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	if not file or not file.store_string(JSON.stringify(clips, "", false) + "\n"):
		push_error("Could not write " + OUT)
		quit(1)
		return
	file.close()
	print("Game preview. %d clips, %d paired samples, %d drawings." % [clips.size(), _count, _seen.size()])
	quit(0)

func _marked(_side: String, _kind: String, marker: String) -> void:
	_marker = marker # Paired sustained emits the same event on both wrists.

func _hand(hand: Dictionary) -> Dictionary:
	_seen[hand.pose + "-" + hand.side] = true
	var matrix := []
	for i in 6:
		matrix.append(snappedf(hand.matrix[i], 0.000001 if i < 4 else 0.0001))
	var bones := {}
	for joint in hand.bones:
		bones[joint] = snappedf(hand.bones[joint], 0.000001)
	return {"pose": hand.pose, "side": hand.side, "matrix": matrix, "bones": bones,
		"stance": snappedf(hand.get("stance", 1.0), 0.000001)}

func _times(clip: Motion.Clip, speed: float) -> Array[float]:
	var times: Array[float] = []
	for i in ceili(clip.duration / speed * FPS - EPS):
		times.append(i / FPS)
	# If no tick lands on a painting, subdivide that tick only. In Quick Cast
	# the final Rest lasts 7 ms, shorter than a single physics frame.
	for i in range(1, clip.frames.size()):
		var frame: Dictionary = clip.frames[i]
		var end: float = clip.frames[i + 1].time if i + 1 < clip.frames.size() else clip.duration
		if ceilf(frame.time / speed * FPS - EPS) / FPS < end / speed - EPS:
			continue
		for j in frame.hands.size():
			if frame.hands[j].pose != clip.frames[i - 1].hands[j].pose:
				times.append(frame.time / speed)
				break
	times.sort()
	times.append(clip.duration / speed)
	return times

# Play exposes only a shortlist. Resolve the other studies by their stable IDs.
func _study(kind: String) -> Resource:
	const FOLDER := "res://data/abilities"
	for file in DirAccess.get_files_at(FOLDER):
		if file.begins_with("AB_") and file.ends_with(".tres"):
			var ability := load(FOLDER.path_join(file))
			if ability and ability.id == kind:
				return ability
	return null

func _sample(source: Dictionary) -> Dictionary:
	var playback := Motion.new()
	playback.marked.connect(_marked)
	var clip := playback._clips[source.id]
	var kind: String = source.id.get_slice("-", 0)
	var passive := kind in ["idle", "walk", "run", "jump"]
	var sides: Array = SIDES if source.id == "sustained-both" else [source.side]
	var release_at := INF
	var speed := 1.0
	_marker = ""
	if not passive:
		# A gesture study can outlive its entry in Play's equipment menu.
		if not playback.catalog.get_spell(kind):
			var study := _study(kind)
			if not study:
				return {}
			playback.catalog.entries[kind] = study
		for side in sides:
			playback.press(side, kind)
			var take := playback.current(side)
			if not take:
				return {}
			speed = take.definition.gesture.speed
			if sides.size() == 1:
				clip = take.clip
			if take.definition.rules.loops():
				# Keep both streams held until the longer wrist finishes a cycle.
				release_at = maxf(0.0 if release_at == INF else release_at, take.loop_end / speed)
			else:
				playback.release(side)
	var times := _times(clip, speed)
	var frames := []
	var previous := 0.0
	var key := 0
	for i in times.size() - 1:
		var t := times[i]
		if t + EPS >= release_at:
			playback.advance(release_at - previous)
			for side in sides:
				playback.release(side)
			previous = release_at
			release_at = INF
		if passive:
			# These exported durations span one full stride or the complete
			# takeoff, flight and landing at the Witch's movement defaults.
			playback.locomotion("" if kind == "idle" else kind, t / clip.duration)
			while key < clip.frames.size() and clip.times[key] <= t + EPS:
				if clip.frames[key].marker:
					_marker = clip.frames[key].marker
				key += 1
		playback.advance(t - previous)
		previous = t
		var hands := [_hand(playback.sample("left")), _hand(playback.sample("right"))]
		var start := roundi(t * 1000000.0)
		var finish := roundi(times[i + 1] * 1000000.0)
		frames.append({"time": start / 1000000.0, "duration": (finish - start) / 1000000.0,
			"marker": _marker, "hands": hands})
		_marker = ""
	_count += frames.size()
	return {"id": source.id, "side": source.side, "title": source.title, "frames": frames}
