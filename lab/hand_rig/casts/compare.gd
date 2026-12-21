extends "res://lab/painted_casts/compare.gd"
## Archived mesh bake. Only this subclass loads the offline study.
const LIGHT := preload("res://lab/hand_rig/materials/paint.tres")
@onready var sleeve := $Stage/Study/Left
@onready var sprites := $Stage/Study/Left/Casts

func _prepare_hand() -> void:
	for player in [original, trial]:
		player.set_key(LIGHT.get_shader_parameter("key"), LIGHT.get_shader_parameter("reach"),
				LIGHT.get_shader_parameter("radiance"))
	trial.wrist.get_node("Paint").hide()
	sleeve.reparent(trial.wrist, false)

func _equip(on: bool) -> void:
	sprites.equipped = on

func _overlay(t: float, retro: bool) -> void:
	sleeve.pose(&"Charged" if combined else &"Witchfire", t,
		float(trial.hands.ink[0].get_shader_parameter(&"heat")), t, retro)

func _step_frame(direction: int) -> void:
	seek(float(sprites.frame + direction) / sprites.FPS)

func _lighting() -> void:
	# The original bake has a fixed key.
	pass
