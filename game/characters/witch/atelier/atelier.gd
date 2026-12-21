extends Node3D
## Controls both painted wrists, their wardrobe and spell effects.
const Motion := preload("res://game/characters/witch/atelier/wrist_motion.gd")
const FITS := preload("res://game/characters/witch/atelier/paint/BAKE_Wardrobe.json")
const HANDS := ["left", "right"]
const SLOTS := ["index", "middle", "thumb", "cuff"]
const ALL_PIECES := 0xff
const GloveCatalog := preload("res://framework/items/glove_catalog.gd")
const CastDriver := preload("res://framework/abilities/casting/cast_driver.gd")
const Loadout := preload("res://framework/abilities/casting/ability_loadout.gd")
const Definition := preload("res://framework/abilities/casting/ability_definition.gd")
@export var spell_library: Loadout = Motion.Catalog.DEFAULT
## Optional one-based number row for paired actions. Tab keeps its gear shortcuts.
@export var paired_slots: Array[Definition] = []
## Optional independent tap trial on U (left) and I (right), outside the mouse loadout.
@export var wrist_trial: Definition
@export var left_magic: Resource
@export var right_magic: Resource
@export var glove_catalog: GloveCatalog = preload("res://data/catalogs/CAT_Gloves.tres")
# Keep the public ordered IDs used by capture tools and Play tests.
var KINDS: Array[String] = []
var _titles: Array[String] = []
var _hints: Array[String] = []
var _allowed: Array[String] = []
var left_spell := ""
var right_spell := ""
@onready var auras := {"left": $View/LeftAura, "right": $View/RightAura}
@onready var rime_preparation := {"left": $View/LeftRime, "right": $View/RightRime}
@onready var paint = $View/Paint
@onready var focus := {"left": $Left, "right": $Right}
@onready var orbs := {"left": $View/Green, "right": $View/Violet, "both": $View/Sphere}
@onready var picker = $Picker
var playback := Motion.new()
var casts := CastDriver.new(self)
var enabled := false
var selecting := false
var game
var hero
var _preview := false
var _robes: Array = FITS.data.catalog.robes.duplicate()
var _first_legendary: int
const EFFECT_MODES := ["", "original", "motion", "glow"]
var _effect_mode := 0
var _robe := 1
var _restore_robe := 1
var robe: String:
	get: return _robes[_robe].id
# Preview only. Each bit corresponds to a numbered slot, left hand first.
var _worn := 0
var _restore := ALL_PIECES
var _styles: Array[Dictionary] = []
var glove := ""
var glove_titles: Dictionary[String, String] = {}
var _restore_glove := ""
var _last_heading := NAN
var _last_strafe := 0.0
var _lean := 0.0
var _lean_speed := 0.0
var _glow_overrides := {}

func _ready() -> void:
	auras.left.bind(paint.get_node("Left"), left_magic.light, false)
	auras.right.bind(paint.get_node("Right"), right_magic.light, true)
	focus.left.tint(left_magic)
	focus.right.tint(right_magic)
	playback.catalog = Motion.Catalog.new(spell_library)
	for side in orbs:
		var orb: ColorRect = orbs[side]
		orb.material = orb.material.duplicate()
		if side != "both":
			var tint := Vector3(.035, 1., .555) if side == "left" else Vector3(.60, .12, 1.)
			orb.material.set_shader_parameter(&"witchfire", tint)
			orb.material.set_shader_parameter(&"void_tint", tint)
	picker.selected.connect(equip)
	picker.closed.connect(_menu.bind(false))
	picker.browse.connect(_browse)
	picker.chosen.connect(_wear)
	picker.jewelry_pressed.connect(toggle_jewelry)
	picker.slot_pressed.connect(choose_piece)
	picker.gloves_pressed.connect(toggle_gloves)
	picker.glove_chosen.connect(choose_glove)
	picker.robe_glow_changed.connect(_adjust_glow)
	_setup_gloves()
	_robes.sort_custom(picker.robe_before)
	# Index zero is for removing the robe in Tab, outside both cycles.
	_robes.push_front({"id": "none", "name": "None", "rarity": ""})
	_first_legendary = _robes.find_custom(func(item): return item.rarity == "legendary")
	for slot in HANDS.size() * SLOTS.size():
		_styles.append(_options(slot).front())
	_dress()
	set_physics_process(false)

