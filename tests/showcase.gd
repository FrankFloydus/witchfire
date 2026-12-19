extends SceneTree
## Record a repeatable controller and impact review at 60 fps in the finger lab.
## Targets wait in the entrance while the camera moves. No pointer capture or physical input.
var game
var actor
var tick := 0
var contacts := 0
var max_y := 0.0
var footsteps := 0

func _initialize() -> void:
	run.call_deferred()

func _footfall() -> void:
	footsteps += 1
	print("Step ",tick," at ",actor.global_position)

func _impact() -> void:
	contacts += 1
	print("Contact ",tick)

func frames(count: int) -> void:
	for i in count:
		await process_frame
		tick += 1
		max_y = maxf(max_y, actor.global_position.y)
		if tick in [120,165,208,265,366,680]:
			print("Tick ",tick," player ",actor.global_position)

func look(point: Vector3, count: int) -> void:
	var direction: Vector3 = actor.eye.global_position.direction_to(point)
	var heading: float = actor.rotation.y
	var yaw := -atan2(direction.x,-direction.z)
	var pitch: float = actor._pitch
	for i in count:
		var t := smoothstep(0.0,1.0,float(i+1)/count)
		actor.rotation.y = lerp_angle(heading,yaw,t)
		actor._pitch = lerpf(pitch,asin(direction.y),t)
		await frames(1)

func shot(hand: int) -> void:
	actor.trigger(hand,true)
	actor.trigger(hand,false)
	await frames(34)

func run() -> void:
	game = load("res://lab/fingers/fingers.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	actor = game.player
	actor.awakened.disconnect(game._start)
	actor.footstep.connect(_footfall)
	game.spells.struck.connect(_impact)
	if "--native" in OS.get_cmdline_user_args():
		if game.display.retro: game.request("retro")
		if game.display.low: game.request("textures")
		if game.display.nearest: game.request("nearest")
	await frames(50)
	Input.action_press("walk_up")
	await frames(76)
	Input.action_press("run")
	await frames(28)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	await frames(41)
	Input.action_release("run")
	Input.action_release("walk_up")
	await frames(17)
	var wall := Vector3(-3.85,1.45,-14.)
	await look(wall,39)
	await shot(2)
	await look(wall+Vector3(-.72,.44,0),17)
	await shot(1)
	await look(Vector3(-2.2,0,-12.1),29)
	await shot(2)
	var warden = game.get_node("Stage/Dungeon/Entrance/Warden")
	await look(warden.global_position + Vector3.UP*1.25,69)
	actor.trigger(1,true)
	actor.trigger(2,true)
	await frames(75)
	actor.trigger(2,false)
	actor.trigger(1,false)
	await frames(65)
	await look(Vector3(0,1.25,1),24)
	Input.action_press("run")
	Input.action_press("walk_up")
	await frames(109)
	Input.action_release("walk_up")
	Input.action_release("run")
	await frames(42)
	print("Apex ",max_y," footsteps ",footsteps," hits ",contacts," kills ",game.kills)
	var ok: bool = max_y > .6 and footsteps >= 9 and contacts == 4 and game.kills == 1
	if not ok: push_error("Check the movement and impact recording")
	quit(0 if ok else 1)
