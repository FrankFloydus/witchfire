extends Node3D
## Controls both painted wrists, their wardrobe and spell effects.
const Motion := preload("res://player/atelier/motion.gd")
const FITS := preload("res://player/atelier/paint/wardrobe.json")
const HANDS := ["left", "right"]
const SLOTS := ["index", "middle", "thumb", "cuff"]
const ALL_PIECES := 0xff
const GLOVES := {
	"linen": "Linen Wraps",
	"kid": "Kidskin Gloves",
	"lace": "Mourning Lace",
	"scale": "Serpent Gloves",
	"chapel": "Chapel Gloves",
}
const KINDS := ["cast", "single", "invocation", "snap", "ward", "sustained", "grasp", "undertow"]
const TITLES := ["Quick Cast", "Charged Cast", "Invocation", "Snap", "Ward", "Sustained", "Grasp", "Undertow"]
const HELP := ["Hold to repeat", "Hold and release", "Tap to invoke", "Tap to snap", "Hold to guard", "Hold to stream", "Tap to crush", "Hold to lift, release to crush"]
@export_enum("cast", "single", "invocation", "snap", "ward", "sustained", "grasp", "undertow") var left_spell := "cast"
@export_enum("cast", "single", "invocation", "snap", "ward", "sustained", "grasp", "undertow") var right_spell := "cast"
@export var left_magic: Resource
@export var right_magic: Resource
@export_group("Casting effects")
@export var cast_blends: Dictionary[String, Resource] = {
	"cast": preload("res://effects/hand_cast/kindle.tres"),
	"single": preload("res://effects/hand_cast/gather.tres"),
	"charge": preload("res://effects/hand_cast/gather.tres"),
	"sustained": preload("res://effects/hand_cast/stream.tres"),
	"ward": preload("res://effects/hand_cast/veil.tres"),
	"undertow": preload("res://effects/hand_cast/veil.tres"),
	"grasp": preload("res://effects/hand_cast/veil.tres"),
	"snap": preload("res://effects/hand_cast/kindle.tres"),
	"invocation": preload("res://effects/hand_cast/kindle.tres"),
}
@onready var auras := {"left": $View/LeftAura, "right": $View/RightAura}
@onready var paint = $View/Paint
@onready var focus := {"left": $Left, "right": $Right}
@onready var orbs := {"left": $View/Green, "right": $View/Violet, "both": $View/Sphere}
@onready var picker = $Picker
var playback := Motion.new()
var enabled := false
var selecting := false
var game
var hero
var _charging := {}
var _combo_buttons := false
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
var _restore_glove := "linen"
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
	playback.marked.connect(_marked)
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
	picker.setup_gloves(GLOVES)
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
	for side in HANDS:
		focus[side].beam.bind_emitter(hero, focus[side], _anchor(side, "Beam"))
	hero.cancel()
	hero.gestures = self
	hero.hands.hide()
	enabled = true
	set_physics_process(true)
	_refresh()
	_draw_hands()

func _refresh() -> void:
	picker.refresh(KINDS.find(left_spell), KINDS.find(right_spell), TITLES, HELP)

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

func choose_glove(id: String) -> void:
	if id != "":
		_restore_glove = id
	glove = id
	paint.set_glove(glove)
	picker.refresh_gloves(glove)

func toggle_gloves() -> void:
	choose_glove(_restore_glove if glove.is_empty() else "")

func cycle_gloves() -> void:
	var ids := GLOVES.keys()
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

func equip(side: String, index: int) -> void:
	if index < 0 or index >= KINDS.size() or not side in HANDS:
		return
	if playback.active("both"):
		cancel()
	else:
		playback.cancel_wrist(side)
		auras[side].clear()
		focus[side].clear()
		_charging.erase(side)
		orbs[side].hide()
		if _charging.is_empty():
			hero.charge = 0.
			hero.get_node("Audio/Summon").stop()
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

func shortcut(event: InputEventKey) -> bool:
	# Routed by game.gd only during Atelier play and its paused spellbook.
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
		if event.pressed:
			hero._wake()
			if playback.active("both") != "charge":
				cancel()
				playback.press("both", "charge")
		else:
			playback.release("both")
		return true
	if not event.pressed:
		return false
	var step := -1 if event.shift_pressed else 1
	match event.keycode:
		KEY_TAB: _menu(true)
		KEY_Q: equip("left", posmod(KINDS.find(left_spell) + step, KINDS.size()))
		KEY_E: equip("right", posmod(KINDS.find(right_spell) + step, KINDS.size()))
		KEY_X:
			cancel()
			var previous := left_spell
			left_spell = right_spell
			right_spell = previous
			_refresh()
		_: return false
	return true

