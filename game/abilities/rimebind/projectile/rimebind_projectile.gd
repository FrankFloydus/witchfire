extends Node3D

const Shard := preload("res://game/abilities/shared/frozen/ice_shard.gd")
const Icicle := preload("res://game/abilities/rimebind/projectile/rimebind_icicle.gd")
@export var right := false
var _age := 0.

func _ready() -> void:
	var accent := Shard.VIOLET if right else Shard.MINT
	$Lance.scale = Vector3.ONE * .134
	$Lance/Ice.mesh = Icicle.mesh()
	$Lance/Ice.material_override.set_shader_parameter(&"vein", accent)
	$Wake.material_override.set_shader_parameter(&"vein", accent)
	$Radiance.light_color = Color(accent.x, accent.y, accent.z).lerp(Color.SKY_BLUE, .75)
	var flakes := $Flakes.draw_pass_1.material as ShaderMaterial
	flakes.set_shader_parameter(&"primary", accent)
	flakes.set_shader_parameter(&"secondary", Vector3(.74, .94, 1.))

func _physics_process(delta: float) -> void:
	# Twist around the icicle's long axis while it leaves the fingers.
	_age += delta
	$Lance.scale = Vector3.ONE * lerpf(.134, .81, smoothstep(.0, .10, _age))
	$Lance/Ice.rotation.y += delta * (-5.8 if right else 5.8)
	$Wake.material_override.set_shader_parameter(&"phase", _age)