func bind(owner_game: Node) -> void:
	game = owner_game
	_glow_overrides = game.tuning.section("robe_glow")
	hero = game.player
	_load_spells()
	hero.cancel()
	hero.gestures = self
	hero.hands.hide()
	enabled = true
	set_physics_process(true)
	_refresh()
	_draw_hands()

func _load_spells() -> void:
	var book := playback.catalog
	for spell in paired_slots:
		if not spell:
			continue
		if not spell.rules or spell.rules.hands != "both" or not spell.id.is_valid_identifier() or book.entries.get(spell.id, spell) != spell:
			book.issues.append("Invalid paired shortcut " + spell.id)
			continue
		book.entries[spell.id] = spell
	if wrist_trial:
		if not wrist_trial.rules or wrist_trial.rules.hands != "either" or wrist_trial.rules.activation != "tap" \
				or not wrist_trial.id.is_valid_identifier() or book.entries.has(wrist_trial.id):
			book.issues.append("Invalid wrist shortcut " + wrist_trial.id)
			wrist_trial = null
		else:
			book.entries[wrist_trial.id] = wrist_trial
	# C and the two camera previews can outlive a reduced Tab loadout.
	# Validate their defaults like authored entries, without adding menu rows.
	var charge := preload("res://data/abilities/AB_Combined.tres")
	var grip := preload("res://data/abilities/AB_Undertow.tres")
	if spell_library.combined == charge.id and not book.entries.has(charge.id):
		book.entries[charge.id] = charge
	var hidden_grip: bool = spell_library.grip_preview == grip.id and not book.entries.has(grip.id)
	if hidden_grip:
		book.entries[grip.id] = grip
	for id in book.entries.keys():
		var spell := book.get_spell(id)
		var usable: bool = spell.rules.hands in ["either", "left", "right", "both"]
		if not usable:
			book.issues.append("Unknown hand requirement for " + id)
		for side in ["left","right","both"]:
			if spell.rules.allows(side):
				var reason := casts.problem(side, spell)
				if reason:
					book.issues.append("%s (%s): %s" % [id, side, reason])
					usable = false
		if not usable:
			book.entries.erase(id)
		elif spell != wrist_trial and spell.rules.hands != "both" and not (hidden_grip and id == grip.id):
			KINDS.append(id)
			_titles.append(spell.title)
			_hints.append(spell.hint)
			_allowed.append(spell.rules.hands)
	for issue in book.issues:
		push_error("Casting catalog: " + issue)
	left_spell = _initial("left")
	right_spell = _initial("right")

func _initial(side: String) -> String:
	if spell_library.starting_spell in KINDS and playback.valid_cast(side, spell_library.starting_spell):
		return spell_library.starting_spell
	for id in KINDS:
		if playback.valid_cast(side, id):
			return id
	return ""

func _refresh() -> void:
	picker.refresh(KINDS.find(left_spell), KINDS.find(right_spell), _titles, _hints, _allowed)

func jewelry(side: String) -> Dictionary:
	var pieces := {}
	var first := HANDS.find(side) * SLOTS.size()
	for i in SLOTS.size():
		var slot := first + i
		pieces[SLOTS[i]] = _styles[slot].id if (_worn & (1 << slot)) != 0 else ""
	return pieces

func _options(slot: int) -> Array:
	if slot == -1:
		return _robes
	return FITS.data.catalog.cuffs if SLOTS[slot % SLOTS.size()] == "cuff" else FITS.data.catalog.rings

func _browse(slot: int) -> void:
	var title := "Robes"
	if slot != -1:
		var side: String = HANDS[slot / SLOTS.size()]
		title = side.capitalize() + "   ·   " + String(SLOTS[slot % SLOTS.size()]).capitalize()
	var current: Dictionary = _robes[_robe] if slot == -1 else _styles[slot]
	picker.show_catalog(slot, title, _options(slot), current)

func _wear(slot: int, item: Dictionary) -> void:
	if slot == -1:
		if item.id == "none" and _robe != 0:
			_restore_robe = _robe
		_robe = _robes.find(item)
	elif item.is_empty():
		_worn &= ~(1 << slot)
	else:
		_styles[slot] = item
		_worn |= 1 << slot
	if slot != -1:
		_restore = ALL_PIECES
	_dress()

func _dress() -> void:
	paint.set_equipment(robe, jewelry("left"), jewelry("right"))
	picker.refresh_equipment(_robes[_robe], _worn, _styles)
	_refresh_glow()

