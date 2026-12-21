extends SceneTree
## Drive real wrist input and launches with an isolated, deliberately short library.
const SCENE := preload("res://game/environments/catacombs/LVL_Main.tscn")
const Loadout := preload("res://framework/abilities/casting/ability_loadout.gd")
const QUICK := preload("res://data/abilities/AB_QuickCast.tres")
var game
var hands
var motion
var shots: Array[StringName] = []
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _reset(mode: String, left := 1., right := 1.) -> void:
	hands.cancel(true)
	hands.configure_casting({"mode": mode, "left_speed": left, "right_speed": right})
	hands.equip("left", 0)
	hands.equip("right", 0)
	shots.clear()

func _tap(side: String) -> void:
	hands.trigger(side, true)
	hands.trigger(side, false)

func _charge(down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_C
	key.pressed = down
	hands.shortcut(key)

func _timing() -> void:
	_reset("independent")
	game.player.trigger(1, true)
	motion.advance(.04)
	game.player.trigger(2, true)
	motion.advance(.075)
	_check(shots == [&"void"] and not motion.active("both"), "Independent launch")
	game.player.trigger(1, false)
	motion.advance(.34)
	_check(shots == [&"void", &"witchfire", &"witchfire"], "Independent release")

	_reset("alternating")
	_tap("right")
	motion.advance(.04)
	_tap("left")
	motion.advance(.224)
	_check(shots == [&"void"], "Early staggered shot")
	motion.advance(.001)
	_check(shots == [&"void", &"witchfire"], "Lost pending tap at half-cycle")
	_reset("alternating")
	hands.trigger("left", true)
	motion.advance(.31)
	_tap("right")
	motion.advance(.115)
	_check(shots == [&"witchfire", &"witchfire", &"void"], "Repeat opened another window")

	_reset("synchronized", 2., .5)
	_tap("left")
	motion.advance(.042)
	_tap("right")
	motion.advance(.229)
	_check(shots.is_empty(), "Fast wrist escaped synchronization")
	motion.advance(.001)
	_check(shots == [&"witchfire", &"void"], "Unequal speeds missed synchronized release")
	_reset("synchronized")
	_tap("left")
	motion.advance(.174)
	_check(shots.is_empty(), "Solo window shortened")
	motion.advance(.001)
	_check(shots == [&"witchfire"], "Solo tap lost")
	_tap("right")
	motion.advance(.115)
	_check(shots == [&"witchfire", &"void"], "Recovering hand delayed opposite tap")

func _speeds() -> void:
	_reset("synchronized", .1, 3.)
	hands.equip("right", hands.KINDS.find("rime"))
	hands.trigger("right", true)
	hands.trigger("left", true)
	motion.advance(.058)
	_check(shots.size() == 1 and not motion.active("both"), "Fast Rimebind")
	motion.advance(.172)
	_check(shots.size() == 2 and shots.back() == &"witchfire", "Non-repeat opened sync window")
	motion.advance(.5)
	_check(shots.size() == 2 and QUICK.gesture.speed == 1., "Rimebind repeated or shared speed changed")
	_reset("alternating", 2., .5)
	hands.equip("left", hands.KINDS.find("single"))
	hands.equip("right", hands.KINDS.find("sustained"))
	hands.trigger("left", true)
	hands.trigger("right", true)
	motion.advance(.25)
	_check(is_equal_approx(motion.power("left"), .5) and not hands.focus.right.emitting, "Charge and stream speed")
	motion.advance(.05)
	_check(hands.focus.right.emitting, "Late stream start")
	hands.trigger("right", false)
	hands.trigger("left", false)
	motion.advance(.1)
	_check(not hands.focus.right.emitting and shots == [&"witchfire"], "Stream or charge release")

func _frame_rates() -> void:
	# More than one shot can fall in the same tick. The two sequences must
	# interleave in the same order, including at the fastest trial speed.
	for fps in [1, 8, 60, 144]:
		_reset("alternating", 2., 2.)
		hands.trigger("right", true)
		hands.trigger("left", true)
		for i in fps:
			motion.advance(1.0 / fps)
		_check(shots.size() == 13, "Shot count at %d fps" % fps)
		for i in shots.size():
			_check(shots[i] == (&"void" if i % 2 == 0 else &"witchfire"), "Launch order at %d fps" % fps)
	_reset("synchronized", 2., .5)
	hands.trigger("left", true)
	hands.trigger("right", true)
	motion.advance(1.)
	_check(shots.count(&"witchfire") == 6 and shots.count(&"void") == 2, "Synchronized rates became linked")

func _interruptions() -> void:
	_reset("synchronized", .5, 2.)
	_tap("right")
	_charge(true)
	hands.trigger("left", true)
	hands.trigger("right", false)
	motion.advance(.415)
	_check(shots.is_empty() and motion.held("both") and is_equal_approx(motion.power("both"), .5), "C timing")
	_charge(false)
	motion.advance(.115)
	_check(shots == [&"combined"], "C did not replace pending tap")
	_reset("alternating")
	_tap("left")
	_tap("right")
	hands.equip("right", 1)
	motion.advance(.5)
	_check(shots == [&"witchfire"], "Switch left a pending shot or cancelled the other")
	_reset("synchronized")
	_tap("left")
	game.request(&"settings")
	motion.advance(.5)
	game.request(&"settings")
	_check(shots.is_empty() and not motion.active("left"), "Menu did not cancel pending shot")

func _run() -> void:
	game = SCENE.instantiate()
	hands = game.get_node("Stage/Atelier")
	var book := Loadout.new()
	book.starting_spell = "undertow" # A preview fallback cannot equip a missing spell.
	book.spells.assign([QUICK, preload("res://data/abilities/AB_Rimebind.tres"),
		preload("res://data/abilities/AB_ChargedCast.tres"), preload("res://data/abilities/AB_Sustained.tres")])
	hands.spell_library = book
	root.add_child(game)
	current_scene = game
	hands.set_physics_process(false)
	motion = hands.playback
	game.player.awakened.disconnect(game._start)
	game.player.launch.connect(func(id, _pos, _aim, _power): shots.append(id))
	hands.preview_grasp()
	_check(motion.active("right") == "undertow" and hands.KINDS.size() == 4 and book.spells.size() == 4
		and hands.left_spell == "cast" and hands.right_spell == "cast",
		"Missing preview fallback or modified loadout")
	_timing()
	_speeds()
	_interruptions()
	_frame_rates()
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Dual cast cadence. Errors ", errors)
	quit(1 if errors else 0)
