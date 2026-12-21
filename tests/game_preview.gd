extends SceneTree
## Capture the two real Sprite2D transforms, including artwork offsets, for
## an independent comparison against the Atelier's Canvas2D playback.
const PAINT := preload("res://game/characters/witch/atelier/paint/SCN_Witch_Paint.tscn")
const SAMPLES := "res://proof/hand_axes/game-preview.json"
const OUTPUT := "res://proof/hand_axes/game-wrists.json"

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_check.call_deferred()

func _check() -> void:
	var paint := PAINT.instantiate()
	root.add_child(paint)
	paint.set_anchors_preset(Control.PRESET_TOP_LEFT)
	paint.size = Vector2(1920, 1080)
	paint.set_hand_framing(49.0, -1.0, 68.0)
	var samples = JSON.parse_string(FileAccess.get_file_as_string(SAMPLES))
	if not samples is Array or samples.size() != 22:
		push_error("Run tools/hand_axes/game_preview.gd first")
		quit(1)
		return
	var output := {}
	for clip: Dictionary in samples:
		var rows := []
		for frame: Dictionary in clip.frames:
			var matrices := []
			for hand: Dictionary in frame.hands:
				paint.show_hand(hand, clip.id == "charge")
				var sprite: Sprite2D = paint.get_node("Left" if hand.side == "left" else "Right")
				var m := sprite.transform.translated_local(sprite.offset)
				matrices.append([m.x.x, m.x.y, m.y.x, m.y.y, m.origin.x, m.origin.y])
			rows.append(matrices)
		output[clip.id] = rows
	var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
	if not file or not file.store_string(JSON.stringify(output)):
		push_error("Cannot save gameplay transforms")
		quit(1)
		return
	file.close()
	# Substitute only the in-memory layer settings, leaving the atlas untouched.
	var cuff = paint.get_node("Left/Wardrobe")
	var fits: Dictionary = cuff.FITS.data
	var original := fits.duplicate()
	fits["corrections"] = {"rest-left": {"cuffLayers": {"ragged": 1}}}
	fits["modelCuffLayers"] = {"ragged": -1}
	fits.erase("modelCuffPairs")
	var ok := _check_layers(paint, fits)
	for key in ["corrections", "modelCuffLayers", "modelCuffPairs"]:
		if original.has(key):
			fits[key] = original[key]
		else:
			fits.erase(key)
	paint.queue_free()
	await process_frame
	if not ok:
		quit(1)
		return
	print("Paired game transforms, robe layers and cuff combinations verified.")
	quit(0)

func _check_layers(paint: Node, fits: Dictionary) -> bool:
	for side in ["right", "left"]:
		var cuff = paint.get_node(side.capitalize() + "/Wardrobe")
		cuff.dress("rest", side, "ragged", {"cuff": fits.catalog.cuffs[0].id})
		if cuff._layers.size() != 2 or cuff._cloth_index != int(side == "right"):
			push_error("Unexpected sleeve order on " + side)
			return false
	fits.modelCuffLayers = {"vest119": -1}
	fits["modelCuffPairs"] = {"vest119@dragons": 1, "vest119@manacle": -1, "ragged@dragons": -1}
	fits.corrections = {
		"rest-left": {"cuffPairs": {"vest119@dragons": -1}},
		"rest-right": {"cuffLayers": {"vest119": 1}, "cuffPairs": {"ragged@dragons": 1}},
		"channel-left": {"cuffPairs": {"ragged@manacle": -1}}
	}
	# Each row gives the expected cuff order for the left and right wrists.
	for row in [
		["rest", "vest119", "dragons", -1, 1],
		["channel", "vest119", "dragons", 1, 1],
		["rest", "vest119", "manacle", -1, -1],
		["rest", "vest119", "cuff", -1, 1],
		["rest", "ragged", "dragons", -1, 1],
		["channel", "ragged", "manacle", -1, 1],
		["rest", "vespers", "dragons", 1, 1],
	]:
		for i in 2:
			var side: String = ["left", "right"][i]
			var cuff = paint.get_node(side.capitalize() + "/Wardrobe")
			cuff.dress(row[0], side, row[1], {"cuff": row[2]})
			if cuff._layers.size() != 2 or cuff._cloth_index != int(row[3 + i] == -1):
				push_error("Unexpected %s %s on %s@%s" % [row[0], side, row[1], row[2]])
				return false
			cuff.dress(row[0], side, row[1], {})
			if cuff._layers.size() != 1 or cuff._cloth_index != 0:
				push_error("Unequipped cuff left a layer on " + side)
				return false
	return true
