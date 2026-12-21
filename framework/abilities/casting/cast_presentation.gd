extends Resource
const Blend := preload("res://framework/presentation/hand_effect_profile.gd")
const Origin := preload("res://framework/abilities/casting/cast_origin.gd")
@export var blend: Blend
## Optional live preparation node pair under Atelier/View, e.g. LeftRime and RightRime.
@export var preparation := ""
## A gather can build tension in the hands without drawing a central orb.
@export var show_orb := true
@export var orb_origin: Origin
@export var charge_sound := ""
@export var block_sound := ""
@export_group("Camera")
## A render-only response replaces the legacy eye kick. Reusable across spells.
@export_enum("legacy", "quick", "push", "charged") var motion_profile := "legacy"
## Optional marker where the drawn-back arms start driving towards the target.
@export var thrust_marker := ""
@export_enum("none", "charge", "grip") var lens := "none"
@export var lens_start := ""
@export var lens_full := ""
@export var lens_end := ""
@export_range(0., 3., .005) var kick := .145
@export_range(0., 3., .005) var power_kick := 0.
@export_range(0., 2., .01) var shock := .38
