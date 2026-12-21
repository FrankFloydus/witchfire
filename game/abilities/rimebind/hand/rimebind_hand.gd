extends Node2D
## Cold powder gathers as the hand opens, then peels away from Push.
const HALO := preload("res://game/abilities/shared/hand_cast/TEX_HandCast_Halo.tres")
@export var right := false
var _gather := 0.0
var _after := 0.0

func clear() -> void:
	if visible:
		hide()
		$Inhale.stop()

func drive(anchor: Marker2D, elapsed: float, release: float) -> void:
	var remaining := release - elapsed
	if remaining < -.085:
		clear()
		return
	if not visible:
		show()
		if remaining > 0.0:
			$Inhale.play()
	_gather = clampf(elapsed / release, 0., 1.)
	_after = maxf(0., -remaining / .085)
	# The anchor already reflects the right wrist and follows hand tuning.
	global_transform = anchor.global_transform
	queue_redraw()

func _draw() -> void:
	var tint := Color("aeaeff") if right else Color("88ffde")
	var strength := smoothstep(.0, .74, _gather) * (1.0 - _after)
	var halo := 56. + 95. * _gather + 120. * _after
	draw_texture_rect(HALO, Rect2(-Vector2.ONE * halo, Vector2.ONE * halo * 2.),
			false, Color(tint, .59 * strength))
	for i in 16:
		var phase := clampf((_gather - .023 * i) * 1.32, 0., 1.)
		var angle := i * 2.4 + phase * .97
		var radius := 35. + (1. - phase) * (138. + 27. * (i % 3)) + 140. * _after
		var p := Vector2.from_angle(angle) * radius
		var size := (6. + i % 6) * maxf(.0, sin(phase * PI) + _after)
		if size > .1:
			draw_set_transform(p, angle + 1.16)
			_sliver(size, Color(tint.lerp(Color.WHITE, phase), strength))
	draw_set_transform(Vector2.ZERO, .65)
	var core := 15. + 64. * _gather
	draw_texture_rect(HALO, Rect2(-Vector2.ONE * core, Vector2.ONE * core * 2.),
			false, Color(.85, .97, 1., strength * .91))

func _sliver(size: float, color: Color) -> void:
	var tip := Vector2(0, -size)
	var heel := Vector2(-.04, .81) * size
	var ridge := Vector2(-.07, .19) * size
	draw_polygon(PackedVector2Array([tip, Vector2(-.29, .27) * size, heel, ridge]),
			PackedColorArray([Color(.87, 1., 1., color.a), color, Color(.14, .43, .73, color.a), color]))
	draw_polygon(PackedVector2Array([tip, ridge, heel, Vector2(.31, .06) * size]),
			PackedColorArray([color, Color(.95, 1., 1., color.a), color, Color(.19, .48, .85, color.a)]))
