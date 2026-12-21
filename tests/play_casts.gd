extends SceneTree
## Run at --fixed-fps 60 with -- --test-no-mouse-capture.

var game
var trial
var hero
var sprites
var shots: Array[StringName] = []
var powers: Array[float] = []
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)


func _both(pressed: bool) -> void:
	hero.trigger(1, pressed)
	hero.trigger(2, pressed)


func _rest() -> void:
	_check(sprites.clip == &"Witchfire" and sprites.frame == 0, "Rest pose")
	_check(not trial.arm.fire.visible, "Fire out at rest")


func _partial_release(ticks: int) -> void:
	var before := shots.size()
	_both(true)
	await _frames(ticks)
	var power := maxf(0.09, hero.charge)
	var frame: int = sprites.frame
	var tips: PackedVector2Array = sprites.fingertips()
	_both(false)
	_check(sprites.frame == frame and sprites.fingertips() == tips, "Jump on early release")
	var largest := 0.0
	for tick in 3:
		await process_frame
		var next: PackedVector2Array = sprites.fingertips()
		for i in tips.size():
			largest = maxf(largest, tips[i].distance_to(next[i]))
		tips = next
	print("Early release from frame ", frame, ". Largest tip step ", largest)
	_check(largest < 80.0, "Skipped the approach to Channel")
	await _frames(3)
	_check(shots.size() == before, "Partial release fired before its marker")
	await process_frame
	_check(sprites.frame == 47, "Missed the opening pose at launch")
	_check(shots.size() == before + 1 and shots.back() == &"combined", "Partial release timing")
	_check(is_equal_approx(powers.back(), power), "Partial release changed power")
	await _frames(23)
	_check(shots.size() == before + 1, "Duplicate partial release")
	_rest()


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-no-mouse-capture"):
		quit(2)
		return
	game = load("res://lab/hand_rig/casts/rig_play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	trial = game.get_node("CastTrial")
	hero = game.player
	sprites = trial.arm.sprites
	# Keep enemies still. The normal cast, orb and projectile signals remain wired.
	hero.awakened.disconnect(game._start)
	hero.launch.connect(func(kind, _origin, _aim, power):
		shots.append(kind)
		powers.append(power))
	await _frames(5)
	_check(trial.arm.get_parent() == hero.hands.left.get_node("Wrist"), "Wrist parent")
	_check(trial.arm.transform == Transform2D.IDENTITY, "Wrist registration")
	_check(trial.arm.light_source == hero.hands.ink[0], "Room lighting source")
	_check(trial.arm.visible and not trial.paint.visible and not trial.hint.visible, "Initial view")
	_check(hero.hands.right.get_node("Wrist/Paint").visible, "Original right hand")
	_rest()

	var retro: bool = game.display.retro
	_key(KEY_V)
	await _frames(2)
	_check(game.display.retro != retro, "Game still owns Retro")
	var expected := CanvasItem.TEXTURE_FILTER_LINEAR if retro else CanvasItem.TEXTURE_FILTER_NEAREST
	_check(sprites.texture_filter == expected, "Sprite filter follows Retro")
	_key(KEY_V)
	_key(KEY_E)
	_check(not sprites.equipped and not sprites.get_node("Emerald").visible, "Emerald removed")
	_key(KEY_E)
	_check(sprites.equipped and sprites.get_node("Emerald").visible, "Emerald restored")

	hero.trigger(2, true)
	hero.trigger(2, false)
	trial.player.seek(0.06, true, true)
	_check(sprites.frame == 3, "Immediate mixer seek")
	var point: Vector2 = hero.hands.get_launch_position(&"witchfire")
	_key(KEY_K)
	_check(not trial.arm.visible and trial.paint.visible, "Original painting")
	trial.player.seek(0.02, true, true)
	_key(KEY_K)
	_check(sprites.frame == 1 and trial.arm.visible and not trial.paint.visible, "Rewind while hidden")
	trial.player.seek(0.06, true, true)
	_check(point.is_equal_approx(hero.hands.get_launch_position(&"witchfire")), "Launch moved")
	await _frames(5)
	_check(trial.arm.fire.visible and sprites.frame > 3, "Tap opens the hand")
	await _frames(18)
	_check(shots == [&"witchfire"], "Single tap launch count")
	_rest()

	_both(true)
	await _frames(15)
	_check(sprites.clip == &"Charged" and sprites.frame > 0, "Charge")
	var frozen: int = sprites.frame
	paused = true
	await _frames(5)
	_check(sprites.frame == frozen, "Paused charge moved")
	paused = false
	await _frames(46)
	var held: int = sprites.frame
	_check(held in [41, 42] and hero.charge >= 0.99, "Held charge pose")
	var fire: ShaderMaterial = trial.arm.fire.material
	var clock: float = fire.get_shader_parameter(&"clock")
	await _frames(5)
	_check(sprites.frame == held and shots.size() == 1, "Held charge fired or wrapped")
	_check(fire.get_shader_parameter(&"clock") > clock, "Held fire stopped")
	_check(fire.get_shader_parameter(&"clock") == trial.ink.get_shader_parameter(&"clock"), "Clock drift")
	_check(fire.get_shader_parameter(&"heat") == trial.ink.get_shader_parameter(&"heat"), "Heat drift")
	_both(false)
	await _frames(5)
	_check(sprites.clip == &"Charged" and sprites.frame > held, "Release offset")
	await _frames(25)
	_check(shots == [&"witchfire", &"combined"] and powers.back() >= 0.99, "Single full release")
	_rest()

	hero.trigger(2, true)
	await _frames(42)
	hero.trigger(2, false)
	await _frames(23)
	_check(shots.count(&"witchfire") == 4, "Held cast cadence")
	_rest()
	_both(true)
	await _frames(7)
	_key(KEY_R)
	_check(paused and game.panel, "Retro settings pause")
	_rest()
	_key(KEY_R)
	await _frames(25)
	_check(shots.size() == 5, "Cancelled charge fired")
	await _partial_release(2)
	await _partial_release(7)
	_check(not trial.hint.visible, "Comparison hint did not clear")
	hero.trigger(1, true)
	hero.trigger(1, false)
	await _frames(10)
	_check(shots.size() == 8 and shots.back() == &"void", "Independent right-hand launch")
	_rest()
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")
	game.queue_free()
	# Headless fixed-rate frames run faster than the real-time audio mixer.
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Playable cast trial. Launches ", shots, ". Errors ", errors)
	quit(1 if errors else 0)
