extends Resource
## One event in gesture time. Payload IDs refer to the live Spellbook.
const Origin := preload("res://framework/abilities/casting/cast_origin.gd")
@export var marker := "Release"
@export_range(0., 10., .001, "suffix:s") var delay := 0.
@export_enum("projectile", "gather", "guard", "lower", "stream", "stop_stream", "catch", "crush", "flash") var action := "projectile"
@export var origin: Origin
@export var flash := true
@export_group("Projectile")
@export var payload: StringName
@export var right_payload: StringName
@export_range(0., 1., .01) var power := .33
@export var use_charge := false
@export_group("Grip")
@export var lethal := false
@export_group("Sound", "sound_")
## Player names under Witch/Audio. Right falls back to the main cue.
@export var sound_cue := ""
@export var sound_right := ""

func payload_for(side: String) -> StringName:
	return right_payload if side == "right" and right_payload != &"" else payload

func sound_for(side: String) -> String:
	return sound_right if side == "right" and not sound_right.is_empty() else sound_cue
