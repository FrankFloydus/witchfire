extends Node2D
## One reusable overlay per wrist. Every fitting is in native drawing pixels.
const FITS := preload("res://game/characters/witch/atelier/paint/BAKE_Wardrobe.json")
const AtlasPages := preload("res://game/characters/witch/atelier/paint/atlas_pages.gd")
const ANIMATIONS := {"vest119": "vigil", "ossuary": "ossuary"}
@export var pages: AtlasPages
var _layers: Array[Dictionary] = []
var _cloth_index := -1
var _wrist_turn := Transform2D.IDENTITY
# Empty uses the per-item choice exported by Atelier. Preview overrides
# belong to this session only and never update the player's fittings.
var preview_mode := ""
var _right := false
var _moving: Array[Dictionary] = []
# Vertex marker consumed by SHD_Wardrobe.gdshader. Never tint the cloth or jewelry.
const EMISSION := Color(1, 0, 1)
const FLASK := Color(0, 1, 1)
var liquid_lean := 0.0

# Both wrists inherit Stage's pause mode. Advance once per process frame, even
# when changing the drawing, hiding the sleeves or trying on another style.
static var _seconds := 0.0
static var _last_frame := -1
var _animation: Dictionary = {}
var _placements: Array[Transform2D] = []
var _frames := PackedInt32Array()
var _offset := 0
var _tick := -1

func _process(delta: float) -> void:
	var frame := Engine.get_process_frames()
	if frame != _last_frame:
		_last_frame = frame
		_seconds += delta
	var changed := not _placements.is_empty() and _sample_overlay(_seconds)
	for effect in _moving:
		if effect.has("flask"):
			var transform: Transform2D = global_transform * effect.placement
			var map: Array = effect.flask
			var down := Vector2(transform.x.y / map[2], transform.y.y / map[3]).normalized()
			material.set_shader_parameter(&"gravity", down)
			material.set_shader_parameter(&"fluid_clock", _seconds * 1.9 + (2.36 if _right else 0.0))
			material.set_shader_parameter(&"tilt", -liquid_lean if _right else liquid_lean)
		var cel := _cel(effect)
		if effect.cel != cel:
			effect.cel = cel
			changed = true
	if changed:
		queue_redraw()

func _sample_overlay(seconds: float) -> bool:
	var tick := floori(seconds * _animation.fps) + _offset
	if tick == _tick:
		return false
	_tick = tick
	var changed := false
	for i in _placements.size():
		var track: Array = _animation.tracks[i]
		var index := int(track[tick % track.size()])
		if _frames[i] != index:
			_frames[i] = index
			changed = true
	return changed

func _placement(m: Array) -> Transform2D:
	return Transform2D(Vector2(m[0], m[1]), Vector2(m[2], m[3]), Vector2(m[4], m[5]))

func _cuff_below(id: String, robe: String, cuff: String) -> bool:
	if cuff.is_empty():
		return false
	var edits: Dictionary = FITS.data.get("corrections", {}).get(id, {})
	var pair := robe + "@" + cuff
	# A specific combination takes precedence over either robe-wide setting.
	var order = edits.get("cuffPairs", {}).get(pair)
	if order == null:
		order = FITS.data.get("modelCuffPairs", {}).get(pair)
	if order == null:
		order = edits.get("cuffLayers", {}).get(robe)
	if order == null:
		order = FITS.data.get("modelCuffLayers", {}).get(robe, 1)
	return order == -1

func dress(pose: String, side: String, robe: String, parts: Dictionary) -> void:
	_right = side == "right"
	_moving.clear()
	_layers.clear()
	_cloth_index = -1
	_animation = {}
	_placements.clear()
	_frames.clear()
	_tick = -1
	if not pose.is_empty():
		var id := pose + "-" + side
		var cel: Dictionary = FITS.data.poses[id]
		var below := false
		if cel.sleeves.has(robe):
			below = _cuff_below(id, robe, parts.get("cuff", ""))
			if below:
				_add_piece(cel, "cuff", parts)
			var cloth_key: String = cel.get("sleeveTiles", {}).get(robe, robe + "-" + side)
			_cloth_index = _layers.size()
			_add_layer(_placement(cel.sleeves[robe]), FITS.data.cloth[cloth_key])
			if cel.get("relics", {}).has(robe):
				_bind_effect(robe, cel.relics[robe], [], cel.get("rolledRelics", {}).get(robe, ""), true)
			var key: String = ANIMATIONS.get(robe, "")
			if _mode(robe) == "original":
				key = ""
			if cel.has(key) and FITS.data.has(key):
				_animation = FITS.data[key]
				# Frame zero can be the Ossuary's empty placeholder.
				material.set_shader_parameter(&"pair_offset", float(_animation.frames[1][2]) + 4.0)
				# Original Vigil atlases use a fixed right-hand phase.
				_offset = int(_animation.get("rightOffset", 137)) if side == "right" else 0
				for m: Array in cel[key]:
					_placements.append(_placement(m))
				_frames.resize(_placements.size())
				_sample_overlay(_seconds)
		for slot in cel.order:
			if not below or slot != "cuff":
				_add_piece(cel, slot, parts)
	visible = not _layers.is_empty()
	queue_redraw()

