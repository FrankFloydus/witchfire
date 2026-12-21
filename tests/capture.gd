extends SceneTree
# Automated cinematic check. Does not send OS input or request mouse capture.
var game: Node
func _initialize() -> void:
	run.call_deferred()

func wait_frames(n: int) -> void:
	for i in n:
		await process_frame

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png("res://proof/"+id+".png")
	print(id," ", img.get_size(), " ",err)

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	print(RenderingServer.get_current_rendering_method())
	game = load("res://game/environments/catacombs/LVL_Main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await wait_frames(14)
	await snap("startup")
	if game.display.retro: game.request("retro")
	if game.display.low: game.request("textures")
	if game.display.nearest: game.request("nearest")
	await wait_frames(4)
	await snap("arrival")
	var player = game.player
	game.request("nearest")
	game.request("textures")
	await wait_frames(3)
	await snap("nearest")
	game.request("retro")
	await wait_frames(3)
	await snap("retro")
	game.request("settings")
	await wait_frames(4)
	await snap("settings")
	game.request("settings")
	game.request("retro")
	game.request("map")
	await wait_frames(3)
	await snap("map")
	game.request("map")
	var charge_key := InputEventKey.new()
	charge_key.keycode = KEY_C
	charge_key.pressed = true
	game.atelier.shortcut(charge_key)
	await wait_frames(55)
	await snap("charge")
	var warden = game.get_node("Stage/Dungeon/Entrance/Warden")
	player.rotation.y = -atan2(warden.global_position.x - player.global_position.x, player.global_position.z - warden.global_position.z)
	charge_key.pressed = false
	game.atelier.shortcut(charge_key)
	await wait_frames(9)
	await snap("release")
	await wait_frames(15)
	await snap("impact")
	await wait_frames(35)
	await snap("pursuit")
	print("Defeated via real projectile ", game.kills)
	if game.kills == 0:
		push_error("Charged spell failed to defeat the Warden")
	player.rotation.y = 0
	for enemy in get_nodes_in_group("enemies"):
		enemy.active = false
	var seen := {}
	for chamber in game.dungeon.get_node("Wings").get_children():
		var path: String = chamber.scene_file_path
		if not path.contains("/rooms/") or seen.has(path):
			continue
		seen[path] = true
		player.global_position = chamber.global_position + Vector3(0, 0, minf(6.6, chamber.half_depth * 4.0 + 1.15))
		await wait_frames(6)
		await snap(path.get_file().get_basename().trim_prefix("RM_").to_snake_case())
	player.get_node("Audio/Drone").stop()
	game.queue_free()
	await wait_frames(15)
	quit()
