extends Node2D
## One Rest painting. The parent owns time, the wrist and the live material.

const CLIPS := [&"RESET", &"subtle", &"expressive"]
@onready var player: AnimationPlayer = $Flex/AnimationPlayer
@onready var paint: Polygon2D = $Flex/Paint

func _ready() -> void:
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func bind_ink(ink: ShaderMaterial) -> void:
	# Pixel scale, lamps and all equipment stay registered on the same UVs.
	paint.material = ink

func show_at(mode: int, elapsed: float) -> void:
	var clip: StringName = CLIPS[mode]
	if player.assigned_animation != clip:
		player.play(clip, 0.0)
	player.seek(fposmod(elapsed, player.current_animation_length) if mode else 0., true, true)