func bind_sleeve_shadow(ink: ShaderMaterial) -> void:
	if _cloth_index < 0:
		ink.set_shader_parameter(&"sleeve_region", Vector4.ZERO)
		ink.set_shader_parameter(&"sleeve_page", null)
		return
	# The cloth and hand share an origin. Only the fitted tile changes on dress.
	var cloth := _layers[_cloth_index]
	var region: Rect2 = cloth.region
	var uv: Transform2D = cloth.placement.affine_inverse()
	ink.set_shader_parameter(&"sleeve_page", pages.textures[cloth.page])
	ink.set_shader_parameter(&"sleeve_region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	ink.set_shader_parameter(&"sleeve_x", Vector3(uv.x.x, uv.y.x, uv.origin.x))
	ink.set_shader_parameter(&"sleeve_y", Vector3(uv.x.y, uv.y.y, uv.origin.y))

func _add_piece(cel: Dictionary, slot: String, parts: Dictionary) -> void:
	var key: String = slot + "-" + parts.get(slot, "")
	# Covered fingers have no atlas layer for this drawing.
	if not cel.layers.has(key):
		return
	var tile: Dictionary = cel.layers[key]
	var at := Vector2(tile.at[0], tile.at[1])
	var size := Vector2(tile.size[0], tile.size[1]) if tile.has("size") else Vector2.ZERO
	_add_layer(Transform2D(0.0, at), tile.rect, size)
	_layers.back().ring = slot != "cuff"
	if tile.has("effect"):
		_bind_effect(parts[slot], tile.effect, tile.get("clip", []))

func _mode(id: String) -> String:
	if not preview_mode.is_empty():
		return preview_mode
	return FITS.data.palette.get("relicModes", {}).get(id, FITS.data.get("relics", {}).get(id, {}).get("mode", "motion"))

func _cel(effect: Dictionary) -> int:
	var count: int = effect.frames.size()
	return floori((_seconds / effect.period + (0.375 if _right else 0.0)) * count) % count

func _bind_effect(id: String, matrix: Array, clip: Array = [], rolled := "", sleeve := false) -> void:
	var mode := _mode(id)
	if mode == "original":
		return
	var track: Dictionary = FITS.data.relics[id] if rolled.is_empty() else FITS.data.rolledRelics[rolled]
	var placement := _placement(matrix)
	var effect := {"placement": placement, "frames": track[mode], "period": track.period,
		"emissive": mode == "glow" and sleeve}
	if track.has("flask"):
		effect.flask = track.flask
	if effect.emissive:
		material.set_shader_parameter(&"pair_offset", float(track.glow[0][2]) + 4.0)
	# A foreground finger must hide light as well as metal. Intersect
	# once when changing pose. Keep local UVs as the cel advances.
	if not clip.is_empty():
		var poly := PackedVector2Array()
		var inverse := placement.affine_inverse()
		for p in clip:
			poly.append(inverse * Vector2(p[0], p[1]))
		var unit := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
		effect.polygons = Geometry2D.intersect_polygons(unit, poly)
		if effect.polygons.is_empty():
			return
	effect.cel = _cel(effect)
	_moving.append(effect)
	_layers.back().effect = effect

func _joint(joint: Vector3, width: float) -> Transform2D:
	if joint.z == 0.:
		return Transform2D.IDENTITY
	var pivot := Vector2(width - joint.x if _right else joint.x, joint.y)
	return Transform2D(-joint.z if _right else joint.z, pivot).translated_local(-pivot)

func articulate(wrist: Vector3, width: float) -> void:
	var bend := _joint(wrist, width)
	if _wrist_turn == bend:
		return
	_wrist_turn = bend
	queue_redraw()

func _draw_effect(effect: Dictionary, turn: Transform2D) -> void:
	var r: Array = effect.frames[effect.cel]
	var rect := Rect2(r[0], r[1], r[2], r[3])
	var texture := pages.textures[int(r[4])]
	draw_set_transform_matrix(turn * effect.placement)
	if effect.has("flask"):
		var m: Array = effect.flask
		draw_texture_rect_region(pages.textures[int(m[4])], Rect2(0, 0, 1, 1), Rect2(m[0], m[1], m[2], m[3]), FLASK)
	if not effect.has("polygons"):
		draw_texture_rect_region(texture, Rect2(0, 0, 1, 1), rect, EMISSION if effect.emissive else Color.WHITE)
		return
	for poly: PackedVector2Array in effect.polygons:
		var uv := PackedVector2Array()
		for point in poly:
			uv.append((rect.position + point * rect.size) / texture.get_size())
		draw_colored_polygon(poly, Color.WHITE, uv, texture)

func _add_layer(placement: Transform2D, region: Array, size := Vector2.ZERO) -> void:
	var rect := Rect2(region[0], region[1], region[2], region[3])
	var page := int(region[4]) if region.size() > 4 else 0
	_layers.append({"placement": placement, "region": rect, "page": page,
		"extent": rect.size if size == Vector2.ZERO else size})

func _draw() -> void:
	for i in _layers.size():
		var layer := _layers[i]
		var region: Rect2 = layer.region
		var turn := _wrist_turn if layer.get("ring", false) else Transform2D.IDENTITY
		draw_set_transform_matrix(turn * layer.placement)
		draw_texture_rect_region(pages.textures[layer.page], Rect2(Vector2.ZERO, layer.extent), region)
		if layer.has("effect"):
			_draw_effect(layer.effect, turn)
		# Baked transforms include the sleeve fit and roll. Keep the animation
		# directly on its cloth, whatever the cuff order.
		if i == _cloth_index:
			for j in _placements.size():
				if _frames[j] == _animation.get("clearFrame", -1):
					continue
				var r: Array = _animation.frames[_frames[j]]
				draw_set_transform_matrix(_placements[j])
				draw_texture_rect_region(pages.textures[int(r[4])], Rect2(0, 0, 1, 1), Rect2(r[0], r[1], r[2], r[3]), EMISSION)
