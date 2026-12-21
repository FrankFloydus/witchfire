extends Node2D
## Additive wisps in the same canvas as Paint. Anchor coordinates are in the
## original 1254 px painting, before mirror, stance, locomotion or spell motion.
const Blend := preload("res://framework/presentation/hand_effect_profile.gd")
const Data := preload("res://game/characters/witch/atelier/paint/pose_data.gd")
const ROOTS := {
	"rest": [Vector2(871,357), Vector2(944,505), Vector2(881,662)],
	"clasp": [Vector2(823,432), Vector2(882,552), Vector2(864,700)],
	"channel": [Vector2(783,300), Vector2(827,476), Vector2(868,680)],
	"push": [Vector2(642,254), Vector2(825,337), Vector2(914,731), Vector2(472,284), Vector2(297,447)],
	"grasp_reach": [Vector2(640,245), Vector2(816,340), Vector2(911,710), Vector2(457,302)],
	"grasp_curl": [Vector2(808,425), Vector2(849,511), Vector2(848,645)],
	"grasp_squeeze": [Vector2(758,520), Vector2(793,599), Vector2(799,690)],
	"grasp_crush": [Vector2(574,549), Vector2(687,589), Vector2(763,721)],
	"turn_edge": [Vector2(877,353), Vector2(927,415), Vector2(739,609)],
	"turn_palm": [Vector2(754,434), Vector2(850,451), Vector2(449,388), Vector2(899,536)],
	"palm_closing": [Vector2(582,493), Vector2(641,574), Vector2(595,473)],
	"palm_closed": [Vector2(621,590), Vector2(642,699), Vector2(523,603)],
	"snap_press": [Vector2(804,353), Vector2(871,592)],
	"snap_strike": [Vector2(856,335), Vector2(839,591)],
	"ward_seal": [Vector2(710,254), Vector2(590,413), Vector2(823,588)],
}

@export var fire: Texture2D
@export var halo: Texture2D
@export_range(1, 30) var fps := 15
var strength := 0.0
var flash := 0.0
var _mix: Blend
var _tint := Color.WHITE
var _tips := PackedVector2Array()
var _scale := 1.0
var _clock := 0.0
var _side := 1.0
var _ink: ShaderMaterial

func bind(sprite: Sprite2D, tint: Color, right: bool) -> void:
	_ink = sprite.material
	_tint = Color(tint.r * tint.r, tint.g * tint.g, tint.b * tint.b).lerp(tint, .36)
	_side = -1. if right else 1.
	_ink.set_shader_parameter(&"cast_tint", Vector3(tint.r, tint.g, tint.b))
	clear()

func clear() -> void:
	strength = 0.
	flash = 0.
	visible = false
	_ink.set_shader_parameter(&"cast_light", 0.)

func drive(sprite: Sprite2D, hand: Dictionary, blend: Blend, energy: float, dt: float) -> void:
	if blend:
		_mix = blend
	flash = move_toward(flash, 0., dt * 5.)
	strength = move_toward(strength, energy, dt * (8. if energy > strength else 5.))
	if not _mix or strength + flash < .001:
		if visible:
			clear()
		return
	visible = true
	_clock += dt
	_scale = sprite.transform.x.length()
	_tips.clear()
	var roots: Array = ROOTS[hand.pose]
	var rig: Dictionary = Data.JOINTS.get(hand.pose, {})
	var names := rig.keys()
	for i in roots.size():
		var p: Vector2 = roots[i]
		if i < names.size():
			var joint: String = names[i]
			var j: Array = rig[joint]
			if j[2] > 0.:
				var tip := Vector2(j[2], j[3])
				p = tip + (p - tip).rotated(_side * hand.bones.get(joint + "/Tip", 0.))
			var origin := Vector2(j[0], j[1])
			p = origin + (p - origin).rotated(_side * hand.bones.get(joint, 0.))
		if _side < 0:
			p.x = sprite.texture.get_width() - p.x
		_tips.append(sprite.transform * (sprite.offset + p))
	var pulse := .94 + .06 * sin(18. * _clock + _side)
	_ink.set_shader_parameter(&"cast_light", _mix.reflected_light * (strength * pulse + flash * .6))
	queue_redraw()

func _draw() -> void:
	if not visible or _tips.is_empty():
		return
	var t := _clock + _side * .33
	var cell := fire.get_size() / Vector2(4, 2)
	var hot := _tint.lerp(Color.WHITE, .52)
	var flare := flash * _mix.burst
	for i in _tips.size():
		var base := _tips[i]
		var power := strength * (.90 + .10 * sin(t * 15. + i * 2.4)) + flare * .65
		var size_px := _scale * (128. + 143. * power) * (1. if i == 0 else .78)
		var radius := size_px * .68
		draw_texture_rect(halo, Rect2(base - Vector2.ONE * radius, Vector2.ONE * radius * 2.), false,
				Color(_tint, .29 * power * _mix.bloom))
		if _mix.flames > 0.:
			var frame := posmod(floori(t * fps) + 3 * i, 8)
			var box := Vector2(.76, 1.) * size_px * sqrt(_mix.flames)
			var dest := Rect2(base - box * Vector2(.49, .92), box)
			var src := Rect2(Vector2(frame % 4, floorf(frame / 4.)) * cell, cell)
			draw_texture_rect_region(fire, dest, src, Color(_tint, minf(.92, power * _mix.flames)))
		if flare > 0.:
			draw_texture_rect(halo, Rect2(base - Vector2.ONE * radius * .6, Vector2.ONE * radius * 1.2), false, Color(hot, flare * .65))
	for i in _mix.motes:
		var age := fposmod(t * (1.1 + .21 * (i % 5)) + i * .618, 1.)
		var drift := Vector2(83. * sin(i * 4.5 + age * 3.) + 31. * _side, -165. - 19. * (i % 6))
		var pos := _tips[i % _tips.size()] + drift * _scale * age
		var size_px := _scale * (3. + i % 4) * sin(age * PI)
		draw_line(pos, pos - drift.normalized() * size_px * 2., Color(hot, strength * sin(age * PI)), maxf(.5, size_px))
