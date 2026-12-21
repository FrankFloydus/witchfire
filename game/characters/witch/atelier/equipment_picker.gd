extends CanvasLayer
signal selected(side: String, index: int)
signal closed
signal browse(slot: int)
signal chosen(slot: int, item: Dictionary)
signal robe_glow_changed(amount: float)
signal jewelry_pressed
signal gloves_pressed
signal glove_chosen(id: String)
signal slot_pressed(slot: int, cycle: bool)

const BUTTON := preload("res://game/ui/hud/UI_Button.tscn")
const LEGENDARY_COLOR := Color("#ffc071")
const LEVELS := ["1–20", "21–40", "41–60", "61–80", "81–100"]
const LEGENDARY := len(LEVELS)
const GOTHIC := LEGENDARY + 1
# The same ten painted sleeves as the web Atelier's Gothic collection.
const GOTHIC_ROBES := [
	"vest136", "vest137", "vest138", "vest139", "vest140",
	"vest141", "vest142", "vest143", "vest144", "vest145",
]
@onready var wardrobe := $Shade/Wardrobe/Body
@onready var equipped_robe: Label = $EquippedRobe
@onready var glow := $Shade/Wardrobe/Body/Heading/RobeGlow/Slider
@onready var gloves := $Shade/Wardrobe/Body/Gloves
@onready var catalog := $Shade/Wardrobe/Catalog
@onready var tabs := $Shade/Wardrobe/Catalog/Tabs
@onready var items := $Shade/Wardrobe/Catalog/List/Items
@onready var _hands := $Shade/Panel/Body/Hands
var _spell_names := []
var _toggles: Array[Button] = []
var _designs: Array[Button] = []
var _slot := -1
var _groups: Array[Array] = []
var _current := {}
var _names := {}
var _empty := {}

func _ready() -> void:
	for column in [_hands.get_node("Left"), _hands.get_node("Right")]:
		var scroll: VScrollBar = _hands.get_node(String(column.name) + "Scroll")
		scroll.value_changed.connect(_show_rows.bind(column, scroll))
		column.gui_input.connect(_scroll_spells.bind(scroll))
		for button in column.get_children():
			if button is Button:
				if column.name == &"Left":
					_spell_names.append(button.text)
				button.pressed.connect(_pick_spell.bind(button))
	$Shade/Panel/Body/Resume.pressed.connect(closed.emit)
	wardrobe.get_node("Robe").pressed.connect(browse.emit.bind(-1))
	glow.value_changed.connect(robe_glow_changed.emit)
	wardrobe.get_node("Jewelry").pressed.connect(jewelry_pressed.emit)
	for hand in wardrobe.get_node("Hands").get_children():
		for row in hand.get_children():
			var slot := _toggles.size()
			var toggle: Button = row.get_node("Toggle")
			toggle.set(&"key_text", str(slot + 1))
			toggle.pressed.connect(slot_pressed.emit.bind(slot, false))
			_toggles.append(toggle)
			var design: Button = row.get_node("Style")
			design.pressed.connect(browse.emit.bind(slot))
			_designs.append(design)
	catalog.get_node("Header/Back").pressed.connect(close_catalog)
	catalog.get_node("Header/Remove").pressed.connect(func(): _choose(_empty))
	var labels := LEVELS + ["Legendary", "Gothic"]
	for i in labels.size():
		_groups.append([])
		var tab := _button(tabs, labels[i])
		tab.custom_minimum_size.x = 112 if i == LEGENDARY else (88 if i == GOTHIC else 64)
		tab.pressed.connect(_show_group.bind(i))

func _button(container: Container, title: String, preset := true) -> Button:
	var button := BUTTON.instantiate() as Button
	if preset:
		button.theme_type_variation = &"Preset"
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.toggle_mode = true
	button.text = title
	button.set(&"key_text", "")
	container.add_child(button)
	return button

func refresh_glow(amount: float, available: bool, enabled: bool) -> void:
	glow.get_parent().visible = available
	glow.editable = available and enabled
	glow.modulate.a = 1.0 if enabled else 0.55
	glow.tooltip_text = "Adjust this robe’s glow" if enabled else "Select Animated + Glow with J to adjust this robe"
	glow.set_value_no_signal(amount)
	glow._update_label()

