extends SceneTree
## Verify the serialized payload pairs and edit only local copies during this test.
const Calculator := preload("res://framework/combat/damage/damage_calculator.gd")
var errors := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _pair(left: Resource, right: Resource, speed: float) -> void:
	_check(left.defaults == right.defaults and not left.defaults.is_built_in(), "Missing shared defaults")
	_check(left.id != right.id and left.projectile != right.projectile and left.impact != right.impact,
		"Wrist payloads lost their own identity or scenes")
	for bolt in [left, right]:
		_check(bolt.speed == speed and bolt.reach == 26. and bolt.damage == 1 and not bolt.charge,
			"Flat delivery changed for " + String(bolt.id))

func _charge(orb: Resource, wave: Resource) -> void:
	_check(orb.damage == 4 and orb.speed == 25. and orb.reach == 26., "Combined delivery")
	_check(wave.damage == 2 and wave.speed == 29. and wave.reach == 18., "Wave delivery")
	for i in range(-1, 1002):
		var power := i / 1000.
		var stepped := 4 if i >= 995 else (2 if i >= 540 else 1)
		var linear := roundi(lerpf(2., 5., clampf(power, 0., 1.)))
		_check(Calculator.projectile(orb, power) == stepped, "Combined at %s" % power)
		_check(Calculator.projectile(wave, power) == linear, "Wave at %s" % power)
	# Attach a different response without changing the payload ID or the source profile.
	var copy := wave.duplicate()
	copy.charge = orb.charge.duplicate()
	copy.charge.half_power = .3
	copy.charge.half_damage = 6
	copy.charge.full_power = .8
	copy.damage = 9
	_check(Calculator.projectile(copy, .299) == 1 and Calculator.projectile(copy, .3) == 6
		and Calculator.projectile(copy, .8) == 9 and Calculator.projectile(orb, .3) == 1,
		"Charge must follow the assigned profile")

func _flight(book) -> void:
	var left = book._book.rime_left.duplicate()
	var right = book._book.rime_right.duplicate()
	var shared = left.defaults.duplicate()
	left.defaults = shared
	right.defaults = shared
	book._book[left.id] = left
	book._book[right.id] = right
	shared.speed = 21.
	shared.reach = 20.
	shared.damage = 3
	left.damage_override = 7
	right.speed_override = 32.
	right.reach_override = 14.
	for bolt in [left, right]:
		book._spawn(bolt.id, Vector3.ZERO, Vector3.FORWARD, .7, Vector3.ZERO, "", -1, {})
	shared.damage = 5
	shared.speed = 11.
	shared.reach = 17.
	left.damage_override = 0
	right.speed_override = 0.
	right.reach_override = 0.
	var a = book._flights[0]
	var b = book._flights[1]
	_check(a.damage == 7 and a.velocity.length() == 21. and a.remaining == 20., "Left flight snapshot")
	_check(b.damage == 3 and b.velocity.length() == 32. and b.remaining == 14., "Right flight snapshot")
	_check(left.damage == 5 and right.speed == 11. and right.reach == 17., "Clearing overrides")

func _wave_fade(book) -> void:
	var wave = book._book.pressure_wave.duplicate()
	book._book[wave.id] = wave
	for reach in [9., 18., 36.]:
		wave.reach = reach
		book._spawn(wave.id, Vector3.ZERO, Vector3.FORWARD, .5, Vector3.ZERO, "", -1, {})
		var flight = book._flights.back()
		wave.reach = 24.
		var front = flight.node
		var distance: float = reach * 11. / 12. # Midpoint of light fade.
		flight.sweep.contacts(front.get_world_3d().direct_space_state, front, Vector3.FORWARD * distance)
		var ink: ShaderMaterial = front.get_node("Crest").material_override
		_check(ink.get_shader_parameter(&"reach") == reach and ink.get_shader_parameter(&"travelled") == distance,
			"Wave paint lost the launch range or actual travel")
		var energy := (0.55 + 0.48 * .5 + 0.36 * exp(-distance)) * .5
		for light in ["Mint", "Violet"]:
			_check(is_equal_approx(front.get_node(light).light_energy, energy), "Wave light fade " + light)

func _run() -> void:
	var book = preload("res://game/abilities/shared/SCN_Spellbook.tscn").instantiate()
	root.add_child(book)
	await physics_frame
	var spells: Dictionary = book._book
	_pair(spells.rime_left, spells.rime_right, 19.)
	_pair(spells.witchfire, spells.void, 29.)
	_check(spells.enemy.speed == 5.45 and spells.enemy.reach == 26.
		and Calculator.projectile(spells.enemy, .5) == 12, "Hostile delivery")
	_charge(spells.combined, spells.pressure_wave)
	_flight(book)
	_wave_fade(book)
	book.queue_free()
	await process_frame
	print("Cast profile errors ", errors)
	quit(1 if errors else 0)
