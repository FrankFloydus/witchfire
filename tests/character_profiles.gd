extends SceneTree
## Regression checks for actor tuning, per-spawn overrides and authored attack markers.
const WITCH := preload("res://game/characters/witch/SCN_Witch.tscn")
const WARDEN := preload("res://game/characters/enemies/warden/SCN_Warden.tscn")
const CANTOR := preload("res://game/characters/enemies/cantor/SCN_Cantor.tscn")

var errors := 0
var bolts := 0

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func _player() -> void:
	var actor = WITCH.instantiate()
	var offline = preload("res://game/characters/witch/witch.gd").new()
	_check(actor.profile == preload("res://data/characters/player/CHR_Witch.tres")
		and actor.profile.movement == preload("res://data/characters/movement/MOV_Witch.tres")
		and offline.profile == actor.profile, "Scene and offline animation exporter must share Witch tuning")
	_check(actor.max_hp == 100 and actor.walk_speed == 3.64 and actor.sprint_speed == 5.84
		and actor.walk_step == 1.4 and actor.sprint_step == 1.825 and actor.jump_height == 0.9
		and actor.gravity == 20.0 and actor.air_control == 13.0 and actor.bob == 0.039, "Witch defaults")
	var custom = actor.profile.duplicate()
	custom.movement = custom.movement.duplicate()
	custom.movement.walk_speed = 2.0
	custom.max_hp = 25
	actor.sensitivity = 0.01
	actor.profile = custom
	root.add_child(actor)
	_check(actor.walk_speed == 2.0 and actor.hp == 25 and actor.sensitivity == 0.01, "Witch overrides")
	actor.walk_speed = 5.0
	_check(offline.walk_speed == 3.64 and custom.movement.walk_speed == 2.0, "Witch tuning leaked")
	offline.free()
	actor.free()

func _enemy(scene: PackedScene, ranged: bool) -> void:
	var actor = scene.instantiate()
	var peer = scene.instantiate()
	var label: String = actor.name
	if ranged:
		_check(actor.profile == preload("res://data/characters/enemies/ENM_Cantor.tres")
			and actor.profile.pursuit == preload("res://data/characters/enemies/ai_profiles/AI_Cantor.tres")
			and actor.profile.attack == preload("res://data/characters/attacks/ATK_Cantor.tres"), "Cantor references")
		_check(actor.max_hp == 3 and actor.speed == 1.24 and actor.stand_off == 7.2
			and actor.attack_range == 10.7 and actor.initial_delay == 1.52 and actor.cooldown == 2.31,
			"Cantor defaults")
	else:
		_check(actor.profile == preload("res://data/characters/enemies/ENM_Warden.tres")
			and actor.profile.pursuit == preload("res://data/characters/enemies/ai_profiles/AI_Warden.tres")
			and actor.profile.attack == preload("res://data/characters/attacks/ATK_Warden.tres"), "Warden references")
		_check(actor.max_hp == 4 and actor.speed == 1.95 and actor.stand_off == 1.89
			and actor.attack_range == 1.98 and actor.initial_delay == 0.0 and actor.cooldown == 1.16
			and actor.melee_reach == 2.33 and actor.melee_damage == 16, "Warden defaults")
	_check(actor.ranged == ranged and actor.follow_attack_marker and actor.interrupt_threshold == 2
		and actor.awareness == 12.5 and actor.sight_margin == 2.5 and actor.abandon_margin == 6.5
		and actor.arrival_radius == 0.15, label + " shared defaults")
	actor.max_hp = 6
	actor.initial_delay = 0.0
	root.add_child(actor)
	_check(actor.hp == 6 and peer.max_hp == peer.profile.max_hp and peer.max_hp < 6
		and peer.initial_delay == (1.52 if ranged else 0.0), label + " local override leaked")
	actor._windup = true
	actor.take_hit(1, actor._chest.global_position)
	_check(actor.winding_up, label + " weak damage cancelled windup")
	actor.take_hit(2, actor._chest.global_position)
	_check(not actor.winding_up and actor.hp == 3, label + " interruption at threshold")
	var custom = peer.profile.duplicate()
	custom.interrupt_threshold = 1
	custom.pursuit = custom.pursuit.duplicate()
	custom.pursuit.speed = 3.0
	custom.attack = custom.attack.duplicate()
	custom.attack.cooldown = 4.0
	peer.profile = custom
	root.add_child(peer)
	peer._windup = true
	peer.take_hit(1, peer._chest.global_position)
	_check(not peer.winding_up and peer.speed == 3.0 and peer.cooldown == 4.0
		and actor.interrupt_threshold == 2 and actor.speed != peer.speed and actor.cooldown != peer.cooldown,
		label + " custom pursuit, attack and interrupt threshold")
	actor.free()
	peer.free()

func _contact(scene: PackedScene, ranged: bool) -> void:
	var player = WITCH.instantiate()
	root.add_child(player)
	var actor = scene.instantiate()
	actor.position.z = 1.8
	actor.initial_delay = 0.0
	actor.active = true
	actor.shoot.connect(func(_at, _direction): bolts += 1)
	root.add_child(actor)
	actor._physics_process(1.0 / 60.0)
	var time := 0.94 if ranged else 0.66
	_check(actor.winding_up and is_equal_approx(actor._marker_time, time), actor.name + " marker time")
	actor._anim.advance(time - 0.001)
	_check(player.hp == 100 and bolts == 0, actor.name + " early attack")
	actor._anim.advance(0.002)
	_check(not actor.winding_up and actor._wait == actor.cooldown
		and player.hp == (100 if ranged else 84) and bolts == (1 if ranged else 0), actor.name + " contact")
	actor.free()
	player.free()

func _run() -> void:
	_player()
	_enemy(WARDEN, false)
	_enemy(CANTOR, true)
	await physics_frame
	_contact(WARDEN, false)
	_contact(CANTOR, true)
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	print("Character profile errors ", errors)
	quit(1 if errors else 0)