func setup_gloves(models: Dictionary) -> void:
	gloves.get_node("Toggle").pressed.connect(gloves_pressed.emit)
	for id: String in models:
		var button := _button(gloves, models[id])
		button.name = id
		button.pressed.connect(glove_chosen.emit.bind(id))

func refresh_gloves(id: String) -> void:
	close_catalog()
	var toggle: Button = gloves.get_node("Toggle")
	toggle.text = "Gloves   ·   " + ("Off" if id.is_empty() else "On")
	toggle.set_pressed_no_signal(not id.is_empty())
	for button in gloves.get_children():
		if button != toggle:
			button.set_pressed_no_signal(button.name == id)

func _group(item: Dictionary) -> int:
	if item.rarity == "legendary":
		return LEGENDARY
	return clampi((int(item.get("level", 1)) - 1) / 20, 0, LEVELS.size() - 1)

func show_catalog(slot: int, title: String, options: Array, current: Dictionary) -> void:
	_slot = slot
	_current = current
	_empty = {}
	_names.clear()
	for group in _groups:
		group.clear()
	for item: Dictionary in options:
		if item.id == "none":
			_empty = item
			continue
		_names[item.id] = item.name
		_groups[_group(item)].append(item)
		if slot == -1 and item.id in GOTHIC_ROBES:
			_groups[GOTHIC].append(item)
	tabs.get_child(GOTHIC).visible = not _groups[GOTHIC].is_empty()
	for i in _groups.size():
		tabs.get_child(i).disabled = _groups[i].is_empty()
	catalog.get_node("Header/Title").text = title
	if slot == -1:
		wardrobe.get_node("Robe").set_pressed_no_signal(current.id != "none")
	wardrobe.hide()
	catalog.show()
	_show_group(GOTHIC if current in _groups[GOTHIC] else _group(current))

func robe_before(a: Dictionary, b: Dictionary) -> bool:
	if a.rarity != b.rarity:
		return a.rarity == "base"
	if a.level == b.level:
		return String(a.id).naturalnocasecmp_to(b.id) < 0
	return a.level < b.level

func _show_group(index: int) -> void:
	for tab in tabs.get_children():
		tab.set_pressed_no_signal(tab.get_index() == index)
	for child in items.get_children():
		items.remove_child(child)
		child.queue_free()
	items.get_parent().scroll_vertical = 0
	var group := _groups[index]
	if _slot == -1:
		group.sort_custom(robe_before)
	else:
		group.sort_custom(func(a, b): return a.get("level", 0) < b.get("level", 0))
	for item: Dictionary in group:
		var button := _button(items, item.name)
		button.name = item.id
		button.tooltip_text = _describe(item, "")
		if item.has("level"):
			button.set(&"key_text", "Lv %d" % item.level)
			button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if item.rarity == "legendary" and _names.has(item.get("baseId")):
			button.tooltip_text += "\nBased on " + _names[item.baseId]
		if item.id == _current.id:
			button.set_pressed_no_signal(true)
			_reveal.call_deferred(button)
		button.pressed.connect(_choose.bind(item))

func _reveal(button: Button) -> void:
	if is_instance_valid(button) and button.get_parent() == items:
		items.get_parent().ensure_control_visible(button)

func _choose(item: Dictionary) -> void:
	close_catalog()
	chosen.emit(_slot, item)

func close_catalog() -> void:
	catalog.hide()
	wardrobe.show()

func _describe(item: Dictionary, shortcut: String) -> String:
	var title: String = item.name
	if item.rarity:
		title += "   ·   " + String(item.rarity).capitalize()
	if item.has("level"):
		title += "   ·   Level %d" % item.level
	return title + ("\nNext style   ·   " + shortcut if shortcut else "")

