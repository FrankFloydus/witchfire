extends SceneTree
## Saved catalogs, input slots and gesture timings from c90d2d9, before the ability move.
const PLAY := preload("res://data/catalogs/CAT_Play.tres")
const FULL := preload("res://tests/full_casts.tres")
const PAYLOADS := ["void", "witchfire", "combined", "enemy", "rime_left", "rime_right", "pressure_wave"]
const FULL_IDS := ["cast", "single", "invocation", "snap", "ward", "sustained", "grasp", "undertow", "rime", "charge"]
const NEW_TRIALS := ["double_crush", "stretch"]
# Slot order. Each row gives phase count, sample count, Impact and end in milliseconds.
const PAIRED := {
	"twin_push": [3, 24, 270, 590],
	"twin_charge": [4, 56, 1070, 1390],
	"grasp_push": [3, 56, 760, 1080],
	"seal_push": [3, 41, 642, 959],
	"level_push": [3, 27, 417, 925],
	"level_charge": [4, 59, 1217, 1725],
	"level_frost": [3, 27, 417, 925],
}
var motion := preload("res://game/characters/witch/atelier/wrist_motion.gd").new()
var errors := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1

func _ids(entries: Array) -> Array:
	return entries.map(func(entry): return String(entry.id) if entry else "")

func _ability(spell: Resource) -> void:
	_check(spell.resource_path.begins_with("res://data/abilities/AB_") and spell.effect_problem().is_empty(),
		"Ability resource for " + spell.id)
	if spell.id in NEW_TRIALS:
		var clip := motion._clip_for("both", spell)
		_check(clip != null and clip.marks.has("Thrust") and clip.marks.has("Impact")
			and clip.marks.Thrust < clip.marks.Impact, "Missing drive on " + spell.id)
	elif spell.id in PAIRED:
		var clip := motion._clip_for("both", spell)
		_check(clip != null and [spell.gesture.phases.size(), clip.frames.size(),
			roundi(clip.marks.get("Impact", -1.) * 1000.), roundi(clip.duration * 1000.)] == PAIRED[spell.id],
			"Paired phase data for " + spell.id)
	else:
		var source := {"rime": "cast", "quick_fist": "grasp"}
		_check(spell.gesture.clip == source.get(spell.id, spell.id), "Gesture source for " + spell.id)
		for side in (["both"] if spell.id == "charge" else ["left", "right"]):
			_check(motion._clip_for(side, spell) != null, "Invalid gesture for %s on %s" % [spell.id, side])
	var shots: Array = spell.emissions.filter(func(event): return event.action == "projectile")
	if spell.id in PAIRED or spell.id in NEW_TRIALS or spell.id == "charge":
		var payload := "combined" if spell.id == "charge" else "pressure_wave"
		_check(shots.size() == 1 and shots[0].payload_for("both") == payload, "Paired payload for " + spell.id)
	elif spell.id in ["cast", "single", "invocation", "snap", "rime", "quick_fist"]:
		var pair := ["rime_left", "rime_right"] if spell.id == "rime" else ["witchfire", "void"]
		_check(shots.size() == 1 and shots[0].payload_for("left") == pair[0] and shots[0].payload_for("right") == pair[1],
			"Wrist payloads for " + spell.id)

func _level(scene: PackedScene, training: bool) -> void:
	# Inspect the actual scene overrides without starting a game or rebinding input.
	var level := scene.instantiate()
	var atelier = level.get_node("Stage/Atelier")
	_check(atelier.spell_library == PLAY, "Unexpected catalog in " + scene.resource_path)
	_check(_ids(atelier.paired_slots) == (PAIRED.keys() + NEW_TRIALS if training else []), "Paired bindings in " + scene.resource_path)
	_check((atelier.wrist_trial != null) == training, "Wrist trial leaked across scenes")
	if training and atelier.wrist_trial:
		_check(atelier.wrist_trial.id == "alt_cast", "Unexpected wrist shortcut")
		for side in ["left", "right"]:
			var clip := motion._clip_for(side, atelier.wrist_trial)
			_check(clip != null and clip.marks.has("Cast") and clip.frames.all(func(frame):
				return frame.hands.size() == 1 and frame.hands[0].side == side), "Alt Cast wrist " + side)
	for slot in atelier.paired_slots:
		if slot:
			_ability(slot)
	var profiles: Array = level.get_node("Stage/Spells").spells
	_check(_ids(profiles) == PAYLOADS and profiles.all(func(p): return p.projectile != null and p.impact != null),
		"Spellbook references in " + scene.resource_path)
	level.free()

func _initialize() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(3)
		return
	_check(ResourceUID.id_to_text(ResourceLoader.get_resource_uid(PLAY.resource_path)) == "uid://yg1vroasioct",
		"Play catalog UID changed")
	_check(_ids(PLAY.spells) == ["cast", "rime", "quick_fist"] and _ids(FULL.spells) == FULL_IDS, "Catalog order")
	for library in [PLAY, FULL]:
		_check([library.starting_spell, library.combined, library.grip_preview] == ["cast", "charge", "undertow"],
			"Default bindings in " + library.resource_path)
		for spell in library.spells:
			if spell:
				_ability(spell)
	_level(preload("res://game/environments/catacombs/LVL_Main.tscn"), false)
	_level(preload("res://game/environments/training_ground/LVL_PracticeHall.tscn"), true)
	print("Ability migration errors ", errors)
	quit(1 if errors else 0)
