extends Control
## Playback of the 1280 × 720 Atelier paintings. Coordinates are native PNG
## pixels measured inward from each hand's outer edge, as in painting.js.

const Data := preload("res://game/characters/witch/atelier/paint/pose_data.gd")
const ART := Data.ART
const JOINTS := Data.JOINTS
# Curl is rigid in the exported Grasp. Paired tracks can tension only its
# distal joints. Coordinates in the original left painting, like Data.JOINTS.
const CURL_JOINTS := {
	"Middle": [635, 364, 716, 370, 787, 394, 54],
	"Index": [736, 467, 814, 472, 885, 493, 58],
	"Thumb": [804, 724, 0, 0, 875, 607, 65],
}
const OPEN := Data.OPEN
const Cuts := preload("res://game/characters/witch/atelier/gloves/glove_cuts.gd")
const MATERIALS := {
	"kid": [Color("583831"), Color("d79a5a")],
	"lace": [Color("57243d"), Color("d6b68e")],
	"scale": [Color("234942"), Color("cfae73")],
	"chapel": [Color("302d45"), Color("d8c6a9")],
}

@onready var _sprites: Array[Sprite2D] = [$Left, $Right]
@onready var _wardrobes := [$Left/Wardrobe, $Right/Wardrobe]
var _robe := "none"
var _offset_px := Vector2.ZERO
var _angle_rad := 0.0
var _jewelry: Array[Dictionary] = [{}, {}]
var _last: Array[Dictionary] = [{}, {}]
var _centered := [false, false]
var _active := ["", ""]
var _glove := ""
var _glove_art := {}
const GLOVE_FRAMES := {"rest":"idle", "clasp":"clasp", "turn_palm":"palm", "push":"push", "ward_seal":"ward"}
const ACTIONS := ["channel", "grasp_reach", "grasp_curl", "grasp_squeeze", "grasp_crush",
	"turn_edge", "palm_closing", "palm_closed", "snap_press", "snap_strike"]


func set_glove(id: String) -> void:
	if id == _glove:
		return
	# Resolve just the equipped painting set. No file loads on cast or pose changes.
	_glove_art.clear()
	_glove = id
	if id == "linen":
		for sheet in ["idle", "push", "clasp", "palm", "ward", "actions"]:
			_glove_art[sheet] = load("res://game/characters/witch/atelier/gloves/TEX_Glove_%s_%s.png" % [id.to_pascal_case(), sheet.to_pascal_case()])
	elif MATERIALS.has(id):
		_glove_art.idle = load("res://game/characters/witch/atelier/gloves/TEX_Glove_%s_Idle.png" % id.to_pascal_case())
	for side in 2:
		_fit_glove(_sprites[side].material, _active[side])


func _fit_glove(ink: ShaderMaterial, pose: String) -> void:
	var enabled := not _glove.is_empty() and not pose.is_empty()
	ink.set_shader_parameter(&"gloved", enabled)
	ink.set_shader_parameter(&"wraps", _glove == "linen")
	ink.set_shader_parameter(&"glove_cut", null)
	if not enabled:
		ink.set_shader_parameter(&"glove_art", null)
		return
	if _glove != "linen":
		ink.set_shader_parameter(&"glove_cut", Cuts.mask_for(pose))
		ink.set_shader_parameter(&"glove_panel", Cuts.CUTS[pose][1])
		var fabric: Color = MATERIALS[_glove][0]
		var thread: Color = MATERIALS[_glove][1]
		ink.set_shader_parameter(&"glove_fabric", Vector3(fabric.r, fabric.g, fabric.b))
		ink.set_shader_parameter(&"glove_thread", Vector3(thread.r, thread.g, thread.b))
		ink.set_shader_parameter(&"glove_art", _glove_art.idle)
		return
	var frame := ACTIONS.find(pose)
	var region := Vector4(0, 0, 1, 1)
	if frame >= 0:
		region = Vector4(frame % 3, floorf(frame / 3.0), 3, 4)
	ink.set_shader_parameter(&"glove_cell", region)
	ink.set_shader_parameter(&"glove_art", _glove_art[GLOVE_FRAMES.get(pose, "actions")])