func refresh_equipment(robe: Dictionary, worn: int, styles: Array[Dictionary]) -> void:
	close_catalog()
	equipped_robe.text = "" if robe.id == "none" else "%s   ·   Level %d" % [robe.name, robe.level]
	if robe.rarity == "legendary":
		equipped_robe.text += "   ·   LEGENDARY"
		equipped_robe.add_theme_color_override("font_color", LEGENDARY_COLOR)
	else:
		equipped_robe.remove_theme_color_override("font_color")
	var garment: Button = wardrobe.get_node("Robe")
	garment.text = "Robe   ·   " + robe.name
	garment.tooltip_text = _describe(robe, "") + "\nShift + wheel in play   ·   Up for next, down for previous\nL   ·   Next legendary\nShift + L   ·   Hide or restore robe"
	garment.set_pressed_no_signal(robe.id != "none")
	var count := 0
	for slot in _toggles.size():
		var active := (worn & (1 << slot)) != 0
		_toggles[slot].set_pressed_no_signal(active)
		if active:
			count += 1
		_designs[slot].text = styles[slot].name
		_designs[slot].tooltip_text = _describe(styles[slot], "Shift + " + str(slot + 1))
	var jewels: Button = wardrobe.get_node("Jewelry")
	jewels.text = "Jewelry   ·   " + ("%d / 8" % count if count else "Off")
	jewels.set_pressed_no_signal(count != 0)

func _pick_spell(button: Button) -> void:
	if not button.disabled:
		selected.emit(String(button.get_parent().name).to_lower(), button.get_index() - 1)

func _scroll_spells(event: InputEvent, scroll: VScrollBar) -> void:
	if scroll.visible and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll.value -= 1
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll.value += 1

# Keep buttons directly under their wrist so existing scene paths also work in long lists.
func _show_rows(first: float, column: VBoxContainer, scroll: VScrollBar) -> void:
	for index in _spell_names.size():
		column.get_child(index + 1).visible = index >= first and index < first + scroll.page

func _build_spells(column: VBoxContainer, scroll: VScrollBar) -> void:
	for child in column.get_children():
		if child is Button:
			column.remove_child(child)
			child.queue_free()
	for title: String in _spell_names:
		var button := _button(column, title, false)
		button.name = title.replace(" ", "").validate_node_name()
		button.clip_text = true
		button.pressed.connect(_pick_spell.bind(button))
	column.move_child(column.get_node("Hint"), -1)
	scroll.visible = _spell_names.size() > scroll.page
	scroll.max_value = maxf(scroll.page, _spell_names.size())
	column.custom_minimum_size.x = 0 if scroll.visible else 260
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL if scroll.visible else Control.SIZE_FILL

func refresh(left: int, right: int, names: Array, hints: Array, hands: Array = []) -> void:
	var rebuild := _spell_names != names
	if rebuild:
		_spell_names = names.duplicate()
	for column in [_hands.get_node("Left"), _hands.get_node("Right")]:
		var side := String(column.name).to_lower()
		var scroll: VScrollBar = _hands.get_node(String(column.name) + "Scroll")
		if rebuild:
			_build_spells(column, scroll)
		var selection := left if side == "left" else right
		var title: String = names[selection] if selection >= 0 and selection < names.size() else "—"
		var shortcut: Label = $Bar.get_node(String(column.name))
		shortcut.text = "Q    " + title + "   ·   RMB" if side == "left" else "LMB   ·   " + title + "    E"
		for i in names.size():
			var button: Button = column.get_child(i + 1)
			var hand: String = hands[i] if i < hands.size() else "either"
			button.disabled = hand != "either" and hand != side
			button.set_pressed_no_signal(i == selection and not button.disabled)
			button.tooltip_text = hints[i] if i < hints.size() else ""
			if button.disabled:
				button.tooltip_text += "\n" + hand.capitalize() + " hand only"
		column.get_node("Hint").text = hints[selection] if selection >= 0 and selection < hints.size() else ""
		scroll.set_value_no_signal(clampf(scroll.value, selection - scroll.page + 1, selection))
		_show_rows(scroll.value, column, scroll)

func menu(open: bool) -> void:
	close_catalog()
	$Bar.visible = not open
	equipped_robe.visible = not open
	$Shade.visible = open
