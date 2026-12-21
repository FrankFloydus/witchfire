extends SceneTree
## Exercise real mouse events inside the viewport. No system pointer or profile.
const GRAB := MOUSE_BUTTON_LEFT
const FIRE := MOUSE_BUTTON_RIGHT

var game
var hero
var hand
var grab
var warden
var errors := 0
var hits := 0
var burns := 0
var releases := 0
var seen := {}

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, why: String) -> void:
	if not ok:
		if errors < 8:
			push_error(why)
		errors += 1

func _mouse(button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = root.get_visible_rect().get_center()
	event.global_position = event.position
	event.pressed = down
	root.push_input(event, true)

func _wait(count: int) -> void:
	for i in count:
		await create_timer(0.).timeout
		_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
		_check(not hero.hands.plasma.get_parent().visible, "Unexpected combined spell")
		var right = game.trial.right
		var layers := 0
		for pose in [right.paint, right.gait, right.channel, grab.cels]:
			layers += int(pose.is_visible_in_tree())
		_check(layers == 1, "Expected exactly one right hand")
		if grab.cels.is_visible_in_tree():
			seen[grab.cels.frame] = true

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	game = preload("res://lab/fingers/grasp/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	hand = hero.hands.right
	grab = game.grasp
	_check(game.sights.rewards.goal("F1").contains("Grasp"), "Wrong right-hand goal")
	hero.awakened.disconnect(game._start)
	hero.launch.connect(func(_spell, _pos, _dir, _power): releases += 1)
	game.spells.void_hit.connect(func(_victim): hits += 1)
	game.flame.scorched.connect(func(_victim, _at): burns += 1)
	warden = game.dungeon.get_node("Entrance/Warden")
	warden.hp = 80
	var floor_y: float = warden.position.y
	hero.look_at(warden.global_position)
	await _wait(20)
	_mouse(GRAB, true)
	await _wait(8)
	_check(grab.active and not grab.captive.target, "Premature lock")
	await _wait(22)
	_check(grab.captive.target == warden and grab.veil.visible and warden.position.y > floor_y + .1, "No lift")
	_mouse(GRAB, false)
	await _wait(17)
	_check(not grab.active and not grab.veil.visible and is_equal_approx(warden.position.y, floor_y), "No drop")
	_check(warden.hp == 80 and hits == 0, "Early release crushed")
	# Repress during the return, then hold through the next Catch.
	_mouse(GRAB, true)
	await _wait(30)
	_mouse(GRAB, false)
	await _wait(2)
	_mouse(GRAB, true)
	await _wait(38)
	_check(grab.captive.target == warden, "Fresh press lost while reopening")
	game._set_picker(true)
	await _wait(3)
	_check(paused and not grab.active and not grab.veil.visible and warden.position.y == floor_y, "Picker left a binding")
	_mouse(GRAB, false)
	game._set_picker(false)
	_mouse(GRAB, true)
	await _wait(28)
	game.request(&"settings")
	_mouse(GRAB, false)
	await _wait(116)
	_check(game.previewing and grab.rehearsing and not grab.captive.target, "No rehearsal")
	_check(warden.hp == 80 and hits == 0 and not grab.veil.visible and seen.size() == 4, "Rehearsal hurt or skipped")
	game.request(&"settings")
	await _wait(4)
	_check(not grab.active and not grab.cels.visible and hero._buttons == 0, "Rehearsal latched")
	var clip: Animation = hand.player.get_animation(grab.CLIP)
	var original := clip.get_marker_time(&"Crush")
	clip.remove_marker(&"Crush")
	clip.add_marker(&"Crush", 1.01)
	_mouse(GRAB, true)
	await _wait(58)
	_check(grab.captive.target == warden and warden.hp == 80, "Damage ignored moved Crush marker")
	await _wait(7)
	_check(hits == 1 and not grab.captive.target and warden.hp == 80 - grab.captive.damage, "Missing retimed Crush")
	await _wait(94)
	_check(hits == 1 and not grab.active and warden.position.y == floor_y, "Unexpected repeat")
	_mouse(GRAB, false)
	clip.remove_marker(&"Crush")
	clip.add_marker(&"Crush", original)
	for first in [GRAB, FIRE]:
		var second := FIRE if first == GRAB else GRAB
		var previous := hits
		var scorches := burns
		_mouse(first, true)
		await _wait(15)
		_mouse(second, true)
		await _wait(30)
		_check(grab.captive.target == warden and game.grip.emitting, "Both hands, first %d, held %d, active %s, elapsed %.3f, trigger %s" % [first, hero._buttons, grab.active, grab.elapsed, game.grip.emitting])
		await _wait(30)
		_check(hits == previous + 1 and burns > scorches and game.grip.emitting, "Lost concurrent hand")
		_mouse(GRAB, false)
		_mouse(FIRE, false)
		await _wait(26)
	_check(warden.hp == 80 - hits * grab.captive.damage - burns * game.flame.damage, "Damage accounting")
	_check(releases == 0, "Inherited Void released")
	warden.hp = 1
	_mouse(GRAB, true)
	await _wait(21)
	_mouse(FIRE, true)
	await _wait(25)
	_check(not grab.captive.target and not grab.veil.visible and game.kills == 1, "Orphan binding")
	_mouse(FIRE, false)
	await _wait(36)
	_mouse(GRAB, false)
	_check(hits == 3 and game.kills == 1 and not grab.active, "Second kill or false credit")
	print("Grasp. Poses ", seen.size(), ", hits ", hits, ", burns ", burns, ", errors ", errors)
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	quit(1 if errors else 0)
