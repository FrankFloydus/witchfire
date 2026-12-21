extends "res://tests/grasp.gd"
## Use the same input harness as the right-hand trial. This check also follows
## both meshes, both light origins and the real stream through a live swap.
var samples := 0
var left_layers: Array
var right_layers: Array

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)

func _wait(count: int) -> void:
	for i in count:
		await create_timer(0.).timeout
		_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
		for layers in [left_layers, right_layers]:
			var visible := 0
			for layer in layers:
				visible += int(layer.is_visible_in_tree())
			_check(visible == 1, "Expected one painting per wrist")
		if grab.cels.is_visible_in_tree():
			var casting = hero.hands.left if game.left_grasp else hero.hands.right
			_check(grab.cels.get_parent() == casting.get_node("Wrist"), "Wrong fist")
			seen[grab.cels.frame] = true
		if hero.grip.emitting and game.flame.jet.visible:
			var source = hero.hands.right if game.left_grasp else hero.hands.left
			var release: Vector2 = source.get_node("Wrist/ReleasePoint").global_position
			var world: Vector3 = game.flame.jet.get_node("Stream").global_position
			var actual := root.get_camera_3d().unproject_position(world)
			_check(actual.distance_to(release) < .5, "Jet detached from the active hand")
			samples += 1

func _loadout(left: bool) -> void:
	_check(game.left_grasp == left, "Wrong spell assignment")
	_check(hero.grip == (game.right_grip if left else game.grip), "Wrong emitter")
	var s := -1. if left else 1.
	_check(hero._sorcery.position.x * s > 0. and hero._flame.position.x * s < 0., "Swapped light positions")
	_check(hero._sorcery.is_in_group("choir_dynamic") and hero._flame.is_in_group("choir_dynamic"), "Missing world lights")
	var tint: Vector3 = hero.hands.ink[1 if left else 0].get_shader_parameter("tint")
	_check(tint.y > tint.z, "Jet has wrong color")

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	game = preload("res://lab/fingers/grasp/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	grab = game.grasp
	var l = game.trial.left
	var r = game.trial.right
	left_layers = [l.paint, l.gait, l.channel, grab._left_cels, game.grip._push]
	right_layers = [r.paint, r.gait, r.channel, grab._right_cels, game.right_grip._push]
	hero.awakened.disconnect(game._start)
	game.spells.void_hit.connect(func(_victim): hits += 1)
	game.flame.scorched.connect(func(_victim, _at): burns += 1)
	game.change_value(&"fov_pull", 15.)
	warden = game.dungeon.get_node("Entrance/Warden")
	warden.hp = 80
	var floor_y: float = warden.position.y
	hero.look_at(warden.global_position)
	var original: Vector2 = hero.hands.right.get_node("Wrist/ReleasePoint").position
	await _wait(16)
	_loadout(false)
	# Swap through the actual button while there is no spell.
	var swap: Button = game.get_node("Crosshairs/Swap")
	_check(swap.is_visible_in_tree(), "Swap hidden in the header")
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.pressed = down
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = swap.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e, true)
	await _wait(2)
	_loadout(true)
	_check(not hero.awake, "Swap fired a cast")
	_key(KEY_C)
	_key(KEY_X)
	_check(game.choosing and game.left_grasp and not swap.visible, "Swapped from picker")
	_key(KEY_C)
	for is_left in [true, false]:
		_loadout(is_left)
		var fist := MOUSE_BUTTON_RIGHT if is_left else MOUSE_BUTTON_LEFT
		var fire := MOUSE_BUTTON_LEFT if is_left else MOUSE_BUTTON_RIGHT
		_mouse(fire, true)
		await _wait(22)
		_check(hero.grip.emitting and not grab.active, "Flame started fist")
		_mouse(fist, true)
		await _wait(32)
		_check(grab.captive.target == warden and hero.grip.emitting, "No simultaneous binding")
		_key(KEY_X)
		_loadout(not is_left)
		var hp: int = warden.hp
		await _wait(32)
		_check(hero._buttons == 0 and not grab.active and not hero.grip.active and not game.flame.jet.visible, "Residual input or effect")
		_check(warden.position.y == floor_y and warden.hp == hp and hits == 0, "Swap left victim in air or hurt it")
		_check(hero.hands.right.get_node("Wrist/ReleasePoint").position == original, "Right marker not restored")
		_mouse(fist, false)
		_mouse(fire, false)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _wait(33)
	game.request(&"settings")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _wait(16)
	_key(KEY_X)
	await _wait(23)
	_check(grab.rehearsing and not game.left_grasp and not grab.captive.target, "Unsafe preview swap")
	_key(KEY_X)
	game.request(&"settings")
	await _wait(12)
	_loadout(true)
	seen.clear()
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _wait(35)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _wait(38)
	_check(hits == 1 and burns > 0 and seen.size() == 4, "Expected four left poses and a single crush")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_check(game.right_grip.emitting, "Crush stopped the jet")
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _wait(25)
	_check(warden.hp == 80 - hits * grab.captive.damage - burns * game.flame.damage, "Damage mismatch")
	_check(samples > 75, "Too few active jet frames")
	print("Swap. Poses ", seen.size(), ", projected frames ", samples, ", hits ", hits, ", burns ", burns, ", errors ", errors)
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	quit(1 if errors else 0)
