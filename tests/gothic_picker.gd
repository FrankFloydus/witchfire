extends SceneTree
## Exercise the same picker scene without starting the dungeon or taking input.
const PICKER := preload("res://game/characters/witch/atelier/SCN_Witch_Picker.tscn")
const FITS := preload("res://game/characters/witch/atelier/paint/BAKE_Wardrobe.json")
var picked := {}
var changes: Array[float] = []
var failures := 0

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _run() -> void:
	var picker = PICKER.instantiate()
	root.add_child(picker)
	paused = true
	picker.menu(true)
	picker.setup_gloves({"a": "Linen Wraps", "b": "Kidskin Gloves", "c": "Mourning Lace", "d": "Serpent Gloves", "e": "Chapel Gloves"})
	var empty := {"id": "none", "name": "None", "rarity": ""}
	var catalog: Dictionary = FITS.data.catalog
	var robes: Array = [empty] + catalog.robes
	picker.chosen.connect(func(slot: int, item: Dictionary):
		_check(slot == -1, "Wrong wardrobe slot")
		picked = item)
	picker.show_catalog(-1, "Robes", robes, empty)
	var gothic: Button = picker.tabs.get_child(picker.GOTHIC)
	var legends: Button = picker.tabs.get_child(picker.LEGENDARY)
	_check(gothic.visible and not gothic.disabled, "Gothic filter missing")
	gothic.pressed.emit()
	for i in 4:
		await process_frame
	_check(picker.items.get_child_count() == 10, "Gothic collection size")
	_check(gothic.get_global_rect().end.x <= picker.catalog.get_parent().get_global_rect().end.x, "Filter outside panel")
	_check(picker.catalog.get_parent().get_global_rect().end.x <= root.get_visible_rect().end.x, "Panel outside viewport")
	for i in range(136, 146):
		_check(picker.items.has_node("vest%d" % i), "Missing Gothic robe %d" % i)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := "res://proof/hand_axes/game/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
		root.get_texture().get_image().save_png(path + "gothic-%d.png" % root.size.x)
	legends.pressed.emit()
	_check(picker.items.get_child_count() == 30, "Legendary tab lost robes")
	for i in range(136, 146):
		_check(picker.items.has_node("vest%d" % i), "Missing Legendary robe %d" % i)
	gothic.pressed.emit()
	picker.items.get_node("vest138").pressed.emit()
	_check(picked.id == "vest138" and not picker.catalog.visible, "Selecting Vesper Bat")
	picker.robe_glow_changed.connect(changes.append)
	picker.wardrobe.get_node("Robe").text = "Robe   ·   Vesper Bat"
	picker.refresh_glow(0.45, false, false)
	_check(not picker.glow.is_visible_in_tree(), "Robe glow visible without a legendary")
	picker.refresh_glow(0.45, true, false)
	_check(picker.glow.is_visible_in_tree() and not picker.glow.editable, "Glow enabled in Original")
	picker.refresh_glow(0.45, true, true)
	_check(changes.is_empty() and picker.glow.editable, "Refresh changed saved glow")
	_check(picker.glow.get_node("Readout").text == "45%", "Wrong default glow readout")
	picker.glow.value = 0.0
	picker.glow.value = 1.0
	_check(changes == [0.0, 1.0] and picker.glow.get_node("Readout").text == "100%", "Glow limits")
	for i in 4:
		await process_frame
	_check(picker.wardrobe.get_global_rect().end.y <= picker.wardrobe.get_parent().get_global_rect().end.y, "Wardrobe overflow")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://proof/hand_axes/game/robe-glow-%d.png" % root.size.x)
	picker.show_catalog(-1, "Robes", robes, picked)
	_check(gothic.button_pressed and picker.items.get_node("vest138").button_pressed, "Current robe not highlighted")
	for family in [catalog.rings, catalog.cuffs]:
		picker.show_catalog(0, "Jewelry", family, family.front())
		_check(not gothic.visible and gothic.disabled, "Gothic filter leaked into jewelry")
		legends.pressed.emit()
		_check(picker.items.get_child_count() == family.filter(func(item): return item.rarity == "legendary").size(), "Jewelry legends missing")
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	print("Gothic robes picker errors: ", failures)
	quit(1 if failures else 0)
