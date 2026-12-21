extends SceneTree
## Inject unlisted resources into real Play in memory. Never change the F5 loadout.
const SCENE := preload("res://game/environments/catacombs/LVL_Main.tscn")
const FIST := preload("res://data/abilities/AB_QuickFist.tres")
const PLAY := preload("res://tests/full_casts.tres")
const Catalog := preload("res://framework/abilities/casting/ability_catalog.gd")
var errors := 0
var events := []
var shots := []
var poses := []
var hands

func _initialize() -> void:
	if not "--test-no-mouse-capture" in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _capture(event) -> void:
	events.append(event)
	poses.append(hands.playback.sample("left" if event.side == "both" else event.side).pose)

func _clear() -> void:
	hands.cancel(true)
	shots.clear()
	events.clear()
	poses.clear()

func _equip(side: String, kind: String) -> void:
	hands.equip(side, hands.KINDS.find(kind))

func _run() -> void:
	var game := SCENE.instantiate()
	hands = game.get_node("Stage/Atelier")
	var book := PLAY.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	# Deep-copy only the authored subresources of the extra variation.
	var volley := FIST.duplicate(true)
	volley.id = "test_volley"
	volley.title = "Test Volley"
	volley.rules.hands = "left"
	volley.rules.interruptible = false
	volley.gesture.speed = 2.
	var echo = volley.emissions[0].duplicate(true)
	echo.delay = .04
	echo.origin.offset += Vector2(133, -35)
	echo.origin.depth = 1.13
	volley.emissions.append(echo)
	book.spells.append(FIST)
	book.spells.append(volley)
	hands.spell_library = book
	root.add_child(game)
	current_scene = game
	hands.set_physics_process(false)
	hands.casts.executed.connect(_capture)
	game.player.launch.connect(func(id, pos, aim, power): shots.append([id, pos, aim, power]))
	var motion = hands.playback
	_check(motion.catalog.issues.is_empty() and hands.KINDS.size() == 11, "Unexpected loadout")
	_check(PLAY.spells.size() == 10 and FIST.emissions.size() == 1, "Mutated shared authoring data")
	_check(poses.is_empty() and not motion.valid_cast("right", volley.id), "Left restriction")
	_equip("right", volley.id)
	_check(hands.right_spell == "cast", "Right wrist accepted invalid spell")
	for side in ["left","right"]:
		_clear()
		_equip(side, FIST.id)
		hands.trigger(side, true)
		motion.advance(.139)
		_check(events.is_empty(), "Shot before closure")
		motion.advance(.001)
		_check(poses == ["grasp_crush"] and shots.size() == 1, "Gesture lost closed fist")
		if shots.size():
			_check(shots[0][0] == (&"witchfire" if side == "left" else &"void"), "Wrong hand projectile")
			var point: Vector2 = hands.paint.get_node(side.capitalize() + "/Anchors/Push").to_global(Vector2(188, -120))
			_check(game.player.eye.unproject_position(shots[0][1]).distance_to(point) < .02, "Wrong origin")
		motion.advance(1.)
		_check(events.size() == 1 and not hands.focus[side].captive.target, "Fist grabbed a victim or repeated")
		hands.trigger(side, false)
	_clear()
	_equip("left", volley.id)
	hands.trigger("left", true)
	_equip("left", "cast")
	_check(hands.left_spell == volley.id, "Interruptible flag ignored")
	motion.advance(.071)
	_check(shots.size() == 1, "Unexpected first salvo")
	hands.cancel()
	motion.advance(.4)
	_check(shots.size() == 1, "Delayed launch survived hard cancel")
	_clear()
	hands.trigger("left", true)
	motion.advance(.22)
	_check(shots.size() == 2, "Lost an emission in a slow tick")
	if events.size() == 2:
		_check(events[0].instance_id == events[1].instance_id and is_equal_approx(events[1].age, .18), "Timing or identity")
		var eye: Camera3D = game.player.eye
		_check(is_equal_approx(-eye.to_local(events[1].origin).z, 1.13), "Wrong depth")
		_check(events[0].origin.distance_to(events[1].origin) > .3, "Shared emission origin")
	_clear()
	_equip("left","cast")
	hands.trigger("left", true)
	motion.advance(.5)
	_check(events.size() == 2 and events[0].instance_id != events[1].instance_id, "Repeat reused instance ID")
	_clear()
	_equip("left", "single")
	_equip("right", "single")
	hands.trigger("left", true)
	hands.trigger("right", true)
	motion.advance(.3)
	_check(events.size() == 2 and events[0].instance_id != events[1].instance_id, "Shared left/right state")
	_equip("left", "cast")
	_check(hands.casts.charging.keys() == ["right"], "Cancelled opposite charge")
	_clear()
	var saved = motion.catalog
	var bad = FIST.duplicate(true)
	bad.id = "bad_data"
	book.spells.append(bad)
	motion.catalog = Catalog.new(book)
	bad.emissions[0].marker = "Nonexistent"
	_check(not motion.valid_cast("left", bad.id), "Invalid marker")
	bad.emissions[0].marker = "Crush"
	bad.emissions[0].origin.socket = "Missing"
	_check(not hands.casts.problem("left", bad).is_empty(), "Invalid socket")
	bad.emissions[0].origin.socket = "Push"
	bad.emissions[0].payload = &"missing"
	_check(not hands.casts.problem("left", bad).is_empty(), "Invalid projectile")
	for id in ["sustained","single"]:
		var late = saved.get_spell(id).duplicate(true)
		late.emissions[0].delay = .3
		motion.catalog.entries[id] = late
		_check(not motion.valid_cast("left", id), "Delayed start could survive early exit " + id)
	motion.catalog = saved
	_clear()
	var protected_cast = saved.get_spell("cast").duplicate(true)
	protected_cast.rules.interruptible = false
	saved.entries["cast"] = protected_cast
	_equip("left", "cast")
	_equip("right", "cast")
	hands.trigger("left", true)
	hands.trigger("right", true)
	var combo := InputEventKey.new()
	combo.keycode = KEY_C
	combo.pressed = true
	hands.shortcut(combo)
	motion.advance(.12)
	_check(shots.size() == 2 and not motion.active("both"), "C interrupted protected wrists")
	_clear()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10) # Allow the real-time Dummy mixer to release launch voices.
	print("Cast definitions, gestures, origins and cancellation. Errors ", errors)
	quit(1 if errors else 0)
