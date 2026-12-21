extends SceneTree
## Check the serialized Rimebind chain without starting combat or entering either level.
const RIME := preload("res://data/abilities/AB_Rimebind.tres")
const RIME_UID := "uid://btim0mjum747e"
const APPLY := preload("res://data/combat/effects/EFF_ApplyFrozen.tres")
const FROZEN := preload("res://data/combat/statuses/STS_Frozen.tres")
const LEFT := preload("res://data/delivery/projectiles/PRJ_Rimebind_L.tres")
const RIGHT := preload("res://data/delivery/projectiles/PRJ_Rimebind_R.tres")
var errors := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _library(library: Resource) -> void:
	_check(library.spells.count(RIME) == 1, "Rimebind missing or duplicated in " + library.resource_path)
	# A valid UID can hide a stale path on a machine that has already imported the project.
	for dependency in ResourceLoader.get_dependencies(library.resource_path):
		var parts := dependency.split("::")
		if parts[-1] == RIME.resource_path:
			_check(parts.size() == 1 or parts[0] == RIME_UID, "Wrong Rimebind UID in " + library.resource_path)
			return
	_check(false, "Missing serialized Rimebind path in " + library.resource_path)

func _projectile(profile: Resource, side: String, bolt: PackedScene, impact: PackedScene) -> void:
	_check(profile.id == StringName("rime_" + side) and RIME.emissions.size() == 1
		and RIME.emissions[0].payload_for(side) == profile.id,
		"Mismatched emission for " + side)
	_check(profile.damage == 1 and profile.speed == 19. and profile.reach == 26.
		and profile.impact_offset == .027 and profile.impact_duration == 1.15, "Payload values for " + side)
	_check(profile.projectile == bolt and profile.impact == impact, "Visual references for " + side)
	for scene in [bolt, impact]:
		var visual = scene.instantiate()
		_check(visual.right == (side == "right"), "Wrong wrist in " + scene.resource_path)
		visual.free()

func _level(scene: PackedScene, training: bool) -> void:
	var level := scene.instantiate()
	var atelier = level.get_node("Stage/Atelier")
	_library(atelier.spell_library)
	var profiles: Array = level.get_node("Stage/Spells").spells
	for profile in [LEFT, RIGHT]:
		var matching := profiles.filter(func(entry): return entry and entry.id == profile.id)
		_check(matching == [profile], "Spellbook binding for %s in %s" % [profile.id, scene.resource_path])
	if training:
		var slots: Array = atelier.paired_slots
		_check(slots.size() >= 7 and slots[6].id == "level_frost" and slots[6].on_hit.has(APPLY),
			"Training slot 7 must share Apply Frozen with Rimebind")
	level.free()

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_check(RIME.id == "rime" and ResourceUID.id_to_text(ResourceLoader.get_resource_uid(RIME.resource_path)) == RIME_UID,
		"Rimebind ID or UID changed")
	_check(RIME.on_hit.has(APPLY) and APPLY.status == FROZEN and FROZEN.id == &"frozen"
		and APPLY.duration_override == 0. and APPLY.duration == 2.4, "Shared Frozen definition and default")
	_projectile(LEFT, "left",
		preload("res://game/abilities/rimebind/projectile/VFX_Rimebind_Projectile_L.tscn"),
		preload("res://game/abilities/rimebind/impact/VFX_Rimebind_Impact_L.tscn"))
	_projectile(RIGHT, "right",
		preload("res://game/abilities/rimebind/projectile/VFX_Rimebind_Projectile_R.tscn"),
		preload("res://game/abilities/rimebind/impact/VFX_Rimebind_Impact_R.tscn"))
	_library(preload("res://tests/full_casts.tres"))
	_level(preload("res://game/environments/catacombs/LVL_Main.tscn"), false)
	_level(preload("res://game/environments/training_ground/LVL_PracticeHall.tscn"), true)
	print("Rimebind migration errors ", errors)
	quit(1 if errors else 0)
