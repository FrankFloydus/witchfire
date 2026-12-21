extends "res://tests/grasp_swap.gd"
## Same input, wrist and projection checks as Grasp, with release-driven timing.
var catches := 0
var impacts := 0
var misses := 0
var strain: AudioStreamPlayer
var bursts := 0
var last_burst: Node3D
var burst_tick := -1
var observed := 0

func _loadout(left: bool) -> void:
	# Unlike the original Grasp, Undertow assigns its colors by wrist.
	_check(game.left_grasp == left, "Wrong spell assignment")
	_check(hero.grip == (game.right_grip if left else game.grip), "Wrong emitter")
	var side := -1. if left else 1.
	_check(hero._sorcery.position.x * side > 0. and hero._flame.position.x * side < 0., "Swapped light positions")
	_check(hero._sorcery.is_in_group("choir_dynamic") and hero._flame.is_in_group("choir_dynamic"), "Missing world lights")

func _ticks(count: int) -> void:
	# All marker checks use the physics clock even at 30 or 144 rendered fps.
	for i in count:
		await physics_frame
	_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "Pointer captured")

func _crushed(hit: bool) -> void:
	if hit:
		impacts += 1
	else:
		misses += 1

func _fist() -> bool:
	var cel: Sprite2D = grab.cels
	return cel.is_visible_in_tree() and cel.frame == 3 and cel.texture.resource_path == "res://lab/fingers/undertow/hand/palm.png"

func _held_power() -> float:
	var ink: ShaderMaterial = hero.hands.ink[0 if game.left_grasp else 1]
	var heat: float = ink.get_shader_parameter(&"heat")
	var power: float = grab.cels.material.get_shader_parameter(&"power")
	_check(power > .1 and power < .7 and is_equal_approx(heat, power), "Held glow lost wrist heat")
	_check(strain.playing, "Missing strain under sustained lift")
	return power

func _caught() -> void:
	catches += 1
	var gate: float = grab._clip.get_marker_time(&"Catch")
	_check(absf(grab.elapsed - gate) < grab.playback_speed / Engine.physics_ticks_per_second, "Wrong Catch tick")

func _spawned(effect: Node) -> void:
	if effect.scene_file_path == game.spells.shatter.resource_path:
		bursts += 1
		last_burst = effect
		burst_tick = Engine.get_physics_frames()

func _struck(victim: Node) -> void:
	hits += 1
	var gate: float = grab._clip.get_marker_time(&"Crush")
	var step: float = grab.playback_speed / Engine.physics_ticks_per_second
	_check(grab.elapsed >= gate and grab.elapsed - gate < step, "Wrong Crush tick")
	_check(_fist() and is_equal_approx(grab._player.current_animation_position, gate), "Missing first fist at death")
	_check(victim.hp == 0 and victim.is_queued_for_deletion(), "Execution left a survivor")
	_check(burst_tick == Engine.get_physics_frames(), "Death and burst on different physics ticks")
	var chest: Vector3 = victim.get_node("Chest").global_position
	_check(is_instance_valid(last_burst) and last_burst.global_position.distance_to(chest) < .001, "Burst missed lifted chest")
	var burst := last_burst
	# A slow frame can contain several more physics ticks before the first draw.
	await create_timer(0.).timeout
	var drops := burst.get_node_or_null("Core/Drops") as Sprite3D if is_instance_valid(burst) else null
	var painted := drops != null and drops.is_visible_in_tree() and drops.modulate.a > .5
	_check(_fist(), "Skipped the closed painting before first draw")
	_check(painted, "Burst absent at first draw")
	if _fist() and painted:
		observed += 1

func _cancellation() -> void:
	_mouse(GRAB, true)
	await _ticks(35)
	_check(grab.captive.target == warden and grab.holding, "No victim before swap")
	_key(KEY_X)
	_mouse(GRAB, false)
	_check(not grab.active and not grab.captive.target and is_zero_approx(warden.global_position.y), "Swap kept victim")
	_check(not strain.playing, "Swap left strain playing")
	_key(KEY_X)
	_mouse(GRAB, true)
	await _ticks(35)
	_mouse(GRAB, false)
	await _ticks(3)
	_check(grab.closing and grab.captive.target == warden, "No closing phase")
	_key(KEY_C)
	await _ticks(15)
	_check(paused and not grab.active and not grab.veil.visible, "Menu kept cast")
	_check(not strain.playing, "Menu left strain playing")
	_key(KEY_C)
	await _ticks(15)
	_check(warden.hp == 100 and not hits and not impacts, "Cancelled fist fired")