func _glow_enabled() -> bool:
	if _robes[_robe].rarity != "legendary":
		return false
	var mode: String = EFFECT_MODES[_effect_mode]
	if mode.is_empty():
		mode = FITS.data.palette.relicModes.get(robe, "glow")
	return mode == "glow"

func _glow_amount() -> float:
	var value = _glow_overrides.get(robe, FITS.data.palette.get("robeGlow", {}).get(robe, 0.45))
	return clampf(value, 0.0, 1.0) if value is float or value is int else 0.45

func _refresh_glow() -> void:
	var available: bool = _robes[_robe].rarity == "legendary"
	var amount := _glow_amount()
	var active := _glow_enabled()
	picker.refresh_glow(amount, available, active)
	for wrist in paint._wardrobes:
		wrist.material.set_shader_parameter(&"robe_glow", amount if active else 0.0)

func _adjust_glow(amount: float) -> void:
	if not _glow_enabled():
		return
	_glow_overrides[robe] = snappedf(clampf(amount, 0.0, 1.0), 0.01)
	_refresh_glow()
	game.tuning.set_section("robe_glow", _glow_overrides)
	game._tuning_changed()

func cycle_robe(step := 1) -> void:
	var current := _robe if _robe != 0 else _restore_robe
	_robe = wrapi(current + step, 1, _robes.size())
	_dress()

func _next_legendary() -> void:
	if _first_legendary == -1:
		return
	_robe = _first_legendary if _robe < _first_legendary else wrapi(_robe + 1, _first_legendary, _robes.size())
	_dress()

func _setup_gloves() -> void:
	if glove_catalog:
		for i in glove_catalog.models.size():
			var model := glove_catalog.models[i]
			if not model or model.title.strip_edges().is_empty() or glove_titles.has(model.id):
				push_error("Missing or duplicate glove entry at row %d" % (i + 1))
				continue
			# Linen uses its own painted sheets. All other IDs need an overlay material.
			if model.id != "linen" and not paint.MATERIALS.has(model.id):
				push_error("Missing glove material for " + model.id)
				continue
			glove_titles[model.id] = model.title
	if not glove_titles.is_empty():
		_restore_glove = glove_titles.keys().front()
	picker.setup_gloves(glove_titles)

func choose_glove(id: String) -> void:
	if id != "":
		if not glove_titles.has(id):
			return
		_restore_glove = id
	glove = id
	paint.set_glove(glove)
	picker.refresh_gloves(glove)

func toggle_gloves() -> void:
	choose_glove(_restore_glove if glove.is_empty() else "")

func cycle_gloves() -> void:
	var ids := glove_titles.keys()
	if not ids.is_empty():
		choose_glove(ids[(ids.find(glove) + 1) % ids.size()])

func toggle_jewelry() -> void:
	if _worn == 0:
		_worn = _restore
	else:
		_restore = _worn
		_worn = 0
	_dress()

func choose_piece(slot: int, cycle: bool) -> void:
	if slot < 0 or slot >= _styles.size():
		return
	if cycle:
		var options := _options(slot)
		_styles[slot] = options[(options.find(_styles[slot]) + 1) % options.size()]
		_worn |= 1 << slot
	else:
		_worn ^= 1 << slot
	_restore = ALL_PIECES
	_dress()

func _interruptible(side: String) -> bool:
	var take := playback.current(side)
	return not take or take.definition.rules.interruptible

func _cycle_spell(side: String, step: int) -> void:
	var index := KINDS.find(left_spell if side == "left" else right_spell)
	for count in KINDS.size():
		index = posmod(index + step, KINDS.size())
		if playback.valid_cast(side, KINDS[index]):
			equip(side, index)
			return

func equip(side: String, index: int) -> void:
	if index < 0 or index >= KINDS.size() or not side in HANDS:
		return
	if not playback.valid_cast(side, KINDS[index]) or not _interruptible(side):
		return
	if playback.active("both"):
		cancel()
	else:
		playback.cancel_wrist(side)
		auras[side].clear()
		casts.clear_preparation(side)
		focus[side].clear()
		casts.stop_charge(side)
		orbs[side].hide()
	if side == "left":
		left_spell = KINDS[index]
	else:
		right_spell = KINDS[index]
	_refresh()

func _menu(open: bool) -> void:
	if open:
		game._release()
	selecting = open
	picker.menu(open)
	game._sync()

