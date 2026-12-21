extends "res://tests/grasp_swap.gd"
## At 60 fps, follow both spells through a real X swap and two kinds of
## lethal hit. The jet can kill the captive before Grasp closes.
const GREEN := preload("res://effects/witchfire/bolt_draw.tres")
const VIOLET := preload("res://effects/void/bolt_draw.tres")
var last: Node3D

func _hue(value: Vector3, green: bool, label: String) -> void:
	var correct := value.y > maxf(value.x, value.z) if green else value.z > maxf(value.x, value.y)
	_check(correct, "%s expected %s, got %s" % [label, "green" if green else "violet", value])

func _pair(draw: ShaderMaterial, green: bool, low := &"primary", high := &"secondary") -> void:
	var swatch := GREEN if green else VIOLET
	_check(draw.get_shader_parameter(low) == swatch.get_shader_parameter(&"cold")
		and draw.get_shader_parameter(high) == swatch.get_shader_parameter(&"hot"), "Wrong hue in " + draw.shader.resource_path)

func _lamp(lamp: OmniLight3D, green: bool) -> void:
	var c := lamp.light_color
	var rgb := Vector3(c.r, c.g, c.b)
	_hue(rgb, green, str(lamp.get_path()))
	_check(lamp.light_energy > .001 and lamp.is_in_group(&"choir_dynamic"), "Lamp inactive " + lamp.name)
	# Confirm the world shader received the colored light at the correct place.
	var field = game.get_node("Stage/Ambience")
	for i in range(3, field._points.size()):
		var point: Vector4 = field._points[i]
		if Vector3(point.x, point.y, point.z).distance_to(lamp.global_position) < .05:
			if field._rgb[i].normalized().is_equal_approx(rgb.normalized()):
				return
	_check(false, "Missing painted world light " + str(lamp.get_path()))

func _binding(left: bool) -> void:
	_hue(grab.cels.material.get_shader_parameter(&"tint"), left, "Grasp wrist")
	for cord in ["Upper", "Lower"]:
		var draw: ShaderMaterial = grab.veil.get_node(cord).material_override
		_pair(draw, left, &"cold", &"hot")
		_hue(draw.get_shader_parameter(&"glint"), left, cord)
	_lamp(grab.veil.get_node("Glow"), left)

func _jet(green: bool) -> void:
	var jet = game.flame.jet
	_check(hero.grip.emitting and jet.get_node("Contact").is_visible_in_tree(), "Missing contact")
	_hue(hero.grip._push.get_node("Paint").material.get_shader_parameter(&"tint"), green, "Push wrist")
	var draw: ShaderMaterial = jet.get_node("Stream").material_override
	_pair(draw, green, &"cold", &"hot")
	_hue(draw.get_shader_parameter(&"glint"), green, "Stream")
	_pair(jet.get_node("Contact/Bloom").material_override, green)
	for sparks in ["Embers", "Contact/Spray"]:
		_pair(jet.get_node(sparks).draw_pass_1.material, green)
	for light in [hero._flame, game.flame.get_node("Glow"), game.flame.get_node("Impact")]:
		_lamp(light, green)

func _spawned(effect: Node) -> void:
	if effect.scene_file_path == game.spells.shatter.resource_path:
		last = effect

func _burst(green: bool) -> void:
	_check(is_instance_valid(last), "Expected death")
	if not is_instance_valid(last):
		return
	_lamp(last.get_node("Radiance"), green)
	_pair(last.get_node("HotShards").draw_pass_1.material, green, &"ember", &"edge")
	_check(last.get_node("BloodJet").draw_pass_1 == preload("res://effects/death/spray_mesh.tres")
		and last.get_node("BloodMist").draw_pass_1 == preload("res://effects/death/mist_mesh.tres"), "Blood recolored")
	for sprite in ["Drops", "Splatter", "Scrap", "Mist"]:
		var ink: Color = last.get_node("Core/" + sprite).modulate
		_check(ink.r == 1. and ink.g == 1. and ink.b == 1., "Recolored " + sprite)

func _kill(left: bool, by_jet: bool) -> void:
	var fist := FIRE if left else GRAB
	var fire := GRAB if left else FIRE
	var victim = get_first_node_in_group(&"enemies")
	victim.global_position = Vector3(0, 0, -4.)
	victim.hp = 1 if by_jet else 100
	last = null
	_check(game.left_grasp == left, "Wrong loadout")
	_hue(hero.hands.ink[0].get_shader_parameter(&"tint"), true, "Left rest")
	_hue(hero.hands.ink[1].get_shader_parameter(&"tint"), false, "Right rest")
	_mouse(fist, true)
	await _wait(38)
	_check(grab.holding and grab.captive.target == victim, "Missing binding")
	_binding(left)
	_lamp(hero._sorcery, left)
	_mouse(fire, true)
	if not by_jet:
		await _wait(36)
		_jet(not left)
		_mouse(fist, false)
	for frame in 36:
		await _wait(1)
		if last:
			break
		if grab.closing:
			_binding(left)
	if not by_jet:
		_check(grab.veil.get_node("Knot").is_visible_in_tree(), "Missing collapse")
		_pair(grab.veil.get_node("Knot").material_override, left)
		_binding(left)
	_burst(not left if by_jet else left)
	_mouse(fire, false)
	if by_jet:
		_mouse(fist, false)
	_key(KEY_X)
	if last:
		_pair(last.get_node("HotShards").draw_pass_1.material, not left if by_jet else left, &"ember", &"edge")
	await _wait(25)

func _run() -> void:
	if "--test-no-mouse-capture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	game = preload("res://lab/fingers/undertow/play.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hero = game.player
	grab = game.grasp
	var l = game.trial.left
	var r = game.trial.right
	left_layers = [l.paint, l.gait, l.channel, grab._left_cels, game.grip._push]
	right_layers = [r.paint, r.gait, r.channel, grab._right_cels, game.right_grip._push]
	hero.awakened.disconnect(game._start)
	game.spells.child_entered_tree.connect(_spawned)
	await _wait(12)
	for by_jet in [false, true]:
		for left in [false, true]:
			await _kill(left, by_jet)
	_check(game.kills == 4, "Expected four colored bursts")
	_pair(preload("res://lab/fingers/sustained/jet/stream.tres"), true, &"cold", &"hot")
	_pair(preload("res://effects/void/impact_draw.tres"), false)
	_pair(preload("res://effects/witchfire/impact_draw.tres"), true)
	_check(preload("res://effects/death/sparks_draw.tres").get_shader_parameter(&"ember").x > 1., "Changed shared death")
	print("Undertow colors. Kills ", game.kills, ", projected frames ", samples, ", errors ", errors)
	game.queue_free()
	for i in 12:
		await process_frame
		OS.delay_msec(10)
	quit(1 if errors else 0)
