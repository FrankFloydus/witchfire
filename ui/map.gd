@tool
extends Control

## North is world -Z. The map stays fixed while the brass pointer rotates.
@export var bounds := Rect2i(-11, -20, 23, 23)
@export var floor_color := Color("#57453b")
@export var wall_color := Color("#e0b778")
@export var grid_color := Color("#9f805323")

var seen: Dictionary = {}
var cell: float
var origin: Vector2

func _ready() -> void:
	_layout()
	resized.connect(_layout)

func _layout() -> void:
	cell = minf(size.x / bounds.size.x, size.y / bounds.size.y)
	origin = (size - Vector2(bounds.size) * cell) * 0.5 - Vector2(bounds.position) * cell
	queue_redraw()

func _center(tile: Vector2i) -> Vector2:
	return origin + (Vector2(tile) + Vector2(0.5, 0.5)) * cell

func update_tiles(discovered: Array, current: Vector2i, gate: Vector2i, heading: float) -> void:
	var changed := seen.size() != discovered.size()
	if not changed:
		for tile in discovered:
			if not seen.has(tile):
				changed = true
				break
	if changed:
		seen.clear()
		for tile in discovered:
			seen[tile] = true
		queue_redraw()
	$Player.position = _center(current) - $Player.size * 0.5
	$Player.rotation = -heading
	$Gate.visible = seen.has(gate)
	if $Gate.visible:
		$Gate.position = _center(gate) - $Gate.size * 0.5

func _draw() -> void:
	if cell <= 0.0:
		return
	var corner := origin + Vector2(bounds.position) * cell
	var rect_size := Vector2(bounds.size) * cell
	for x in range(bounds.size.x + 1):
		var top := corner + Vector2(x * cell, 0)
		draw_line(top, top + Vector2(0, rect_size.y), grid_color)
	for y in range(bounds.size.y + 1):
		var left := corner + Vector2(0, y * cell)
		draw_line(left, left + Vector2(rect_size.x, 0), grid_color)
	var half := cell * 0.5
	for tile: Vector2i in seen:
		draw_rect(Rect2(_center(tile) - Vector2.ONE * half, Vector2.ONE * (cell + 0.4)), floor_color)
	for tile: Vector2i in seen:
		for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not seen.has(tile + dir):
				var mid := _center(tile) + Vector2(dir) * half
				var tangent := Vector2(-dir.y, dir.x) * half
				draw_line(mid - tangent, mid + tangent, wall_color, 1.15, true)