func trial_action(event: InputEventKey) -> Definition:
	if selecting or (event.pressed and event.get_modifiers_mask()):
		return null
	var key := event.physical_keycode if event.physical_keycode else event.keycode
	if key in [KEY_U, KEY_I]:
		return wrist_trial
	if key < KEY_1 or key > KEY_9:
		return null
	var index := key - KEY_1
	return paired_slots[index] if index < paired_slots.size() else null

func shortcut(event: InputEventKey) -> bool:
	# Routed by play.gd only during Atelier play and its paused spellbook.
	var trial := trial_action(event)
	if trial and not event.echo:
		if trial == wrist_trial:
			var key := event.physical_keycode if event.physical_keycode else event.keycode
			var side := "left" if key == KEY_U else "right"
			if event.pressed and enabled and not _preview and not playback.active(side) and not playback.held(side):
				hero._wake()
				playback.press(side, trial.id)
				playback.release(side)
		else:
			_paired_input(trial.id, event.pressed)
		return true
	if event.pressed and _glow_enabled() and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
		var code := event.keycode
		if code in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			_adjust_glow(_glow_amount() + (-0.05 if code in [KEY_MINUS, KEY_KP_SUBTRACT] else 0.05))
			return true
	if selecting and event.pressed and event.keycode == KEY_ESCAPE and picker.catalog.visible:
		picker.close_catalog()
		return true
	if event.pressed and not (event.echo or event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
		var key := event.keycode
		if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_8:
			key = event.physical_keycode
		if key == KEY_J:
			_effect_mode = (_effect_mode + 1) % EFFECT_MODES.size()
			for wrist in ["Left", "Right"]:
				paint.get_node(wrist + "/Wardrobe").preview_mode = EFFECT_MODES[_effect_mode]
			var label: String = ["Per item", "Original", "Animated", "Animated + glow"][_effect_mode]
			picker.wardrobe.get_node("Preview").text = "J    ·    Legendary effects    ·    " + label
			_dress()
			return true
		if key == KEY_G:
			toggle_jewelry()
			return true
		if key == KEY_L:
			if event.shift_pressed:
				_wear(-1, _robes[_restore_robe if _robe == 0 else 0])
			else:
				_next_legendary()
			return true
		if key == KEY_H:
			toggle_gloves()
			return true
		if key == KEY_Y:
			cycle_gloves()
			return true
		if key >= KEY_1 and key <= KEY_8:
			choose_piece(key - KEY_1, event.shift_pressed)
			return true
	if selecting and event.keycode not in [KEY_Q, KEY_E, KEY_X]:
		if event.pressed and event.keycode in [KEY_ESCAPE, KEY_TAB, KEY_ENTER]:
			_menu(false)
		return true
	if event.keycode == KEY_C:
		_paired_input(spell_library.combined, event.pressed)
		return true
	if not event.pressed:
		return false
	var step := -1 if event.shift_pressed else 1
	match event.keycode:
		KEY_TAB: _menu(true)
		KEY_Q: _cycle_spell("left", step)
		KEY_E: _cycle_spell("right", step)
		KEY_X:
			if not _interruptible("left") or not _interruptible("right"):
				return true
			if not playback.valid_cast("left", right_spell) or not playback.valid_cast("right", left_spell):
				return true
			cancel()
			var previous := left_spell
			left_spell = right_spell
			right_spell = previous
			_refresh()
		_: return false
	return true

func _paired_input(kind: String, down: bool) -> void:
	# C and each training key only release the cast they started.
	if not down:
		if playback.active("both") == kind:
			playback.release("both")
		return
	if _preview or not enabled or playback.active("both") or not playback.valid_cast("both", kind):
		return
	if _interruptible("left") and _interruptible("right"):
		hero._wake()
		cancel()
		playback.press("both", kind)
		if playback.catalog.get_spell(kind).rules.activation == "tap":
			playback.release("both")

func configure_casting(config: Dictionary) -> void:
	playback.configure_casting(config)

func trigger(side: String, down: bool) -> void:
	if _preview or selecting or not enabled or side not in HANDS:
		return
	if down:
		var current := left_spell if side == "left" else right_spell
		var opposite := right_spell if side == "left" else left_spell
		playback.press(side, current, opposite)
	else:
		playback.release(side)

func preview_charge() -> void:
	cancel()
	_preview = true
	playback.press("both", spell_library.combined)

func preview_grasp() -> void:
	cancel()
	_preview = true
	playback.press("right", spell_library.grip_preview)

func cancel(immediate := false) -> void:
	_preview = false
	playback.cancel(immediate)
	for side in HANDS:
		auras[side].clear()
		casts.clear_preparation(side)
	for side in casts.charging.keys():
		casts.stop_charge(side)
	hero.charge = 0.
	for effect in focus.values():
		effect.clear()
	for orb in orbs.values():
		orb.hide()
	if immediate:
		_draw_hands()

func block_hit() -> bool:
	for side in HANDS:
		var effect = focus[side]
		if effect.guarding:
			effect.flare = 1.
			var take := playback.current(side)
			if take:
				casts.play_sound(side, take.definition.presentation.block_sound)
			return true
	return false

func glow(side: String) -> float:
	var effect = focus[side]
	var charge := playback.power(side) if casts.charging.has(side) or casts.charging.has("both") else 0.
	var steady := .64 if effect.emitting else (.32 if effect.guarding or effect.captive.target else 0.)
	return maxf(maxf(steady, charge), effect.flare)

func _gait() -> void:
	var track: AnimationPlayer = hero.motion
	var t := track.current_animation_position if track.is_playing() else 0.
	if hero._in_flight:
		var elapsed := (.16 if track.current_animation == "airborne" else 0.) + t
		playback.locomotion("jump", minf(.60, elapsed) / .94)
	elif track.current_animation == "land" and track.is_playing():
		playback.locomotion("jump", (.6 + t) / .94)
	elif hero._pace > .09:
		playback.locomotion("run" if Input.is_action_pressed("run") else "walk", hero._stride / TAU)
	else:
		playback.locomotion("", 0.)

func _draw_hands(delta := 0.0) -> void:
	var combined := playback.active("both") != ""
	for side in HANDS:
		var hand := playback.sample(side)
		paint.show_hand(hand, combined)
		var take := playback.current(side)
		if take and take.delay > 0.0:
			take = null
		casts.draw_preparation(side, take)
		var blend = take.definition.presentation.blend if take else null
		var intensity := 0.0
		if blend:
			var charging := casts.charging.has("both") or casts.charging.has(side)
			var active: bool = playback.held(side) or not take.definition.rules.loops()
			if charging:
				intensity = lerpf(blend.sustain, 1., playback.power(side))
			elif active and hand.pose != "rest":
				intensity = blend.sustain
			intensity = maxf(intensity, focus[side].flare)
		auras[side].drive(paint.get_node(side.capitalize()), hand, blend, intensity, delta)
	hero.charge = 0.
	for side in orbs:
		var orb: ColorRect = orbs[side]
		orb.visible = casts.charging.has(side)
		if not orb.visible:
			continue
		var amount := playback.power(side)
		hero.charge = maxf(amount, hero.charge)
		var look: Resource = playback.current(side).definition.presentation
		if not look.show_orb:
			orb.hide()
			continue
		var center: Vector2 = look.orb_origin.point(paint, side)
		var radius := lerpf(14., 76. if side == "both" else 52., amount)
		var diameter := radius * 4.4 * minf(paint.size.x / 1280., paint.size.y / 720.)
		orb.size = Vector2.ONE * diameter
		orb.position = center - orb.size * .5
		orb.material.set_shader_parameter(&"clock", hero._clock)
		orb.material.set_shader_parameter(&"power", amount)
		orb.material.set_shader_parameter(&"classic", game.display.retro)

func _update_flask(delta: float) -> void:
	if robe != "vest144":
		_last_heading = NAN
		return
	var heading: float = hero.rotation.y
	var strafe: float = hero.velocity.dot(hero.global_basis.x)
	if is_nan(_last_heading):
		_last_heading = heading
		_last_strafe = strafe
		_lean = 0.0
		_lean_speed = 0.0
	# A turn or change in lateral speed pushes the surface. The two
	# wrists share inertia even when a new pose replaces the atlas layer.
	var turn := angle_difference(_last_heading, heading)
	_lean_speed += clampf(24.0 * turn - 1.85 * (strafe - _last_strafe), -12.0, 12.0)
	_last_heading = heading
	_last_strafe = strafe
	_lean_speed += (clampf(-0.09 * strafe, -0.5, 0.5) - _lean) * 112.0 * delta
	_lean_speed *= exp(-6.3 * delta)
	_lean = clampf(_lean + _lean_speed * delta, -1.0, 1.0)
	for wrist in paint._wardrobes:
		wrist.liquid_lean = _lean

func _physics_process(delta: float) -> void:
	_update_flask(delta)
	_gait()
	playback.advance(delta)
	_draw_hands(delta)
	for side in HANDS:
		focus[side].advance(delta)
