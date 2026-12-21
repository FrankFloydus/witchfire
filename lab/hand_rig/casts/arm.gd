extends Node2D
## Mount at zero under the original left Wrist. Pose time drives the
## baked geometry. The game clock keeps the fire alive on a held charge.
const STUDIO := preload("res://lab/hand_rig/casts/skin.tres")
const LAMP_ORIGIN := Vector3(-.31,-.22,-.44)
const BASE := Vector3(.30,.319,.395)
const BOUNCE := preload("res://lab/hand_rig/casts/bounce.tres")
const GATHER := .83
const OPEN := .945
var light_source: ShaderMaterial
var _key: Vector3
@onready var sprites := $Casts
@onready var fire := $Fire
@onready var fill: ShaderMaterial = BOUNCE.duplicate()

func _ready() -> void:
	_key = BASE + _lamp(STUDIO.get_shader_parameter(&"key"), STUDIO.get_shader_parameter(&"reach"),
		STUDIO.get_shader_parameter(&"radiance"))
	for sprite: Sprite2D in [sprites.get_node("Hand"), sprites.get_node("Emerald")]:
		sprite.material = fill

func pose(clip: StringName, seconds: float, heat: float, clock: float, retro: bool) -> void:
	if light_source:
		_room_lights()
	sprites.seek(clip, seconds)
	sprites.texture_filter = TEXTURE_FILTER_NEAREST if retro else TEXTURE_FILTER_LINEAR
	var tips: PackedVector2Array = sprites.fingertips()
	var channel := 0.0
	if clip == &"Charged":
		channel = 1.0 - smoothstep(GATHER+.024, OPEN, seconds)
	var source := (tips[0]+tips[1]+tips[2]+tips[3]+tips[4])*.2
	source = source.lerp(Vector2(327.,-167.), channel)
	fire.visible = heat > .001
	if fire.visible:
		fire.material.set_shader_parameter(&"nails", tips)
		fire.material.set_shader_parameter(&"source", source)
		fire.material.set_shader_parameter(&"clock", clock)
		fire.material.set_shader_parameter(&"heat", heat)
		fire.material.set_shader_parameter(&"channel", channel)
	fill.set_shader_parameter(&"source", source + Vector2(59., 45.) * (1.-channel))
	fill.set_shader_parameter(&"energy", heat * (1.0 + .052*sin(clock*39.)))
	for sprite: Sprite2D in [sprites.get_node("Hand"), sprites.get_node("Emerald")]:
		sprite.set_instance_shader_parameter(&"origin", sprite.position)


# The sprites contain the key from the baking studio. Relight relative to
# that key using the same view-space lamps as the painted hand. Retain the
# baked brushwork rather than estimating surface normals from the colours.
func _lamp(pos: Vector3, reach: float, color: Vector3) -> Vector3:
	var d := pos - LAMP_ORIGIN
	var sq := d.length_squared()
	if reach <= 0. or sq >= reach*reach:
		return Vector3.ZERO
	var facing := maxf(.06, .48 + .5*d.normalized().z)
	return color * (.374 * facing * (1.-sq/(reach*reach))/(1.+.8*sq))

func _room_lights() -> void:
	var positions: PackedVector4Array = light_source.get_shader_parameter(&"points")
	var radiance: PackedVector3Array = light_source.get_shader_parameter(&"radiance")
	var light := BASE
	for i in range(3, mini(positions.size(),radiance.size())):
		var lamp := positions[i]
		if lamp.w > 0.0:
			light += _lamp(Vector3(lamp.x,lamp.y,lamp.z),lamp.w,radiance[i])
	var scale_sq := light / _key
	fill.set_shader_parameter(&"room", Vector3(sqrt(scale_sq.x), sqrt(scale_sq.y), sqrt(scale_sq.z)))
