extends WorldEnvironment
## The 23 light positions and painted RGB levels shared by stone, paint and hands.
@export_range(0.,2.,.01) var world_energy := 1.0
@export_range(0.,2.,.01) var flicker := 1.0
@export_range(0.,2.,.01) var lantern := 1.0
@export_range(0.,2.,.01) var casting := 1.0
@export_range(0.,2.,.01) var event_strength := 1.0
@export_range(-1.,60.,.01) var frozen_time := -1.0
var _points := PackedVector4Array()
var _rgb := PackedVector3Array()
var _paint: Array[ShaderMaterial] = []
var _hero
var _level
var _display

func _ready() -> void:
	process_priority = 12
	_points.resize(23)
	_rgb.resize(23)
	_hero = get_node_or_null("../Witch")
	_level = get_node_or_null("../Dungeon")
	_display = get_node_or_null("../../Display")
	if not _hero or not _level or not _display:
		set_process(false)
		return
	_setup.call_deferred()

func _setup() -> void:
	for mat in _display.targets:
		if mat is ShaderMaterial and mat.shader.code.contains("SHD_Lighting_Choir.gdshaderinc"):
			_paint.append(mat)
	for instance in get_tree().get_nodes_in_group("choir_lit"):
		if instance.material_override is ShaderMaterial and not _paint.has(instance.material_override):
			_paint.append(instance.material_override)
	for node in _level.find_children("*","Node3D",true,false):
		if not node.has_meta("fire_seed"): continue
		var flame: Node = node.get_node_or_null("Facing/Flame") if node.has_node("Facing/Flame") else node
		for child in flame.get_children():
			if child is MeshInstance3D:
				child.set_instance_shader_parameter("phase",float(node.get_meta("fire_seed")))

func _score(a: Array, b: Array) -> bool:
	return a[0] < b[0]

func _process(_delta: float) -> void:
	if _paint.is_empty(): return
	var t: float = _hero._clock if frozen_time < 0.0 else frozen_time
	var eye: Vector3 = _hero.eye.global_position
	var yaw: float = _hero.rotation.y
	var sn := sin(yaw)
	var cs := cos(yaw)
	var warmth := (1.25 + .06 * sin(t*5.2)) * lantern
	_points[0] = Vector4(eye.x,eye.y-.26,eye.z,5.7)
	_rgb[0] = Vector3(1,.79,.6) * warmth
	var power: float = _hero.charge*_hero.charge*3.1 + _hero._kick*4.
	for i in [1,2]:
		var x := -.7 if i == 1 else .7
		_points[i] = Vector4(eye.x+x*cs-.45*sn,eye.y-.31,eye.z-x*sn-.45*cs,4.7)
		var pulse: float = maxf(0.,1. - absf(_hero.cast_period - _hero._delays[2-i] - .12)/.12)
		var color := Vector3(.09,1,.57) if i == 1 else Vector3(.79,.16,1.3)
		if _hero.gestures:
			power = 3.1 * pow(_hero.gestures.glow("left" if i == 1 else "right"), 2.)
			pulse = 0.
		_rgb[i] = color * (power + 2.18*pulse) * casting
	var hot := []
	for e: Dictionary in _level.lamps:
		var dx: float = eye.x - e.x
		var dz: float = eye.z - e.z
		var ds := dx*dx+dz*dz
		if ds > 484.: continue
		var score: float = (ds + 1.) * (6. if sn*dx+cs*dz < -1.6 else 1.) / e.get("priority",1.)
		hot.append([score, e])
	for lamp: OmniLight3D in get_tree().get_nodes_in_group("choir_dynamic"):
		if not lamp.is_visible_in_tree() or lamp.light_energy < .001: continue
		var p := lamp.global_position
		var c := lamp.light_color
		var dx := eye.x-p.x
		var dz := eye.z-p.z
		var score := (dx*dx + dz*dz + 1.) * (6. if sn*dx+cs*dz < -1.6 else 1.) / 15.
		hot.append([score, {"x":p.x,"y":p.y,"z":p.z,"range":lamp.omni_range,"rgb":Vector3(c.r,c.g,c.b),"level":event_strength*lamp.light_energy}])
	hot.sort_custom(_score)
	for i in range(3,23):
		if i-3 >= hot.size():
			_points[i] = Vector4.ZERO
			_rgb[i] = Vector3.ZERO
			continue
		var e: Dictionary = hot[i-3][1]
		var energy: float = e.get("level",world_energy)
		if e.has("seed"):
			energy *= 1.+flicker*(.076*sin(t*9.+e.seed)+.071*sin(t*17.+e.seed*3.))
		_points[i] = Vector4(e.x,e.y,e.z,e.range)
		_rgb[i] = e.rgb * energy
	for mat in _paint:
		mat.set_shader_parameter("points",_points)
		mat.set_shader_parameter("radiance",_rgb)
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("classic",_display.retro)
	_hero.hands.set_lights(_points,_rgb)
	_hero.hands.set_retro(_display.retro)
	_hero.hands.set_clock(t)
	if _hero.gestures:
		_hero.gestures.paint.set_lights(_points, _rgb)
		_hero.gestures.paint.set_retro(_display.retro)
