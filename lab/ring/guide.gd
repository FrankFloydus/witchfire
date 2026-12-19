@tool
extends Control
## Reference, local bone and final paint. The hand shader is shared with the actual trial.
const FONT = preload("res://ui/fonts/Cinzel-SemiBold.ttf")
const INK = preload("res://lab/ring/hand.gdshader")
const PHASES = ["Rest", "Clasp", "Push", "Channel"]
const RESTS = [Vector2(175,275), Vector2(175,268), Vector2(175,316), Vector2(130,364)]
const CENTRES = [Vector2(298,97), Vector2(305,85), Vector2(277,129), Vector2(397,308)]
const GOLD = Color("ebc885")
const MINT = Color("7fe4cf")
const IVORY = Color("eee3cf")
const MUTED = Color("b9adab")
var fit: Resource:
	get: return setting.fit if setting else null
const Setting = preload("res://lab/ring/middle_setting.gd")
@export var setting: Setting
@export var guides := true
var zooms: Array[float] = []
var last := 0

func _ready() -> void:
	$Guides.draw.connect(_annotations)
	for i in 4:
		for row in 3:
			var paint := ShaderMaterial.new()
			paint.shader = INK
			for source in ["hands","hands-relief","channel","channel-relief"]:
				var n := ["hands","hands-relief","channel","channel-relief"].find(source)
				paint.set_shader_parameter(["illustration","relief","cupped","cupped_relief"][n], load("res://player/hands/art/"+source+".png"))
				paint.set_shader_parameter(["bare_sheet","bare_detail","bare_cupped","bare_cupped_detail"][n], load("res://lab/ring/art/"+source+".png"))
			var tile: Control = get_child(3*i+row)
			var art: Control = tile.get_node("Illustration")
			var ratio := 1672./1024. if i == 3 else 1.
			var k: float = [1.32,2.12,1.9][row] / ratio
			if row == 1: zooms.append(k)
			art.scale = Vector2.ONE * k * ratio
			art.position = tile.size * .5 - (CENTRES[i] / ratio - RESTS[i] + Vector2(400.,550.)) * art.scale
			art.material = paint
			paint.set_shader_parameter("pixel_scale",k*ratio)
			paint.set_shader_parameter("pose",i)
			paint.set_shader_parameter("show_original",row==0)
			paint.set_shader_parameter("equipped",row==2)
			# Neutral comparison light. No particles or moving illumination.
			var lights := PackedVector4Array()
			lights.resize(23)
			lights[3] = Vector4(-.4,.15,1.,6.)
			var colors := PackedVector3Array()
			colors.resize(23)
			colors[3] = Vector3(7.,6.75,6.6)
			paint.set_shader_parameter("points",lights)
			paint.set_shader_parameter("radiance",colors)
	_refresh()

func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() or not fit or not setting: return
	var snapshot := [guides, fit, setting]
	for res: Resource in [fit,setting]:
		for prop in res.get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				snapshot.append(res.get(prop.name))
	var state := hash(snapshot)
	if state != last:
		last = state
		_refresh()

func _refresh() -> void:
	if not is_node_ready() or not fit or not setting: return
	for i in 4:
		setting.bind_to(get_child(i*3+2).get_node("Illustration").material)
	$Guides.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not event.pressed or event.echo: return
	match event.keycode:
		KEY_G: guides = not guides
		KEY_1: setting = load("res://lab/ring/vesper.tres")
		KEY_2: setting = load("res://lab/ring/domani.tres")
		KEY_3: setting = load("res://lab/ring/band.tres")
		_: return
	_refresh()

func _text(pos: Vector2, text: String, color: Color, px := 14, title := false) -> void:
	var face: Font = FONT if title else ThemeDB.fallback_font
	$Guides.draw_string_outline(face,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(.02,.015,.025,.75))
	$Guides.draw_string(face,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _arrow(p: Vector2, q: Vector2, color: Color) -> void:
	var d := (q-p).normalized()
	var ortho := Vector2(-d.y,d.x)
	$Guides.draw_line(p,q,Color(.04,.04,.06,.85),4.,true)
	$Guides.draw_line(p,q,color,1.8,true)
	$Guides.draw_circle(p,3.,color)
	$Guides.draw_colored_polygon(PackedVector2Array([q+d*2., q-d*9.+ortho*4.5, q-d*9.-ortho*4.5]),color)

func _annotations() -> void:
	if not fit or not setting or zooms.size() != 4: return
	var layer := $Guides
	_text(Vector2(24,41),"Left middle   /   "+str(setting.item_name),IVORY,24,true)
	_text(Vector2(628,37),"Bone axis",MINT)
	_text(Vector2(738,37),"Band & tangent",GOLD)
	_text(Vector2(900,37),"1  Vesper      2  Domani      3  Band      G  Guides",MUTED)
	layer.draw_line(Vector2(24,57),Vector2(1257,57),Color("66513c"))
	for i in 4:
		var tile: Control = get_child(i*3+1)
		var left := tile.position.x
		var frame: Transform2D = fit.frame(i)
		var wrap: Vector3 = fit.wrap(i)
		var k: float = zooms[i]
		var offset: Vector2 = tile.position + tile.size*.5 - CENTRES[i]*k
		var center: Vector2 = offset + frame.origin*k
		var seat: Vector2 = offset + fit.seat(i)*k
		var u := frame.x
		var v := frame.y
		var yaw := deg_to_rad(wrap.y)
		var pitch := deg_to_rad(wrap.z)
		var r := wrap.x * k
		_text(Vector2(left+1,86),PHASES[i],GOLD,17,true)
		_text(Vector2(left+166,85),"axis %d°   roll %d°" % [roundi(rad_to_deg(u.angle())),roundi(wrap.y)],MUTED,13)
		_text(Vector2(left+10,121),"PAINTED",MUTED,12)
		_text(Vector2(left+10,278),"FIT",MUTED,12)
		_text(Vector2(left+10,510),"WORN",MUTED,12)
		if not guides: continue
		var bone: String = PHASES[i].to_lower() if i!=3 else "cupped"
		var a: Vector2 = offset+fit.get(bone+"_base")*k
		var b: Vector2 = offset+fit.get(bone+"_tip")*k
		# Project the near half of the band. Hide the far half.
		for row in [-1,0,1]:
			var line := PackedVector2Array()
			for j in 49:
				var t := -PI*.5+j*PI/48.
				line.append(center + v*r*sin(t)+u*(r*cos(t)*sin(pitch)+row*setting.band_width*r/37.*cos(pitch)))
			layer.draw_polyline(line,Color(GOLD,1. if row==0 else .5),1.5,true)
		_arrow(a,b,MINT)
		var tangent := v*cos(yaw)-u*sin(yaw)*sin(pitch)
		var side := tangent*(setting.head_size.x*setting.rigid_fraction if setting.face else 0.)*r/37.
		var forward := u*setting.head_size.y*r/37.*cos(pitch)
		if setting.face: layer.draw_polyline(PackedVector2Array([seat-side-forward,seat+side-forward,seat+side+forward,seat-side+forward,seat-side-forward]),GOLD,1.2,true)
		layer.draw_circle(seat,5.,Color("281611"))
		layer.draw_circle(seat,3.,GOLD)
		_text(Vector2(left+10,470),"tilt %d°     radius %.1f px" % [roundi(wrap.z), wrap.x],IVORY,13)
	_text(Vector2(24,689),"Compare the proximal bone with the top of the setting. The index crosses in front during Channel.",MUTED,15)
	_text(Vector2(1056,689),"Middle finger    /    Left",GOLD,14,true)