func _ready() -> void:
	resized.connect(_fit)
	_fit()


func set_equipment(robe: String, left: Dictionary, right: Dictionary) -> void:
	_robe = robe
	_jewelry = [left, right]
	for side in 2:
		_dress(side)


func set_hand_framing(height_px: float, angle_deg: float, spacing_px := 0.0) -> void:
	_offset_px = Vector2(spacing_px, -height_px)
	_angle_rad = deg_to_rad(angle_deg)
	_fit()


func _dress(side: int) -> void:
	_wardrobes[side].position = _sprites[side].offset
	_wardrobes[side].dress(_active[side], "right" if side else "left", _robe, _jewelry[side])
	_wardrobes[side].bind_sleeve_shadow(_sprites[side].material)


func _fit() -> void:
	for side in 2:
		if not _last[side].is_empty():
			_place(side)


func show_hand(hand: Dictionary, centered := false) -> void:
	var side := int(hand.side == "right")
	var pose: String = hand.pose
	var bones: Dictionary = hand.bones
	var sprite := _sprites[side]
	var ink := sprite.material as ShaderMaterial
	var rig: Dictionary = CURL_JOINTS if pose == "grasp_curl" else JOINTS.get(pose, {})
	if _active[side] != pose:
		_active[side] = pose
		var art: Array = ART[pose]
		sprite.texture = art[3 + side]
		var pivot: Vector2 = art[1 + side]
		if side:
			pivot.x = sprite.texture.get_width() - pivot.x
		sprite.offset = -pivot
		_dress(side)
		_setup(ink, rig, pose)
		_fit_glove(ink, pose)
	_animate(ink, rig, bones, side, pose)
	_last[side] = hand
	_centered[side] = centered
	_place(side)


func _place(side: int) -> void:
	var hand := _last[side]
	var m: Array = hand.matrix
	var pose: String = hand.pose
	var factor := minf(size.x / 1280.0, size.y / 720.0)
	var unit: float = factor * ART[pose][0]
	# The Atelier leaves 16 reference pixels of forearm below the aperture.
	var anchor := float(side)
	var weight: float = hand.get("stance", 1.0)
	var center_at: float = hand.get("center_at", 360.0)
	if _centered[side]:
		# Bring both wrists together relative to the orb, easing back to the
		# side anchors on recovery, even when the viewport is ultrawide.
		var inward: float = 1280.0 - m[4] if side else m[4]
		# A sign held close to the camera can meet before the wrists do.
		anchor = lerpf(anchor, 0.5, smoothstep(158.0, center_at, inward))
	var origin := Vector2(m[4] * factor + (size.x - 1280.0 * factor) * anchor,
			size.y + (m[5] - 704.0) * factor)
	var wrist := Transform2D(Vector2(m[0], m[1]) * unit, Vector2(m[2], m[3]) * unit, origin)
	# All gear shares the same wrist. Casting blends to the original
	# release transform so the projectile and the spell anchors still agree.
	if _offset_px != Vector2.ZERO or _angle_rad != 0.0:
		wrist.origin += _offset_px * Vector2(-1.0 if side else 1.0, 1.0) * factor * weight
		wrist = wrist.rotated_local((-_angle_rad if side else _angle_rad) * weight)
	if pose == "ward_seal":
		wrist = wrist.rotated_local(hand.bones.get("Palm", 0.0))
	var sprite := _sprites[side]
	sprite.transform = wrist
	# Raised hands can expose the bottom corner of the source painting.
	# Continue only the lower forearm along its axis, beyond the wrist gear.
	var extra := 0.0
	var extent := sprite.texture.get_size()
	var arm_x := wrist.x.y * (-1.0 if side else 1.0)
	var edge := sprite.offset + Vector2(extent.x if side else 0.0, extent.y * 0.94)
	var safe_y := (wrist * edge).y + minf(0.0, arm_x * extent.x * 0.4)
	var descent := wrist.y.y - 0.57 * arm_x
	if descent > 0.0:
		var limit := 1.15 if hand.bones.has("Flex") else 0.5
		extra = clampf((size.y + 3.0 * factor - safe_y) / descent, 0.0, extent.y * limit)
	sprite.material.set_shader_parameter(&"arm_extra", extra)


