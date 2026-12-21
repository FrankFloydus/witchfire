extends RefCounted
const Loadout := preload("res://framework/abilities/casting/ability_loadout.gd")
const DEFAULT := preload("res://data/catalogs/CAT_Play.tres")
var loadout: Loadout
var entries: Dictionary[String, Resource] = {}
var issues := PackedStringArray()

func _init(source: Loadout = DEFAULT) -> void:
	loadout = source
	for spell in source.spells:
		if not spell or not spell.id.is_valid_identifier() or entries.has(spell.id):
			issues.append("Missing, invalid or duplicate spell in " + source.resource_path)
			continue
		if not spell.rules or not spell.gesture or not spell.presentation or spell.title.is_empty():
			issues.append("Incomplete cast definition " + spell.id)
			continue
		entries[spell.id] = spell

func get_spell(kind: String) -> Resource:
	return entries.get(kind)
