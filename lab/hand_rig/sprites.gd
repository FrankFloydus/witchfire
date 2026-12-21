extends Node2D
## Standalone 2D clip. Both layers always use the same timeline and origin.
const FPS := 12
const COUNT := 36
@export var equipped := true:
	set(value):
		equipped = value
		if is_node_ready():
			$Emerald.visible = value
@export var autoplay := true
var elapsed := 0.0

func _ready() -> void:
	$Emerald.visible = equipped
	set_process(autoplay)

func seek(seconds: float) -> void:
	elapsed = seconds
	var index := floori(elapsed * FPS + 0.0001) % COUNT
	$Hand.frame = index
	$Emerald.frame = index

func _process(delta: float) -> void:
	seek(elapsed + delta)

func _unhandled_key_input(event: InputEvent) -> void:
	if autoplay and event.is_action_pressed("ui_accept"):
		equipped = not equipped