func _setup(ink: ShaderMaterial, rig: Dictionary, pose: String) -> void:
	ink.set_shader_parameter(&"hook", pose == "ward_seal")
	if rig.is_empty():
		return
	var pivots := PackedVector4Array()
	var tips := PackedVector3Array()
	pivots.resize(5)
	tips.resize(5)
	var i := 0
	for joint in rig:
		var j: Array = rig[joint]
		pivots[i] = Vector4(j[0], j[1], j[2], j[3])
		tips[i] = Vector3(j[4], j[5], j[6])
		i += 1
	ink.set_shader_parameter(&"pivots", pivots)
	ink.set_shader_parameter(&"tips", tips)


func _animate(ink: ShaderMaterial, rig: Dictionary, bones: Dictionary, side: int, pose: String) -> void:
	# The three ring mounts follow the same articulations as their fingers.
	var flex := clampf(bones.get("Flex", 0.0), 0., .72)
	var pivot: Vector2 = ART[pose][side + 1]
	var bend := Vector3(pivot.x, pivot.y, flex)
	ink.set_shader_parameter(&"wrist_bend", bend)
	_wardrobes[side].articulate(bend, _sprites[side].texture.get_width())
	var opening := pose == "turn_palm" and bones.has("Index")
	ink.set_shader_parameter(&"opening", opening)
	ink.set_shader_parameter(&"joint_count", 0 if bones.is_empty() else rig.size())
	if bones.is_empty() or (rig.is_empty() and not opening):
		return
	var rotations := PackedVector4Array()
	rotations.resize(5)
	var sign_x := -1.0 if side else 1.0
	var i := 0
	for name: String in (OPEN if opening else rig.keys()):
		var angle: float = sign_x * bones.get(name, 0.0)
		var tip: float = sign_x * bones.get(name + "/Tip", 0.0)
		rotations[i] = Vector4(cos(angle), sin(angle), cos(tip), sin(tip))
		i += 1
	ink.set_shader_parameter(&"rotations", rotations)


func set_retro(enabled: bool) -> void:
	for sprite in _sprites:
		sprite.texture_filter = TEXTURE_FILTER_NEAREST if enabled else TEXTURE_FILTER_LINEAR
		sprite.material.set_shader_parameter(&"classic", enabled)
	for layer in _wardrobes:
		layer.material.set_shader_parameter(&"classic", enabled)


# Use the same light slots and falloff as the original hands. The Bare
# drawings have no relief maps, so evaluate diffuse light once per wrist.
func set_lights(points: PackedVector4Array, radiance: PackedVector3Array) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var view := camera.get_camera_transform().affine_inverse()
	var light := [Vector3.ZERO, Vector3.ZERO]
	for i in range(3, mini(23, mini(points.size(), radiance.size()))):
		var p := points[i]
		if p.w <= 0.0:
			continue
		var local := view * Vector3(p.x, p.y, p.z)
		for side in 2:
			var delta := local - Vector3(0.31 if side else -0.31, -0.22, -0.44)
			var sq := delta.length_squared()
			if sq < p.w * p.w:
				var incidence := maxf(0.06, delta.normalized().z * 0.5 + 0.48)
				light[side] += radiance[i] * 0.374 * incidence * (1.0 - sq / (p.w * p.w)) / (1.0 + 0.8 * sq)
	for side in 2:
		_sprites[side].material.set_shader_parameter(&"light_energy", light[side])
		_wardrobes[side].material.set_shader_parameter(&"light_energy", light[side])