func _shortcut(code: Key) -> void:
	# R, Esc and M are physical key bindings.
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)

func _point(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = down
	root.push_input(event, true)

func _click(control: Control) -> void:
	for down in [true, false]:
		_point(control.get_global_rect().get_center(), down)

func _dropped() -> void:
	_check(not game.previewing and not grab.active and not strain.playing and hero._buttons == 0, "Cast latched in tuning")
	_check(not grab.veil.visible and not grab.captive.target and is_zero_approx(warden.global_position.y), "Tuning kept a victim")
	_check(warden.hp == 100 and not hits and not impacts and not misses, "Tuning fired")

func _live_panel() -> void:
	# A panel opened before Catch cannot pick a new victim behind the UI.
	_mouse(GRAB, true)
	await _ticks(3)
	_shortcut(KEY_R)
	_mouse(GRAB, false)
	await _ticks(35)
	_check(grab.rehearsing and not grab.captive.target, "Caught a new victim during tuning")
	_shortcut(KEY_R)
	_mouse(GRAB, true)
	await _ticks(35)
	var before := catches
	var phase: float = grab.elapsed
	_shortcut(KEY_R)
	_check(game.previewing and game.controls.visible and not paused, "No live tuning")
	_check(grab.holding and grab.elapsed == phase and grab.captive.target == warden, "R interrupted suspension")
	var slider: Slider = game.controls.fields.fov_pull
	var value := slider.value
	var start := slider.get_global_rect().get_center()
	_point(start, false)
	_point(start, true)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = root.get_visible_rect().get_center()
	drag.global_position = drag.position
	drag.relative = drag.position - start
	root.push_input(drag, true)
	_mouse(GRAB, false)
	_check(slider.value == 0., "Missing live slider drag")
	slider.value = value
	var position: Vector3 = hero.global_position
	Input.action_press("walk_up")
	await _ticks(6)
	Input.action_release("walk_up")
	_check(hero.global_position.distance_to(position) > .25, "Tuning blocked movement")
	Input.action_press("walk_down")
	await _ticks(6)
	Input.action_release("walk_down")
	_mouse(FIRE, true)
	_mouse(GRAB, true)
	await _ticks(93)
	_check(grab.holding and grab.elapsed != phase and not grab.rehearsing and strain.playing, "Frozen or replaced live hold")
	_check(grab.captive.target == warden and grab.veil.visible and catches == before, "Lost or repeated Catch")
	_check(not hero.grip.active and not game.flame.jet.visible and not burns, "Tuning fired jet")
	_shortcut(KEY_R)
	_dropped()
	_mouse(GRAB, false)
	_mouse(FIRE, false)
	# On the left wrist, dragging with LMB does not release a held RMB.
	_key(KEY_X)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _ticks(35)
	_shortcut(KEY_R)
	_click(slider)
	slider.value = value
	await _ticks(14)
	_shortcut(KEY_R)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _ticks(2)
	_check(grab.closing and grab.captive.target == warden, "Original press did not resume")
	_shortcut(KEY_ESCAPE)
	_dropped()
	# The jet is in range of open air only. Swap while both buttons are down.
	var reach: float = game.flame.reach
	game.flame.reach = 1.
	_mouse(GRAB, true)
	_mouse(FIRE, true)
	await _ticks(42)
	_check(hero.grip.emitting and grab.captive.target == warden, "No dual cast before R")
	_shortcut(KEY_R)
	_check(not hero.grip.active and not game.flame.jet.visible and grab.holding, "Dual cast isolation")
	_key(KEY_X)
	_shortcut(KEY_R)
	_mouse(GRAB, false)
	_mouse(FIRE, false)
	game.flame.reach = reach
	await _ticks(12)
	_dropped()

func _preview() -> void:
	await _live_panel()
	var preview: Button = game.controls.get_node("Tabs/Preview")
	for stop in ["Stop", "focus", "atlas"]:
		_mouse(GRAB, true)
		await _ticks(35)
		_shortcut(KEY_R)
		_mouse(GRAB, false)
		match stop:
			"Stop": _click(preview)
			"focus": game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"atlas": _shortcut(KEY_M)
		_dropped()
		if game.atlas:
			_shortcut(KEY_M)
		else:
			_mouse(FIRE, true)
			_check(not hero.grip.active, "Stop let a cast through the panel")
			_mouse(FIRE, false)
			_shortcut(KEY_R)
	var before := catches
	_shortcut(KEY_R)
	_click(preview)
	var cycles := 0
	var fists := 0
	var recover: float = grab._clip.get_marker_time(&"Recover")
	var returned := false
	for i in 280:
		var old: float = grab.elapsed
		var closed := _fist()
		await _ticks(1)
		if grab.elapsed < old:
			_check(returned and not grab._closed, "Preview skipped Turn on return or kept its closed state")
			returned = false
			cycles += 1
		if not closed and _fist():
			fists += 1
		if grab.elapsed >= recover and grab.cels.is_visible_in_tree():
			if grab.cels.texture.resource_path.ends_with("/turn.png"):
				returned = true
		_check(grab.rehearsing and not grab.captive.target and not grab.veil.visible, "Preview targeted an enemy")
		_check(not strain.playing, "Strain in preview")
	_check(cycles == 2 and fists == 2, "Expected one close per rehearsal")
	_check(catches == before and not hits and not impacts and not misses and warden.hp == 100, "Preview affected gameplay")
	_click(game.controls.get_node("Tabs/Close"))
	await _ticks(3)
	_dropped()

func _cover_and_repeat() -> void:
	var before := catches
	_mouse(GRAB, true)
	await _ticks(36)
	_check(grab.captive.target == warden, "Missing initial target")
	var wall := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	solid.shape = BoxShape3D.new()
	solid.shape.size = Vector3(3., 3., .15)
	wall.add_child(solid)
	wall.position = Vector3(0., 1.5, -1.)
	game.add_child(wall)
	await _ticks(18)
	_check(not grab.captive.target and not grab.veil.visible and is_zero_approx(warden.global_position.y), "Held through wall")
	# Repress during closing. The next Catch sees the wall, then the wall moves away.
	_mouse(GRAB, false)
	await _ticks(2)
	_mouse(GRAB, true)
	await _ticks(50)
	_check(grab.active and misses == 1 and not grab.captive.target, "Repeat cast through cover")
	wall.queue_free()
	await _ticks(36)
	_check(grab.holding and not grab.captive.target and catches == before + 1, "Late lock after miss")
	_mouse(GRAB, false)
	await _ticks(2)
	_mouse(GRAB, true)
	await _ticks(70)
	_check(grab.captive.target == warden and catches == before + 2, "Fresh press lost during return")
	_check(misses == 2 and not impacts and warden.hp == 100, "Miss credited an impact")
	_key(KEY_C)
	_mouse(GRAB, false)
	_key(KEY_C)
	await _ticks(3)

func _held_cast() -> void:
	var before := catches
	_mouse(GRAB, true)
	await _ticks(32)
	var wraps := 0
	var low := INF
	var high := 0.
	var dim := INF
	var bright := 0.
	for i in 262:
		var old: float = grab.elapsed
		await _ticks(1)
		if grab.elapsed < old:
			wraps += 1
		_check(grab.holding and grab.captive.target == warden and grab.veil.visible, "Lost sustained binding")
		_check(is_equal_approx(warden.global_position.y, grab.captive.lift_height), "Victim dropped at loop seam")
		_check(warden.hp == 100 and not _fist() and not impacts, "Fist closed while held")
		var pressure: float = grab.veil.get_node("Lower").material_override.get_shader_parameter(&"lift")
		low = minf(low, pressure)
		high = maxf(high, pressure)
		var power := _held_power()
		dim = minf(dim, power)
		bright = maxf(bright, power)
	_check(wraps >= 3 and catches == before + 1 and high - low > .06, "Loop, Catch count or veil motion")
	_check(bright - dim > .05, "Held glow froze")
	var wrist: Node2D = grab.cels.get_parent()
	var pose := wrist.transform
	_mouse(GRAB, false)
	var delay: float = grab._clip.get_marker_time(&"Crush") - grab._clip.get_marker_time(&"Release")
	for i in ceili(60. * delay) - 1:
		await _ticks(1)
		if i == 0:
			_check(wrist.position.distance_to(pose.origin) < 6., "Wrist jumped on release")
			_check(wrist.scale.distance_to(pose.get_scale()) < .012, "Scale jumped on release")
		_check(grab.closing and not _fist() and not game.kills, "Premature fist or death")
	await _ticks(1)
	_check(hits == 1 and impacts == 1 and game.kills == 1, "Missing impact on first fist frame")
	_check(not strain.playing, "Crush left strain playing")
	await _ticks(42)
	_check(not grab.active and not is_instance_valid(warden) and hits == 1, "Repeated execution")

func _tap_and_flame() -> void:
	_key(KEY_X)
	_loadout(true)
	var cantor = game.dungeon.get_node("Entrance/Cantor")
	cantor.hp = 100
	cantor.global_position = Vector3(0, 0, -4.)
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _ticks(28)
	await _wait(3)
	await physics_frame
	_check(not grab.active and hero.grip.emitting and burns > 0, "Held flame alone")
	var burned := burns
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _ticks(2)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	var duration: float = grab._clip.get_marker_time(&"Hold") + grab._clip.get_marker_time(&"Crush") - grab._clip.get_marker_time(&"Release")
	await _ticks(ceili(duration * 60.) - 3)
	_check(grab.closing and grab.captive.target == cantor and hits == 1, "Tap missed lift or fired early")
	await _ticks(1)
	_check(hits == 2 and impacts == 2 and game.kills == 2 and burns > burned, "Tap missed first close")
	_check(hero.grip.emitting and game.flame.jet.visible, "Tap stopped independent flame")
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _ticks(42)
	# Another spell can kill the lifted target. Do not select or credit a second victim.
	var other = get_first_node_in_group(&"enemies")
	other.global_position = Vector3(0, 0, -4.)
	other.hp = 1
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _ticks(36)
	_check(grab.captive.target == other, "Missing capture before external death")
	var initial := _held_power()
	await _ticks(35)
	_check(absf(_held_power() - initial) > .02, "Left glow froze")
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _ticks(27)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_check(grab.holding and not grab.captive.target and not grab.veil.visible, "Orphan victim or veil")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _ticks(40)
	_check(game.kills == 3 and hits == 2 and not grab.active, "Extra death or credit")

func _timing(left: bool, speed: float, down_ticks: int) -> void:
	if game.left_grasp != left:
		_key(KEY_X)
	_loadout(left)
	grab.playback_speed = speed
	var enemy = get_first_node_in_group(&"enemies")
	enemy.global_position = Vector3(0, 0, -4.)
	enemy.hp = 100
	var old_hits := hits
	var old_bursts := bursts
	var old_kills: int = game.kills
	var button := MOUSE_BUTTON_RIGHT if left else MOUSE_BUTTON_LEFT
	var clip: Animation = grab._clip
	var step := speed / Engine.physics_ticks_per_second
	var remaining := maxf(0., clip.get_marker_time(&"Hold") - down_ticks * step)
	var close := clip.get_marker_time(&"Crush") - clip.get_marker_time(&"Release")
	var ticks := ceili((remaining + close - .000001) / step)
	_mouse(button, true)
	await _ticks(down_ticks)
	_mouse(button, false)
	for i in ticks:
		_check(is_instance_valid(enemy) and enemy.hp == 100 and enemy.is_visible_in_tree(), "Victim lost before Crush")
		_check(not _fist() and hits == old_hits and bursts == old_bursts, "Fist or explosion early")
		await _ticks(1)
	_check(_fist() and hits == old_hits + 1 and game.kills == old_kills + 1, "Missed first closed tick")
	await _ticks(ceili((clip.length - clip.get_marker_time(&"Crush")) / step) + 10)
	_check(not grab.active and not is_instance_valid(enemy), "Stale actor after recovery")
	_check(hits == old_hits + 1 and bursts == old_bursts + 1 and observed == hits, "Extra impact or missed draw")

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	game = load("res://lab/fingers/undertow/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	grab = game.grasp
	strain = grab.get_node("Strain")
	var l = game.trial.left
	var r = game.trial.right
	left_layers = [l.paint, l.gait, l.channel, grab._left_cels, game.grip._push]
	right_layers = [r.paint, r.gait, r.channel, grab._right_cels, game.right_grip._push]
	hero.awakened.disconnect(game._start)
	grab.caught.connect(_caught)
	grab.crushed.connect(_crushed)
	game.spells.child_entered_tree.connect(_spawned)
	game.spells.void_hit.connect(_struck)
	game.flame.scorched.connect(func(_victim, _at): burns += 1)
	warden = game.dungeon.get_node("Entrance/Warden")
	warden.global_position = Vector3(0, 0, -4.)
	warden.max_hp = 100
	warden.hp = warden.max_hp
	await _wait(12)
	await physics_frame
	_loadout(false)
	await _cancellation()
	await _preview()
	await _cover_and_repeat()
	await _held_cast()
	await _tap_and_flame()
	for left in [false, true]:
		await _timing(left, .5, 1)
		await _timing(left, 1.6, 90)
		await _timing(left, 2., 245)
	print("Undertow. Catches ", catches, ", executions ", hits, ", burns ", burns, ", first frames ", observed, ". Errors ", errors)
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	quit(1 if errors else 0)
