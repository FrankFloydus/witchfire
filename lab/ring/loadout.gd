@tool
extends Resource
## One hand's painted sockets and wearable designs. A replacement model
## inherits the socket, even if its own single-ring trial uses another one.
const Fit = preload("res://lab/ring/middle_fit.gd")
const Piece = preload("res://lab/ring/middle_setting.gd")
@export_group("Proximal phalanges")
@export var index_fit: Fit
@export var middle_fit: Fit
@export var thumb_fit: Fit
@export_group("Jewelry")
@export var index: Piece
@export var middle: Piece
@export var thumb: Piece
@export var cuff := true

func bind_to(paint: ShaderMaterial, on: int = 15) -> void:
	var frames := PackedVector4Array()
	var profiles := PackedVector3Array()
	var sizes := PackedVector4Array()
	var bands := PackedVector3Array()
	var pieces := [index,middle,thumb]
	for n in 3:
		var socket: Fit = [index_fit,middle_fit,thumb_fit][n]
		var item: Piece = pieces[n]
		for i in 4:
			var f := socket.frame(i)
			frames.append(Vector4(f.origin.x,f.origin.y,f.x.x,f.x.y))
			profiles.append(socket.wrap(i))
		var enabled := item != null and (on & (1<<n)) != 0
		if enabled:
			sizes.append(Vector4(item.ink_extent.x,item.ink_extent.y,item.head_size.x,item.head_size.y))
			bands.append(Vector3(item.band_width,item.rigid_fraction,1. if item.face else 0.))
		else:
			sizes.append(Vector4.ZERO)
			bands.append(Vector3.ZERO)
		paint.set_shader_parameter(["index_art","middle_art","thumb_art"][n], item.face if item else null)
	paint.set_shader_parameter("anchors",frames)
	paint.set_shader_parameter("fits",profiles)
	paint.set_shader_parameter("sizes",sizes)
	paint.set_shader_parameter("bands",bands)
	paint.set_shader_parameter("cuff_on",cuff and ((on & 8) != 0))
	paint.set_shader_parameter("equipped",false)
	paint.set_shader_parameter("wardrobe",true)
