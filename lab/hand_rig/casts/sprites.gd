extends Node2D
## The host owns the wrist transform, timeline and spell effects.

const FPS := 50.0
const CELL := Vector2i(576, 576)
const WRIST := Vector2i(207, 331)
const RING_CELL := Vector2i(96, 96)
const DIGITS := [&"Index", &"Middle", &"Thumb", &"Ring", &"Pinky"]
const PAGES := [&"witchfire", &"charged_a", &"charged_b"]
const GRIDS := [Vector2i(4, 4), Vector2i(6, 5), Vector2i(6, 5)]
const WITCHFIRE_COUNT := 16
const CHARGED_PAGE := 30

@export var equipped := true:
	set(value):
		equipped = value
		if is_node_ready():
			$Emerald.visible = value
@export var hands: Array[Texture2D]
@export var rings: Array[Texture2D]
@export var anchors: Resource

var clip := &"Witchfire"
var frame := 0
var _page := -1
var _sample := 0
var _origins: PackedVector2Array
var _tips: PackedVector2Array


func _ready() -> void:
	_origins = anchors.get_meta(&"ring_origins")
	_tips = anchors.get_meta(&"fingertips")
	$Hand.position = -Vector2(WRIST)
	$Emerald.visible = equipped
	_display()


func seek(animation: StringName, t: float) -> void:
	match animation:
		&"Witchfire":
			frame = clampi(roundi(t * FPS), 0, WITCHFIRE_COUNT - 1)
			_sample = frame
		&"Charged":
			frame = clampi(roundi(t * FPS), 0, CHARGED_PAGE * 2 - 1)
			_sample = WITCHFIRE_COUNT + frame
		_:
			push_error("Unknown hand animation %s." % animation)
			return
	clip = animation
	if is_node_ready():
		_display()


## Projected nail tips in wrist space, ordered Index, Middle, Thumb, Ring, Pinky.
func fingertips() -> PackedVector2Array:
	var start := _sample * DIGITS.size()
	return _tips.slice(start, start + DIGITS.size())


func _display() -> void:
	var page := 0 if clip == &"Witchfire" else (1 if frame < CHARGED_PAGE else 2)
	if _page != page:
		_page = page
		var grid: Vector2i = GRIDS[page]
		for sprite: Sprite2D in [$Hand, $Emerald]:
			sprite.frame = 0
			sprite.hframes = grid.x
			sprite.vframes = grid.y
		$Hand.texture = hands[page]
		$Emerald.texture = rings[page]
	$Hand.frame = frame % CHARGED_PAGE
	$Emerald.frame = $Hand.frame
	$Emerald.position = _origins[_sample]
