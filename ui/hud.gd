extends CanvasLayer

signal requested(action: StringName)
signal adjusted(pixels: float, levels: float, dither: float)

@export var sight_color := Color("#eee6ce")
@export var target_color := Color("#ff845d")
@export var charged_color := Color("#ffe8ab")
@export var victory_text := "Beyond the gate"
@export var defeat_text := "Consumed by the crypt"

func _request(action: StringName) -> void:
	requested.emit(action)

func _adjust(pixels: float, levels: float, dither: float) -> void:
	adjusted.emit(pixels, levels, dither)

func update_state(hp: int, charge: float, awake: bool, target: bool, maximum: int = 100) -> void:
	var health := clampi(hp, 0, maximum)
	if $Play/Health/Blood.max_value != maximum or $Play/Health/Blood.value != health:
		$Play/Health/Blood.max_value = maximum
		$Play/Health/Blood.value = health
		$Play/Health/Count.text = str(health)
	$Play/Reticle/Sight.modulate = target_color if target else sight_color
	$Play/Reticle/Charge.value = clampf(charge, 0.0, 1.0)
	$Play/Reticle/Charge.modulate = charged_color
	$Play/Hints.visible = not awake

func set_options(low: bool, nearest: bool, retro: bool, panel: bool, map_open: bool) -> void:
	$Play/Header/Map.set_pressed_no_signal(map_open)
	$Play/Header/Textures.set_active(low)
	$Play/Header/Nearest.set_active(nearest)
	$Play/Header/Retro.set_pressed_no_signal(panel or retro)
	$Play/Settings/Power.set_pressed_no_signal(retro)
	$Play/Settings.visible = panel
	$Play/Map.visible = map_open

func set_aiming(captured: bool) -> void:
	$Play/Header.visible = not captured

func update_map(discovered: Array, current: Vector2i, exit: Vector2i, heading: float) -> void:
	$Play/Map/Tiles.update_tiles(discovered, current, exit, heading)

func show_result(won: bool, kills: int) -> void:
	$Play.hide()
	$Outcome/Center/Verdict.text = victory_text if won else defeat_text
	$Outcome/Center/Retry.text = "Replay" if won else "Try again"
	$Outcome/Center/Slain.text = "%d %s slain" % [kills, "enemy" if kills == 1 else "enemies"]
	$Outcome.show()

func clear_result() -> void:
	$Outcome.hide()
	$Play.show()
