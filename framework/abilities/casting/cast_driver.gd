extends RefCounted
## Bridge from authored motion events to the existing Play components.
const CastContext := preload("res://framework/abilities/casting/cast_context.gd")
signal executed(context: CastContext)

## Optional per-emission modifier (CastContext, ResolvedEffect). Edit only the snapshot.
var modify_effect: Callable
var hands
var charging := {}
var _preparing := {}
var _sockets := {}

func _init(owner) -> void:
	hands = owner
	hands.playback.emitted.connect(_emit_action)

func _sound(side: String, cue: String) -> AudioStreamPlayer:
	if cue.is_empty():
		return null
	if cue.begins_with("focus/") and side != "both":
		return hands.focus[side].get_node_or_null(cue.trim_prefix("focus/"))
	return hands.hero.get_node_or_null("Audio/" + cue)

func play_sound(side: String, cue: String) -> void:
	var sound := _sound(side, cue)
	if sound:
		sound.play()

func _preparation(side: String, name: String):
	return hands.get_node_or_null("View/" + side.capitalize() + name)

func _projectile(spell: Resource) -> Resource:
	for event in spell.emissions:
		if event.action == "projectile":
			return event
	return null

## A definition can be well timed yet unusable with this scene's sockets or voices.
func problem(side: String, spell: Resource) -> String:
	var problem_text: String = spell.effect_problem()
	if problem_text:
		return problem_text
	if not hands.playback.valid_cast(side, spell.id):
		return "invalid gesture, lens or marker timing"
	var look: Resource = spell.presentation
	if look.motion_profile != "legacy":
		if not look.motion_profile in preload("res://game/characters/witch/camera/camera_profile.gd").TITLES:
			return "unknown motion profile"
		var shot := _projectile(spell)
		if not shot:
			return "motion profile needs a projectile"
		if not look.thrust_marker.is_empty():
			var clip = hands.playback._clip_for(side, spell)
			var start: float = clip.marks.get(look.thrust_marker, -1.)
			if start <= 0. or start >= clip.marks[shot.marker] + shot.delay:
				return "thrust marker must precede launch"
	for cue in [look.charge_sound, look.block_sound]:
		if cue and not _sound(side, cue):
			return "missing cue " + cue
	if look.preparation:
		var node = _preparation(side, look.preparation)
		var first := _projectile(spell)
		if side == "both" or not node or not node.has_method("drive") or not node.has_method("clear") or not first or not first.origin or first.origin.space != "socket":
			return "preparation needs a wrist effect and a socket projectile"
	for event in spell.emissions:
		var sound: String = event.sound_for(side)
		if sound and not _sound(side, sound):
			return "missing cue " + sound
		if event.action not in ["projectile","gather","guard","lower","stream","stop_stream","catch","crush","flash"]:
			return "unknown event action"
		if side == "both" and event.action not in ["gather", "projectile", "flash"]:
			return "paired action requires a shared effect"
		if event.action in ["projectile", "stream"]:
			if not event.origin or not event.origin.valid(hands.paint, side):
				return "invalid origin at " + event.marker
			if event.action == "stream" and event.origin.space != "socket":
				return "streams require a wrist socket"
		if event.action == "projectile":
			var id: StringName = event.payload_for(side)
			if not hands.game.spells.spells.any(func(p): return p.id == id):
				return "unknown projectile " + String(id)
			if event.use_charge and not spell.rules.power_marker:
				return "no power marker"
		if event.action == "gather" and look.show_orb and (not look.orb_origin or not look.orb_origin.valid(hands.paint, side)):
			return "charge requires an orb origin"
	return ""

## Child of the actual hand socket. Tracks rotation and mirror without changing
## a shared anchor while the other hand or another cast is using it.
func _socket(side: String, origin: Resource) -> Marker2D:
	var base: Marker2D = origin.anchor(hands.paint, side)
	var offset: Vector2 = origin.local_offset(side)
	if offset == Vector2.ZERO:
		return base
	if not _sockets.has(origin):
		_sockets[origin] = {}
	if not _sockets[origin].has(side):
		var child := Marker2D.new()
		base.add_child(child)
		_sockets[origin][side] = child
	var point: Marker2D = _sockets[origin][side]
	point.position = offset
	return point

func draw_preparation(side: String, take) -> void:
	var look: Resource = take.definition.presentation if take else null
	var next = _preparation(side, look.preparation) if look and look.preparation else null
	if _preparing.get(side) != next:
		clear_preparation(side)
		if next:
			_preparing[side] = next
	if next:
		var first := _projectile(take.definition)
		next.drive(_socket(side, first.origin), take.age, take.clip.marks[first.marker] + first.delay)

func clear_preparation(side: String) -> void:
	if _preparing.has(side):
		_preparing[side].clear()
		_preparing.erase(side)

func stop_charge(side: String) -> void:
	if not charging.has(side):
		return
	var cue: String = charging[side]
	charging.erase(side)
	if cue and not charging.values().has(cue):
		_sound(side, cue).stop()
	if charging.is_empty():
		hands.hero.charge = 0.

func _emit_action(side: String, _id: String, event: Resource) -> void:
	if hands._preview and event.action != "gather":
		return
	var take = hands.playback.current(side)
	var look: Resource = take.definition.presentation
	if event.flash:
		for wrist in hands.HANDS:
			if side == "both" or side == wrist:
				hands.auras[wrist].flash = 1.
	if event.action == "gather":
		if not charging.values().has(look.charge_sound):
			play_sound(side, look.charge_sound)
		charging[side] = look.charge_sound
	if hands._preview:
		return
	var ctx := CastContext.new(hands.hero, take, event, hands.playback.power(side), modify_effect)
	match event.action:
		"projectile":
			stop_charge(side)
			_launch(ctx, event.origin, look)
		"guard": hands.focus[side].guarding = true
		"lower": hands.focus[side].guarding = false
		"stream":
			var effect = hands.focus[side]
			effect.beam.bind_emitter(hands.hero, effect, _socket(side, event.origin), ctx)
			effect.beam.palm_depth = event.origin.depth
			effect.emitting = true
		"stop_stream": hands.focus[side].emitting = false
		"catch": hands.focus[side].catch_target(hands.hero, hands.focus.right if side == "left" else hands.focus.left)
		"crush": hands.focus[side].crush(event.lethal)
	play_sound(side, event.sound_for(side))
	executed.emit(ctx)

func _launch(ctx: CastContext, origin: Resource, look: Resource) -> void:
	# The marker may have fallen between physics ticks. Sample precisely now.
	for wrist in hands.HANDS:
		if ctx.side == wrist or origin.space == "between":
			hands.paint.show_hand(hands.playback.sample(wrist), hands.playback.active("both") != "")
	if ctx.side != "both":
		hands.focus[ctx.side].flare = 1.
	var hero = hands.hero
	ctx.origin = hero.eye.project_position(origin.point(hands.paint, ctx.side), origin.depth)
	if look.motion_profile == "legacy":
		hero._kick = (look.kick + ctx.power * look.power_kick) * hero.kick_scale
		hero._shock = hero._kick * look.shock
	ctx.power = maxf(.09, ctx.power)
	hero.launch.emit(ctx.payload, ctx.origin, ctx.direction, ctx.power)