func trigger(side: String, down: bool) -> void:
	if _preview or selecting or not enabled:
		return
	if down:
		var other := "right" if side == "left" else "left"
		if left_spell == "cast" and right_spell == "cast" and playback.held(other) and not playback.active("both"):
			cancel()
			_combo_buttons = true
			playback.press("both", "charge")
		else:
			playback.press(side, left_spell if side == "left" else right_spell)
	elif _combo_buttons:
		_combo_buttons = false
		playback.release("both")
	else:
		playback.release(side)

func preview_charge() -> void:
	cancel()
	_preview = true
	playback.press("both", "charge")

func preview_grasp() -> void:
	cancel()
	_preview = true
	playback.press("right", "undertow")

func cancel(immediate := false) -> void:
	_preview = false
	playback.cancel(immediate)
	for aura in auras.values():
		aura.clear()
	_charging.clear()
	_combo_buttons = false
	hero.charge = 0.
	hero.get_node("Audio/Summon").stop()
	for effect in focus.values():
		effect.clear()
	for orb in orbs.values():
		orb.hide()
	if immediate:
		_draw_hands()

func block_hit() -> bool:
	for effect in focus.values():
		if effect.guarding:
			effect.flare = 1.
			hero.get_node("Audio/Hit").play()
			return true
	return false

func glow(side: String) -> float:
	var effect = focus[side]
	var charge := playback.power(side) if _charging.has(side) or _charging.has("both") else 0.
	var steady := .64 if effect.emitting else (.32 if effect.guarding or effect.captive.target else 0.)
	return maxf(maxf(steady, charge), effect.flare)

func _marked(side: String, kind: String, marker: String) -> void:
	# Rehearsals can light the hands but must not fire, seize or crush.
	if _preview and marker != "Gather":
		return
	if marker in ["Release", "Snap", "Invoke", "Crush", "Ward", "Emit", "Catch"]:
		for wrist in HANDS:
			if side == "both" or side == wrist:
				auras[wrist].flash = 1.
	if marker == "Gather":
		if _charging.is_empty():
			hero.get_node("Audio/Summon").play()
		_charging[side] = true
	if marker == "Release" and kind in ["cast", "single", "charge"]:
		_launch(side, playback.power(side) if kind != "cast" else .33)
		_charging.erase(side)
		if kind != "cast" and _charging.is_empty():
			hero.get_node("Audio/Summon").stop()
	if side == "both":
		return
	var effect = focus[side]
	match marker:
		"Snap", "Invoke":
			# Test payloads while the final abilities are still being designed.
			_launch(side, .33)
		"Ward": effect.guarding = true
		"Lower": effect.guarding = false
		"Emit": effect.emitting = true
		"Release": effect.emitting = false
		"Catch": effect.catch_target(hero, focus.right if side == "left" else focus.left)
		"Crush": effect.crush(kind == "undertow")

func _anchor(side: String, marker: String) -> Marker2D:
	return paint.get_node(side.capitalize() + "/Anchors/" + marker)

func _launch(side: String, power: float) -> void:
	var kind := &"combined" if side == "both" else (&"witchfire" if side == "left" else &"void")
	var point: Vector2 = paint.size * Vector2(.5, .67)
	if side != "both":
		paint.show_hand(playback.sample(side))
		var move := playback.active(side)
		point = _anchor(side, move.capitalize() if move in ["snap", "invocation"] else "Push").global_position
		focus[side].flare = 1.
	var origin: Vector3 = hero.eye.project_position(point, .78)
	hero.launch.emit(kind, origin, -hero.eye.global_basis.z, maxf(.09, power))
	hero._kick = (.55 + power * .65 if side == "both" else .145) * hero.kick_scale
	hero._shock = hero._kick * .38
	hero.get_node("Audio/" + String(kind).capitalize()).play()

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
	var combined := playback.active("both") == "charge"
	for side in HANDS:
		var hand := playback.sample(side)
		paint.show_hand(hand, combined)
		var action := playback.active(side)
		var blend = cast_blends.get(action)
		var intensity := 0.0
		if blend:
			var charging := _charging.has("both") or _charging.has(side)
			var active := playback.held(side) or action in ["cast", "grasp", "invocation", "snap"]
			if charging:
				intensity = lerpf(blend.sustain, 1., playback.power(side))
			elif active and hand.pose != "rest":
				intensity = blend.sustain
			intensity = maxf(intensity, focus[side].flare)
		auras[side].drive(paint.get_node(side.capitalize()), hand, blend, intensity, delta)
	hero.charge = 0.
	for side in orbs:
		var orb: ColorRect = orbs[side]
		orb.visible = _charging.has(side)
		if not orb.visible:
			continue
		var amount := playback.power(side)
		hero.charge = maxf(amount, hero.charge)
		var center: Vector2
		if side == "both":
			center = _anchor("left", "Convergence").global_position.lerp(_anchor("right", "Convergence").global_position, .5)
		else:
			center = _anchor(side, "Charge").global_position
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
