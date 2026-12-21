extends SceneTree
## Exercise the same Witch, in-game shortcuts, spell markers and pause paths as F5.
var game
var hero
var trial
var shots := []
var errors := 0
var capture := false
const OUT := "res://proof/hand_axes/game/"
const FITS := preload("res://game/characters/witch/atelier/paint/BAKE_Wardrobe.json")

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(3)
		return
	capture = DisplayServer.get_name() != "headless"
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _key(code: Key, down := true, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.shift_pressed = shift
	event.pressed = down
	root.push_input(event)

func _mouse(button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_visible_rect().size * .5
	event.button_index = button
	event.pressed = down
	root.push_input(event)

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")

func _shot(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(OUT + label + ".png") == OK, label)

func _paired_shots(label: String, retro_label := "") -> void:
	if not capture:
		return
	var saved: bool = game.display.retro
	for retro in [true, false]:
		game.display.retro = retro
		game.display.post.set_shader_parameter("retro", retro)
		await _shot((retro_label if retro_label else label) if retro else label + "-native")
	game.display.retro = saved
	game.display.post.set_shader_parameter("retro", saved)

func _robe_proof() -> void:
	if not capture or not "--robe-proof" in OS.get_cmdline_user_args():
		return
	var saved: bool = game.display.retro
	var worn: String = trial.robe
	var legends: Array = FITS.data.catalog.robes.filter(func(item): return item.rarity == "legendary")
	_check(legends.size() == 30, "Legendary wardrobe")
	_key(KEY_G)
	for retro in [true, false]:
		game.display.retro = retro
		game.display.post.set_shader_parameter("retro", retro)
		var sheet: Image
		for i in legends.size():
			_wear_robe(legends[i].id)
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var size := Vector2i(frame.get_width() / 4, frame.get_height() * 2 / 5)
			if not sheet:
				sheet = Image.create_empty(size.x * 5, size.y * ceili(legends.size() / 5.0), false, frame.get_format())
			sheet.blit_rect(frame, Rect2i(0, frame.get_height()-size.y, size.x, size.y), Vector2i(i % 5, i / 5) * size)
		var label := "legendary-game-" + ("retro" if retro else "native")
		_check(sheet.save_png(OUT + label + ".png") == OK, label)
	_wear_robe(worn)
	_key(KEY_G)
	game.display.retro = saved
	game.display.post.set_shader_parameter("retro", saved)

func _pair(left: String, right: String) -> void:
	trial.equip("left", trial.KINDS.find(left))
	trial.equip("right", trial.KINDS.find(right))

func _wear_robe(id: String) -> void:
	for item in trial._robes:
		if item.id == id:
			trial.picker.chosen.emit(-1, item)
			_check(trial.robe == id, "Cannot wear " + id)
			return
	_check(false, "Unreachable robe " + id)

func _wear_piece(slot: int, id: String) -> void:
	var side: String = trial.HANDS[slot / 4]
	var piece: String = trial.SLOTS[slot % 4]
	var styles: Array = FITS.data.catalog.cuffs if piece == "cuff" else FITS.data.catalog.rings
	for i in styles.size() + 1:
		if trial.jewelry(side)[piece] == id:
			return
		_key(KEY_1 + slot, true, true)
	_check(false, "Unreachable style " + id)

func _atlas(textures: Array[Texture2D]) -> void:
	var seen := {}
	var rects: Array = FITS.data.cloth.values()
	_check(FITS.data.relics.size() == 93, "Missing legendary tracks")
	for track: Dictionary in FITS.data.relics.values() + FITS.data.get("rolledRelics", {}).values():
		if track.has("flask"):
			rects.append(track.flask)
		for mode in ["motion", "glow"]:
			_check(track[mode].size() == 24 and track.period > 0, "Invalid legendary samples")
			rects.append_array(track[mode])
	var animations := {"vigil": "vest119", "ossuary": "ossuary"}
	for key: String in animations:
		if not FITS.data.has(key):
			continue
		var animation: Dictionary = FITS.data[key]
		_check(animation.fps == 24 and not animation.tracks.is_empty(), "Invalid timing for " + key)
		if key == "ossuary":
			_check(animation.rightOffset == 173 and animation.tracks.size() == 6, "Invalid Ossuary tracks")
		for frame in animation.frames:
			_check(frame.size() == 5, "Missing atlas page for " + key)
			rects.append(frame)
		for track in animation.tracks:
			_check(not track.is_empty(), "Empty track in " + key)
			for index in track:
				if index < 0 or index >= animation.frames.size() or int(index) != index:
					_check(false, "Missing frame in " + key)
					return
		for pose in FITS.data.poses.values():
			if pose.sleeves.has(animations[key]):
				_check(pose.get(key, []).size() == animation.tracks.size(), "Missing placement for " + key)
				for placement in pose.get(key, []):
					_check(placement.size() == 6, "Invalid transform for " + key)
	for pose in FITS.data.poses.values():
		for layer in pose.layers.values():
			rects.append(layer.rect)
	for rect in rects:
		var page := int(rect[4]) if rect.size() == 5 else 0
		if page < 0 or page >= textures.size() or not textures[page]:
			_check(false, "Missing atlas page %d" % page)
			return
		seen[page] = true
		var bounds := Rect2(Vector2.ZERO, textures[page].get_size())
		var tile := Rect2(rect[0], rect[1], rect[2], rect[3])
		if not tile.has_area() or not bounds.encloses(tile):
			_check(false, "Tile outside page %d at %s" % [page, tile])
			return
	_check(seen.size() == textures.size(), "Unused atlas page")
	print("Hand atlas. %d pages, %d regions" % [seen.size(), rects.size()])

func _wardrobe() -> void:
	var left = trial.paint.get_node("Left/Wardrobe")
	var right = trial.paint.get_node("Right/Wardrobe")
	_check(trial.robe == "ragged" and left.visible and right.visible, "Start with Ragged Violet")
	_check(left._layers.size() == 1 and right._layers.size() == 1, "Start without jewelry")
	_check(left.material != right.material, "Shared wrist lighting")
	_check(left.pages == right.pages, "Duplicated atlas")
	_atlas(left.pages.textures)
	_key(KEY_G)
	var all_gems := {"index":"domani","middle":"domani","thumb":"domani","cuff":"cuff"}
	for slot in 8:
		_wear_piece(slot, "cuff" if slot % 4 == 3 else "domani")
	for side in trial.HANDS:
		_check(trial.jewelry(side) == all_gems, "Three settings and a cuff on " + side)
	_check(trial.robe == "ragged" and left._layers.size() == 5 and right._layers.size() == 5, "Violet sleeves")
	await _paired_shots("geared")
	_wear_robe("vespers")
	_key(KEY_1)
	_key(KEY_8)
	_wear_piece(5, "vesper")
	_check(trial.robe == "vespers" and left._layers.size() == 4 and right._layers.size() == 4, "Crimson sleeves")
	_check(trial.jewelry("right").middle == "vesper" and trial.jewelry("left").middle == "domani", "Separate styles")
	await _shot("crimson")
	_key(KEY_G)
	_check(left._layers.size() == 1 and right._layers.size() == 1, "Toggling jewelry hid robe")
	_key(KEY_G)
	_check(trial.jewelry("left").index == "" and trial.jewelry("right").cuff == "", "Lost custom slots")
	_key(KEY_1)
	_key(KEY_8)
	_wear_piece(5, "band")
	_check(trial.jewelry("right").middle == "band", "Band")
	_wear_piece(5, "domani")
	_wear_robe("none")
	_check(trial.robe == "none" and right._layers.size() == 4, "Cuffs without cloth")
	_wear_robe("ragged")

func _label(button: Button, item: Dictionary) -> void:
	_check(item.name in button.text and item.name in button.tooltip_text, "Missing title for " + item.id)
	_check(String(item.rarity).capitalize() in button.tooltip_text, "Missing rarity for " + item.id)
	if item.has("level"):
		_check("Level %d" % item.level in button.tooltip_text, "Missing level for " + item.id)
	var font := button.get_theme_font("font")
	var width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	_check(width <= button.size.x - button.get_theme_stylebox("normal").get_minimum_size().x, "Clipped " + item.name)

func _catalog() -> void:
	var catalog: Dictionary = FITS.data.catalog
	if catalog.rings.front().has("level"):
		for family: String in ["rings", "cuffs", "robes"]:
			var variants: Array = catalog[family].filter(func(item): return item.rarity == "legendary")
			var bases: Array = catalog[family].filter(func(item): return item.rarity == "base")
			var expected := {"rings":40, "cuffs":25, "robes":30}
			_check(variants.size() == expected[family] and bases.size() == (124 if family == "robes" else 40), "Missing " + family)
	var wardrobe: Node = trial.picker.wardrobe
	for slot in 8:
		var side: String = trial.HANDS[slot / 4]
		var piece: String = trial.SLOTS[slot % 4]
		var row: Node = wardrobe.get_node("Hands/%s/%s" % [side.capitalize(), piece.capitalize()])
		var button: Button = row.get_node("Style")
		var options: Array = catalog.cuffs if piece == "cuff" else catalog.rings
		_wear_piece(slot, options.front().id)
		for i in options.size():
			_check(trial.jewelry(side)[piece] == options[i].id, "Skipped %s on %s %s" % [options[i].id, side, piece])
			_label(button, options[i])
			_key(KEY_1 + slot, true, true)
		_check(trial.jewelry(side)[piece] == options[0].id, "Style wrap")
		row.get_node("Toggle").pressed.emit()
		_check(trial.jewelry(side)[piece] == "", "Cannot remove " + piece)
		var id := "dragons" if piece == "cuff" else "beholder"
		button.pressed.emit()
		_pick(id)
		_check(trial.jewelry(side)[piece] == id, "Cannot pick " + id)
		_wear_piece(slot, "cuff" if piece == "cuff" else "domani")
	for robe in catalog.robes:
		_wear_robe(robe.id)
		_label(wardrobe.get_node("Robe"), robe)
		for side in ["Left", "Right"]:
			_check(trial.paint.get_node(side + "/Wardrobe")._layers.size() == 5, "Missing sleeve on " + side)
	_key(KEY_L, true, true)
	_check(trial.robe == "none", "Missing bare robe option")
	wardrobe.get_node("Robe").pressed.emit()
	_check(trial.picker.catalog.visible, "Cannot browse robes")
	_key(KEY_ESCAPE)
	_check(paused and trial.selecting and not trial.picker.catalog.visible, "Esc left spellbook")
	wardrobe.get_node("Robe").pressed.emit()
	_pick("orrery")
	_check(trial.robe == "orrery", "Legendary robe selection")
	wardrobe.get_node("Robe").pressed.emit()
	trial.picker.catalog.get_node("Header/Remove").pressed.emit()
	_check(trial.robe == "none", "Direct robe removal")

func _pick(id: String) -> void:
	var picker = trial.picker
	for tab in picker.tabs.get_children():
		if tab.disabled:
			continue
		tab.pressed.emit()
		var option: Button = picker.items.get_node_or_null(id)
		if option:
			option.pressed.emit()
			_check(not picker.catalog.visible and paused, "Selection did not return to wardrobe")
			return
	_check(false, "Catalog missing " + id)

func _legendary() -> void:
	_wear_robe("orrery")
	_key(KEY_G)
	for slot in [0, 3, 5, 7]:
		_wear_piece(slot, "dragons" if slot % 4 == 3 else "beholder")
	for side in trial.HANDS:
		var pieces: Dictionary = trial.jewelry(side)
		_check(pieces.cuff == "dragons" and "beholder" in pieces.values(), "Missing legendary pieces on " + side)
		_check(trial.paint.get_node(side.capitalize() + "/Wardrobe")._layers.size() == 5, "Missing Ward layers on " + side)

func _relic_preview() -> void:
	var left = trial.paint.get_node("Left/Wardrobe")
	var right = trial.paint.get_node("Right/Wardrobe")
	var saved: String = trial.robe
	var outfit: Dictionary = trial.jewelry("left")
	_wear_robe("vest136")
	for i in 4:
		_key(KEY_J)
		for wrist in [left, right]:
			if i == 0:
				_check(wrist._moving.is_empty(), "Original contains effects")
				continue
			_check(wrist._moving.size() >= 2, "No sleeve or jewelry motion")
			if wrist._moving.is_empty():
				continue
			var motion: Dictionary = wrist._moving.front()
			var frame: int = motion.cel
			paused = true
			for j in 3:
				await process_frame
			_check(motion.cel == frame, "Legendary ran while paused")
			paused = false
			for j in 12:
				await process_frame
			_check(motion.cel != frame, "Frozen legendary")
			_check(motion.frames == FITS.data.relics.vest136["motion" if i == 1 else "glow"], "Unexpected effect mode")
		await _shot("relic-" + ["original", "motion", "glow", "default"][i])
	_check(left.preview_mode == "" and right.preview_mode == "", "Mode did not reset")
	_check(trial.jewelry("left") == outfit, "Effects changed gear")
	_wear_robe(saved)

func _vigil() -> void:
	if not FITS.data.has("vigil"):
		return # Older single-image sleeves remain usable until the next bake.
	var proof := capture and "--robe-proof" in OS.get_cmdline_user_args()
	var saved: String = trial.robe
	var left = trial.paint.get_node("Left/Wardrobe")
	var right = trial.paint.get_node("Right/Wardrobe")
	_wear_robe("vest119")
	for wrist in [left, right]:
		_check(wrist._layers.size() == 5, "Eyes changed the Ward layer count")
		_check(wrist._placements.size() == FITS.data.vigil.tracks.size(), "Unfitted Vigil sleeve")
		if wrist._frames.is_empty():
			_check(false, "Vigil has no eyes")
			_wear_robe(saved)
			return
	_key(KEY_G)
	var initial := [left._frames[0], right._frames[0]]
	var start: int = left._tick
	_check(start > 0 and right._tick == start + 137, "Eye clocks reset on dressing")
	paused = true
	for i in 6:
		await process_frame
	if proof:
		await _paired_shots("vigil-start", "vigil-start-retro")
	_check(left._tick == start and right._tick == start + 137, "Eye clocks ran while paused")
	paused = false
	var moved := false
	# The first eye sits at the head of the coil, in view on both Ward sleeves.
	var duration: float = FITS.data.vigil.tracks[0].size() / FITS.data.vigil.fps
	for i in ceili(60.0 * duration) + 4:
		await process_frame
		moved = left._frames[0] != initial[0] and right._frames[0] != initial[1]
		if moved and left._tick >= start + 8:
			break
	_check(moved and right._tick == left._tick + 137, "Frozen or unsynchronized Vigil eyes")
	if proof:
		paused = true
		await _paired_shots("vigil-motion", "vigil-motion-retro")
		paused = false
	var tick: int = left._tick
	var current := [left._frames.duplicate(), right._frames.duplicate()]
	_wear_robe(saved)
	_check(left._placements.is_empty() and right._placements.is_empty(), "Eyes leaked onto another robe")
	_wear_robe("vest119")
	_check(left._tick == tick and right._tick == tick + 137, "Eye phase lost on re-equipping")
	_check(left._frames == current[0] and right._frames == current[1], "Different eye drawings after re-equipping")
	_wear_robe(saved)
	_key(KEY_G)
	_check(left._layers.size() == 5 and right._layers.size() == 5, "Jewelry not restored after Vigil")

func _ossuary_sample(wrist: Node, offset: int) -> void:
	var tracks: Array = FITS.data.ossuary.tracks
	var length := 0
	for track in tracks:
		length = maxi(length, track.size())
	var pose: Transform2D = wrist.get_parent().transform
	var moved := false
	for tick in length + 1:
		var before: PackedInt32Array = wrist._frames.duplicate()
		var changed: bool = wrist._sample_overlay((tick + 0.5) / 24.0)
		_check(changed == (before != wrist._frames), "Ossuary redraw mismatch")
		moved = moved or changed
		for i in tracks.size():
			if wrist._frames[i] != tracks[i][(tick + offset) % tracks[i].size()]:
				_check(false, "Ossuary frame mismatch on track %d" % i)
				return
	_check(moved and wrist.get_parent().transform == pose, "Frozen Ossuary or displaced hand")
	# Use the same bright left sleeve in both captures, independent of GPU speed.
	wrist._sample_overlay(1.0)
	_check(wrist._tick == 24 + offset and not wrist._sample_overlay(1.0), "Unstable Ossuary sample")
	wrist.queue_redraw()

func _ossuary() -> void:
	if not FITS.data.has("ossuary"):
		return # Static sleeve on legacy atlases.
	var saved: String = trial.robe
	var left = trial.paint.get_node("Left/Wardrobe")
	var right = trial.paint.get_node("Right/Wardrobe")
	# Exercise both cuff orders on the same pair of Ward sleeves.
	var fits: Dictionary = FITS.data
	var original: Dictionary = fits.corrections
	fits.corrections = {
		"ward_seal-left": {"cuffPairs": {"ossuary@dragons": -1}},
		"ward_seal-right": {"cuffPairs": {"ossuary@dragons": 1}}
	}
	_wear_robe("ossuary")
	fits.corrections = original
	_check(left._cloth_index == 1 and right._cloth_index == 0, "Ossuary cuff order")
	for wrist in [left, right]:
		_check(wrist._layers.size() == 5, "Ossuary changed the Ward layer count")
		_check(wrist._placements.size() == 6 and wrist._frames.size() == 6, "Unfitted Ossuary sleeve")
	var start: int = left._tick
	_check(start > 0 and right._tick == start + 173, "Ossuary clock reset on dressing")
	_key(KEY_G)
	paused = true
	for i in 6:
		await process_frame
	_check(left._tick == start and right._tick == start + 173, "Ossuary ran while paused")
	_ossuary_sample(left, 0)
	_ossuary_sample(right, 173)
	if capture and "--robe-proof" in OS.get_cmdline_user_args():
		await _paired_shots("ossuary", "ossuary-retro")
	paused = false
	await _ticks(8)
	_check(left._tick > start and right._tick == left._tick + 173, "Ossuary did not resume")
	var tick: int = left._tick
	var current := [left._frames.duplicate(), right._frames.duplicate()]
	_wear_robe("vest119")
	_check(left._tick == tick and right._tick == tick + 137, "Vigil inherited the Ossuary phase")
	_wear_robe("ossuary")
	_check(left._frames == current[0] and right._frames == current[1], "Ossuary phase lost on re-equipping")
	_wear_robe(saved)
	_check(left._placements.is_empty() and right._placements.is_empty(), "Ossuary leaked onto another robe")
	_key(KEY_G)
	_check(left._layers.size() == 5 and right._layers.size() == 5, "Jewelry not restored after Ossuary")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	hero = game.player
	trial = game.atelier
	hero.awakened.disconnect(game._start)
	hero.launch.connect(func(kind, _origin, _aim, power): shots.append([kind, power]))
	await _ticks(12)
	_check(trial.enabled and hero.gestures == trial and not hero.hands.visible, "Atelier disabled")
	_check(trial.left_spell == "cast" and trial.right_spell == "cast", "Default Quick Cast pair")
	_mouse(MOUSE_BUTTON_LEFT, true)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	_key(KEY_C)
	await _ticks(3)
	_check(not hero.awake and not trial.playback.active("both") and not trial.playback.held("right") and not trial.playback.held("left"), "Free cursor started combat")
	_mouse(MOUSE_BUTTON_LEFT, false)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_key(KEY_C, false)
	await _shot("arrival")
	_pair("ward","snap")
	await _wardrobe()
	_key(KEY_TAB)
	_check(paused and trial.selecting, "Spellbook did not open")
	await process_frame
	await _shot("spells")
	_catalog()
	trial.picker.get_node("Shade/Wardrobe/Body/Robe").pressed.emit()
	await _shot("robe-levels")
	_pick("vespers")
	_check(paused and trial.robe == "vespers", "Robe while paused")
	_wear_robe("ragged")
	_key(KEY_Q)
	_key(KEY_E)
	_key(KEY_X)
	_check(paused and trial.left_spell == "ward" and trial.right_spell == "sustained", "Paused spell shortcuts")
	var buttons: Node = trial.picker.get_node("Shade/Panel/Body/Hands")
	buttons.get_node("Left/Snap").pressed.emit()
	buttons.get_node("Right/Ward").pressed.emit()
	_check(trial.left_spell == "snap" and trial.right_spell == "ward", "Selector")
	_key(KEY_TAB)
	_key(KEY_X)
	_check(not paused and trial.left_spell == "ward" and trial.right_spell == "snap", "Swap")
	hero.trigger(2, true)
	hero.trigger(1, true)
	await _ticks(23)
	_check(trial.focus.left.guarding and shots.size() == 1 and shots[0][0] == &"void", "Ward and Snap")
	hero.take_hit(5, Vector3.ZERO)
	_check(hero.hp == hero.max_hp, "Ward did not protect")
	await _shot("ward-snap")
	_check(trial.paint.get_node("Left/Wardrobe").visible, "Missing gear on Ward")
	hero.trigger(1, false)
	await _ticks(80)
	_check(trial.focus.left.guarding and shots.size() == 1, "One-shot repeated or guard expired")
	hero.trigger(2, false)
	await _ticks(12)
	_check(not trial.focus.left.guarding, "Guard stuck")
	await _shot("return")
	await _ticks(21)
	hero.take_hit(1, Vector3.ZERO)
	_check(hero.hp == hero.max_hp - 1, "Still invulnerable")
	_pair("invocation", "single")
	hero.trigger(2, true)
	hero.trigger(1, true)
	await _ticks(51)
	_check(shots.size() == 2 and shots.back()[0] == &"witchfire", "Invocation marker")
	await _shot("invoke-charge")
	_key(KEY_Q)
	_check(trial.playback.held("right") and trial.playback.power("right") > .75, "Lost charge when changing opposite spell")
	await _ticks(15)
	hero.trigger(1, false)
	hero.trigger(2, false)
	await _ticks(30)
	_check(shots.size() == 3 and shots.back()[0] == &"void" and shots.back()[1] > .99, "Single did not release")
	_pair("sustained","sustained")
	hero.trigger(1, true)
	hero.trigger(2, true)
	await _ticks(33)
	_check(trial.focus.left.jet.visible and trial.focus.right.jet.visible, "Dual sustained")
	await _shot("beams")
	_key(KEY_Q)
	_check(not trial.focus.left.jet.visible and trial.focus.right.emitting, "Q cancelled opposite beam")
	hero.trigger(2, false)
	await _ticks(15)
	_check(not trial.focus.left.jet.visible and trial.focus.right.jet.visible, "Independent beam release")
	game.request(&"settings")
	_check(paused and not trial.focus.right.jet.visible, "Settings did not cancel")
	game.request(&"settings")
	var combo := InputEventKey.new()
	combo.keycode = KEY_C
	combo.pressed = true
	trial.shortcut(combo)
	await _ticks(68)
	await _shot("combined")
	_check(trial.jewelry("left").middle == "domani" and trial.jewelry("right").index == "domani", "Changed slot during combined")
	_key(KEY_G)
	_wear_robe("none")
	combo.pressed = false
	trial.shortcut(combo)
	await _ticks(24)
	_check(shots.size() == 4 and shots.back()[0] == &"combined", "Combined release")
	_pair("cast","cast")
	hero.trigger(1,true)
	hero.trigger(2,true)
	await _ticks(8)
	hero.trigger(2,false)
	hero.trigger(1,false)
	await _ticks(22)
	_check(shots.size() == 6 and shots[4][0] == &"void" and shots[5][0] == &"witchfire", "Dual Quick Cast")
	_pair("ward", "ward")
	hero.trigger(1, true)
	hero.trigger(2, true)
	await _ticks(41)
	await _paired_shots("ward", "ward-retro")
	_legendary()
	await _paired_shots("orrery", "orrery-retro")
	await _relic_preview()
	await _robe_proof()
	await _vigil()
	await _ossuary()
	_check(trial.focus.left.guarding and trial.focus.right.guarding, "Changing gear broke Ward")
	_key(KEY_B)
	_check(trial.enabled and hero.gestures == trial and not hero.hands.visible, "Legacy switch returned")
	_key(KEY_TAB)
	await _shot("wardrobe")
	trial.picker.wardrobe.get_node("Robe").pressed.emit()
	await _shot("robe-legendaries")
	_key(KEY_TAB)
	_key(KEY_G)
	_wear_robe("none")
	_pair("undertow","grasp")
	var victim = game.dungeon.get_node_or_null("Entrance/Warden")
	if is_instance_valid(victim):
		var aim: Vector3 = victim.get_node("Chest").global_position - hero.eye.global_position
		hero._turn(Vector2(hero.rotation.y - atan2(-aim.x, -aim.z), hero._pitch - atan2(aim.y, Vector2(aim.x, aim.z).length())))
		await _ticks(4)
		hero.trigger(2, true)
		await _ticks(41)
		_check(trial.focus.left.captive.target == victim, "Missed Undertow target")
		await _paired_shots("lift")
		_key(KEY_TAB)
		_check(paused and not trial.focus.left.captive.target and victim.is_physics_processing(), "Captive stuck in menu")
		_key(KEY_ESCAPE)
		_key(KEY_X)
		hero.trigger(1, true)
		await _ticks(41)
		_check(trial.focus.right.captive.target == victim, "Missed right Undertow target")
		await _paired_shots("lift-right")
		_key(KEY_X)
		hero.trigger(2,true)
		await _ticks(38)
		hero.trigger(2,false)
		await _ticks(11)
		await _shot("lift-crush")
		await _ticks(3)
		_check(not is_instance_valid(victim) or victim.hp == 0, "Undertow crush")
	else:
		_check(false,"Missing grip target")
	game.queue_free()
	await process_frame
	game = preload("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	game.get_node("Stage/Atelier").spell_library = preload("res://tests/full_casts.tres")
	root.add_child(game)
	current_scene = game
	await _ticks(2)
	_check(game.atelier.enabled and game.atelier.left_spell == "cast" and game.atelier.right_spell == "cast", "New run defaults")
	_key(KEY_Q)
	_key(KEY_E)
	_check(game.atelier.left_spell == "single" and game.atelier.right_spell == "single", "Q and E shortcuts")
	hero = game.player
	trial = game.atelier
	hero.awakened.disconnect(game._start)
	victim = game.dungeon.get_node("Entrance/Warden")
	victim.hp = 60
	var direction: Vector3 = victim.get_node("Chest").global_position - hero.eye.global_position
	hero._turn(Vector2(hero.rotation.y - atan2(-direction.x, -direction.z), hero._pitch - atan2(direction.y, Vector2(direction.x, direction.z).length())))
	await _ticks(4)
	_pair("grasp", "grasp")
	game.controls._toggle_overlay(true)
	hero.trigger(1, true)
	hero.trigger(2, true)
	await _ticks(22)
	_check(trial.focus.right.captive.target == victim and not trial.focus.left.captive.target, "One owner per target")
	hero.trigger(1, false)
	hero.trigger(2, false)
	await _ticks(55)
	_check(victim.hp == 60 - trial.focus.right.captive.damage and victim.is_physics_processing(), "Grasp hit and release")
	var grip: Dictionary = game.telemetry.snapshot()
	_check(grip.right.damage == 60 - victim.hp and grip.left.hits == 0, "Grip attribution")
	_pair("cast", "ward")
	shots.clear()
	hero.launch.connect(func(kind, _origin, _aim, power): shots.append([kind, power]))
	hero.trigger(2, true)
	await _ticks(62)
	hero.trigger(2, false)
	_check(shots.size() >= 2 and shots[0][0] == &"witchfire", "Quick cast repeated fire")
	# Allow a pending release to finish before checking for further shots.
	await _ticks(26)
	var stopped_at := shots.size()
	await _ticks(26)
	_check(shots.size() == stopped_at, "Quick cast continued after release")
	game.queue_free()
	# The dummy mixer runs in real time even when physics uses a fixed frame rate.
	for i in 15:
		await process_frame
		OS.delay_msec(10)
	print("In-game Atelier. Errors ", errors)
	quit(1 if errors else 0)
